import prisma from '../../config/prisma.js';

// Supervisor creates a backlog request
export const createBacklogRequest = async (req, res) => {
  try {
    const supervisorId = req.user.userId;
    const { reportType, startDate, endDate, maxReports, note } = req.body;

    if (!reportType || !startDate || !endDate) {
      return res.status(400).json({ message: 'reportType, startDate and endDate are required' });
    }

    const start = new Date(startDate);
    const end = new Date(endDate);
    if (isNaN(start.getTime()) || isNaN(end.getTime()) || start > end) {
      return res.status(400).json({ message: 'Invalid date range' });
    }

    const created = await prisma.backlogRequest.create({
      data: {
        supervisorId,
        reportType,
        startDate: start,
        endDate: end,
        maxReports: maxReports || null,
        note: note || null,
      }
    });

    return res.status(201).json({ success: true, data: created });
  } catch (err) {
    console.error('Error creating backlog request', err);
    return res.status(500).json({ success: false, message: 'Server error', error: err.message });
  }
};

// Manager grants a backlog request
export const grantBacklogRequest = async (req, res) => {
  try {
    const managerId = req.user.userId;
    const id = parseInt(req.params.id);
    const { durationHours, maxReports } = req.body;

    if (!id) return res.status(400).json({ message: 'Missing request id' });

    const reqRow = await prisma.backlogRequest.findUnique({ where: { id } });
    if (!reqRow) return res.status(404).json({ message: 'Backlog request not found' });
    if (reqRow.status !== 'PENDING') return res.status(400).json({ message: 'Request is not pending' });

    const grantedAt = new Date();
    const expiresAt = durationHours ? new Date(grantedAt.getTime() + durationHours * 3600 * 1000) : null;

    const updated = await prisma.backlogRequest.update({
      where: { id },
      data: {
        managerId,
        status: 'GRANTED',
        grantedAt,
        durationHours: durationHours || null,
        expiresAt,
        maxReports: maxReports || reqRow.maxReports || null,
      }
    });

    return res.json({ success: true, data: updated });
  } catch (err) {
    console.error('Error granting backlog request', err);
    return res.status(500).json({ success: false, message: 'Server error', error: err.message });
  }
};

// Manager rejects a backlog request
export const rejectBacklogRequest = async (req, res) => {
  try {
    const managerId = req.user.userId;
    const id = parseInt(req.params.id);
    const { reason } = req.body;
    if (!id) return res.status(400).json({ message: 'Missing request id' });

    const reqRow = await prisma.backlogRequest.findUnique({ where: { id } });
    if (!reqRow) return res.status(404).json({ message: 'Backlog request not found' });
    if (reqRow.status !== 'PENDING') return res.status(400).json({ message: 'Request is not pending' });

    const updated = await prisma.backlogRequest.update({ where: { id }, data: { managerId, status: 'REJECTED', reason: reason || null } });
    return res.json({ success: true, data: updated });
  } catch (err) {
    console.error('Error rejecting backlog request', err);
    return res.status(500).json({ success: false, message: 'Server error', error: err.message });
  }
};

// List backlog requests (manager sees all, supervisor sees their own)
export const listBacklogRequests = async (req, res) => {
  try {
    const role = req.user.role;
    const userId = req.user.userId;
    const skip = parseInt(req.query.skip) || 0;
    const take = Math.min(parseInt(req.query.take) || 50, 200);

    const where = role === 'MANAGER' ? {} : { supervisorId: userId };
    const items = await prisma.backlogRequest.findMany({
      where,
      orderBy: { requestedAt: 'desc' },
      skip,
      take,
      include: {
        supervisor: { select: { id: true, name: true, email: true } },
        manager: { select: { id: true, name: true, email: true } },
      },
    });
    const total = await prisma.backlogRequest.count({ where });
    return res.json({ success: true, totalCount: total, count: items.length, items });
  } catch (err) {
    console.error('Error listing backlog requests', err);
    return res.status(500).json({ success: false, message: 'Server error', error: err.message });
  }
};

// Check whether the authenticated supervisor has a GRANTED backlog request for a given date/reportType
export const checkBacklogPermission = async (req, res) => {
  try {
    const userId = req.user.userId;
    const { date, reportType } = req.query;
    if (!date || !reportType) return res.status(400).json({ success: false, message: 'date and reportType are required' });

    const checkDate = new Date(date);
    if (isNaN(checkDate.getTime())) return res.status(400).json({ success: false, message: 'Invalid date' });

    const now = new Date();
    // Find the latest GRANTED request that covers the date
    const reqRow = await prisma.backlogRequest.findFirst({
      where: {
        supervisorId: userId,
        reportType,
        status: 'GRANTED',
        startDate: { lte: checkDate },
        endDate: { gte: checkDate },
        OR: [{ expiresAt: null }, { expiresAt: { gt: now } }]
      },
      orderBy: { grantedAt: 'desc' }
    });

    if (!reqRow) return res.json({ success: true, allowed: false });

    // Compute used reports count if maxReports present
    let used = 0;
    if (reqRow.maxReports) {
      if (reqRow.reportType === 'DRIVER') {
        used = await prisma.driverReport.count({ where: { backlogRequestId: reqRow.id } });
      } else {
        used = await prisma.baggingRecord.count({ where: { backlogRequestId: reqRow.id } });
      }
    }

    return res.json({ success: true, allowed: true, backlogRequest: reqRow, used });
  } catch (err) {
    console.error('Error checking backlog permission', err);
    return res.status(500).json({ success: false, message: 'Server error', error: err.message });
  }
};

// Get backlog request by id (manager sees all, supervisor only their own)
export const getBacklogRequestById = async (req, res) => {
  try {
    const id = parseInt(req.params.id);
    if (!id) return res.status(400).json({ message: 'Missing id' });
  const row = await prisma.backlogRequest.findUnique({ where: { id }, include: { supervisor: { select: { id: true, name: true, email: true } }, manager: { select: { id: true, name: true, email: true } } } });
    if (!row) return res.status(404).json({ message: 'Backlog request not found' });

    // Supervisor can only view their own requests
    if (req.user.role !== 'MANAGER' && row.supervisorId !== req.user.userId) {
      return res.status(403).json({ message: 'Not authorized to view this request' });
    }

    // Compute remaining time if granted
    let timeLeftSeconds = null;
    if (row.status === 'GRANTED' && row.expiresAt) {
      const now = new Date();
      const expires = new Date(row.expiresAt);
      timeLeftSeconds = Math.max(0, Math.floor((expires - now) / 1000));
    }

    return res.json({ success: true, data: row, timeLeftSeconds });
  } catch (err) {
    console.error('Error fetching backlog request by id', err);
    return res.status(500).json({ success: false, message: 'Server error', error: err.message });
  }
};

// List assignments (reports linked to a backlog request)
export const listBacklogAssignments = async (req, res) => {
  try {
    const id = parseInt(req.params.id);
    if (!id) return res.status(400).json({ message: 'Missing id' });

    const reqRow = await prisma.backlogRequest.findUnique({ where: { id } });
    if (!reqRow) return res.status(404).json({ message: 'Backlog request not found' });

    // Permission: manager sees all; supervisor sees their own
    if (req.user.role !== 'MANAGER' && reqRow.supervisorId !== req.user.userId) {
      return res.status(403).json({ message: 'Not authorized to view assignments for this request' });
    }

    // Depending on reportType, fetch linked reports
    if (reqRow.reportType === 'DRIVER') {
      const items = await prisma.driverReport.findMany({ where: { backlogRequestId: id }, include: { driver: { select: { id: true, name: true, email: true } } }, orderBy: { reportDate: 'desc' } });
      return res.json({ success: true, count: items.length, items });
    } else {
      const items = await prisma.baggingRecord.findMany({ where: { backlogRequestId: id }, include: { bagger: { select: { id: true, name: true, email: true } } }, orderBy: { recordDate: 'desc' } });
      return res.json({ success: true, count: items.length, items });
    }
  } catch (err) {
    console.error('Error listing backlog assignments', err);
    return res.status(500).json({ success: false, message: 'Server error', error: err.message });
  }
};

export default { createBacklogRequest, grantBacklogRequest, rejectBacklogRequest, listBacklogRequests, checkBacklogPermission };
