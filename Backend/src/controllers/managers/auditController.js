import prisma from "../../../config/prisma.js";

// GET /managers/audits/bagging
export const getBaggingRecordAudits = async (req, res) => {
  try {
    const skip = parseInt(req.query.skip) || 0;
    const take = Math.min(parseInt(req.query.take) || 50, 100);

    const where = {};
    // optional filters: recordId, action
    if (req.query.recordId) where.recordId = req.query.recordId;
    if (req.query.action) where.action = req.query.action;

    const items = await prisma.baggingRecordAudit.findMany({
      where,
      include: { performedByUser: { select: { id: true, name: true, email: true, role: true } }, record: true },
      orderBy: { createdAt: 'desc' },
      skip,
      take,
    });

    const totalCount = await prisma.baggingRecordAudit.count({ where });

    return res.json({ success: true, totalCount, count: items.length, items });
  } catch (err) {
    console.error('Error fetching bagging audits: ', err);
    return res.status(500).json({ success: false, message: 'Server error', error: err.message });
  }
};

// GET /managers/audits/driver-reports
export const getDriverReportAudits = async (req, res) => {
  try {
    const skip = parseInt(req.query.skip) || 0;
    const take = Math.min(parseInt(req.query.take) || 50, 100);

    const where = {};
    if (req.query.reportId) where.reportId = req.query.reportId;
    if (req.query.action) where.action = req.query.action;

    const items = await prisma.driverReportAudit.findMany({
      where,
      include: { performedByUser: { select: { id: true, name: true, email: true, role: true } }, report: true },
      orderBy: { createdAt: 'desc' },
      skip,
      take,
    });

    const totalCount = await prisma.driverReportAudit.count({ where });

    return res.json({ success: true, totalCount, count: items.length, items });
  } catch (err) {
    console.error('Error fetching driver report audits: ', err);
    return res.status(500).json({ success: false, message: 'Server error', error: err.message });
  }
};

export default { getBaggingRecordAudits, getDriverReportAudits };
