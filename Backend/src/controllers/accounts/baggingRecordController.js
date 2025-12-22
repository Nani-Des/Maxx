// For recording/counting the bags

import prisma from "../../../config/prisma.js";
import { checkManager } from "../../utils/bags_helpers/managerHelper.js";
import { errorChecking } from "../../utils/errorConsole.js";

// POST /api/bag/record
// @desc Create a new bagging record
// @access Private (Only supervisor or manager can create a bagging record)
// @body {numberOfBags: number, date: string}
// @response 201 {message: 'Bagging record saved successfully', data: {id: number, employeeId: number, numberOfBags: number, date: string}}
// @response 401 {message: 'Unauthorized User'}
// @response 400 {message: 'Invalid bags count'}
// @response 500 {message: 'Server error'}
export const createBaggingRecord = async (req, res) => {
    try {
        const { numberOfBags, baggerId, backlogRequestId, recordDate } = req.body;
        const userId = req.user?.userId;
        

        // Validate numberOfBags
        if (!numberOfBags || isNaN(parseInt(numberOfBags))) {
            return res.status(400).json({ success: false, message: 'Invalid numberOfBags' });
        }

        // First, get the requester user to check role
        const requester = await prisma.user.findUnique({ where: { id: userId }, select: { id: true, role: true } });

        if (!requester) {
            return res.status(401).json({ success: false, message: 'Invalid authenticated user' });
        }

        let resolvedBaggerUserId;

        if (requester.role === 'MANAGER' || requester.role === 'SUPERVISOR') {
            // Managers/supervisors can create for any bagger; require baggerId (User.id) in request
            if (!baggerId) {
                return res.status(400).json({ success: false, message: 'Please provide baggerId' });
            }

            const asUser = await prisma.user.findUnique({ where: { id: parseInt(baggerId) } });
            if (!asUser) {
                return res.status(400).json({ success: false, message: 'Invalid baggerId: user not found' });
            }

            resolvedBaggerUserId = asUser.id;
        } else {
            return res.status(403).json({ success: false, message: 'Not authorized to create bagging records' });
        }

        // Fetch bagger's employee profile (for department) and bagger user info
        const baggerProfile = await prisma.employeeProfile.findUnique({ where: { userId: resolvedBaggerUserId } });
        const baggerUser = await prisma.user.findUnique({ where: { id: resolvedBaggerUserId }, select: { name: true, email: true, role: true } });

        // Resolve backlogRequest: if provided validate; otherwise auto-resolve for supervisors creating past-dated records
        let backlogRequest = null;
        const now = new Date();
        const selDate = recordDate ? new Date(recordDate) : new Date();
        if (isNaN(selDate.getTime())) {
            return res.status(400).json({ success: false, message: 'Invalid recordDate' });
        }

        if (backlogRequestId) {
            backlogRequest = await prisma.backlogRequest.findUnique({ where: { id: Number(backlogRequestId) } });
            if (!backlogRequest) {
                return res.status(400).json({ success: false, message: 'Invalid backlogRequestId' });
            }
        } else {
            const isPast = selDate < new Date(new Date().toDateString());
            if (req.user && req.user.role === 'SUPERVISOR' && isPast) {
                backlogRequest = await prisma.backlogRequest.findFirst({
                    where: {
                        supervisorId: req.user.userId,
                        reportType: 'BAGGER',
                        status: 'GRANTED',
                        startDate: { lte: selDate },
                        endDate: { gte: selDate },
                        OR: [{ expiresAt: null }, { expiresAt: { gt: now } }]
                    },
                    orderBy: { grantedAt: 'desc' }
                });
            }
        }

        if (backlogRequest) {
            if (backlogRequest.reportType !== 'BAGGER') {
                return res.status(400).json({ success: false, message: 'Backlog request is not for bagging records' });
            }
            if (backlogRequest.status !== 'GRANTED') {
                return res.status(400).json({ success: false, message: 'Backlog request is not granted' });
            }
            if (backlogRequest.expiresAt && now > new Date(backlogRequest.expiresAt)) {
                return res.status(400).json({ success: false, message: 'Backlog request has expired' });
            }
            if (selDate < new Date(backlogRequest.startDate) || selDate > new Date(backlogRequest.endDate)) {
                return res.status(400).json({ success: false, message: 'recordDate is outside allowed backlog range' });
            }
            if (backlogRequest.maxReports) {
                const existingCount = await prisma.baggingRecord.count({ where: { backlogRequestId: backlogRequest.id } });
                if (existingCount >= backlogRequest.maxReports) return res.status(400).json({ success: false, message: 'Backlog request maxReports exceeded' });
            }
        }

        try {
            // Create bagging record and corresponding audit row atomically, with final maxReports check inside transaction
            const created = await prisma.$transaction(async (tx) => {
                if (backlogRequest && backlogRequest.maxReports) {
                    const existingCount = await tx.baggingRecord.count({ where: { backlogRequestId: backlogRequest.id } });
                    if (existingCount >= backlogRequest.maxReports) {
                        throw new Error('BACKLOG_MAX_EXCEEDED');
                    }
                }

                const newRecord = await tx.baggingRecord.create({
                    data: {
                        baggerId: resolvedBaggerUserId,
                        bagsCount: parseInt(numberOfBags),
                        recordDate: backlogRequest ? new Date(recordDate || new Date()) : new Date(),
                        // createdById is an Int scalar FK (User.id)
                        createdById: requester.id,
                        ...(backlogRequest ? { isBacklogged: true, backloggedAt: new Date(), backlogRequestId: backlogRequest.id } : {}),
                    },
                });

                // Create audit row
                await tx.baggingRecordAudit.create({
                    data: {
                        recordId: newRecord.id,
                        action: 'CREATE',
                        performedById: requester.id,
                        reason: null,
                        meta: { bagsCount: parseInt(numberOfBags), department: baggerProfile?.department }
                    }
                });

                return newRecord;
            });

            // If successful;
            return res.status(201).json({ 
                message: 'Bagging record saved successfully', 
                data: {
                    ...created,
                    employee: {
                        name: baggerUser?.name,
                        email: baggerUser?.email,
                        role: baggerUser?.role,
                        department: baggerProfile?.department
                    }
                }
            });
        } catch (err) {
            if (err && err.message === 'BACKLOG_MAX_EXCEEDED') {
                return res.status(400).json({ success: false, message: 'Backlog request maxReports exceeded' });
            }
            throw err;
        }

    } catch (err) {
        console.error('Error creating bagging record: ', err);
        res.status(500).json({
            success: false,
            message: 'Server error',
            error: err.message,
        })
    }
}

// Bagger approves or rejects the bagging record
export const approveBaggingRecord = async (req, res) => {
    try {
        const { id } = req.params; // Record ID
        const baggerId = req.user.userId;
        const { approved, reason } = req.body;

        const record = await prisma.baggingRecord.findUnique({
            where: { id: id },
        });

        if(!record) {
            return res.status(404).json({
                status: "error", 
                message: "Record not found"
            })
        };

        if (record.baggerId !== baggerId) {
            return res.status(403).json({ success: false, message: 'You are not allowed to approve this record' })
        }

        

        // Prevent changing an already-decided report approval
        if (record.approved !== null && record.approved !== undefined) {
            return res.status(400).json({ success: false, message: `Record has already been set as ${record.approved}`})
        } 

        // Transaction: update the bagging record and create an audit row
        const result = await prisma.$transaction(async (tx) => {
            const updated = await tx.baggingRecord.update({
                where: { id: record.id },
                data: {
                    approved,
                    approvalReason: reason,
                    approvedAt: new Date(),
                }
            });

            const audit = await tx.baggingRecordAudit.create({
                data: {
                    recordId: updated.id,
                    action: approved ? 'APPROVED' : 'REJECTED',
                    performedById: baggerId,
                    reason: approved ? null : reason,
                    meta: { performedByRole: req.user.role, approvedAt: new Date().toISOString() }
                }
            });

            return { updated, audit };
        });

        res.json({
            status: "success",
            message: approved ? "Bagging record approved successfully" : "Bagging record rejected",
            data: result.updated,
            auditId: result.audit.id
        })
    } catch (err) {
        errorChecking(res, err, "Error approving bagging record: ")
    }
}

// GET /api/bag/record
// @desc Get all bagging records
// @access Private (Only managers can access this route)
export const getAllBaggingRecords = async (req, res) => {
    try {
        const userId = req.user?.userId;
        await checkManager(userId);

        const records = await prisma.baggingRecord.findMany({
            orderBy: { recordDate: 'desc'},
            include: {
                bagger: {
                    select: {
                        id: true,
                        name: true,
                        email: true,
                        role: true,
                        // include employeeProfile phone so frontend can display phone
                        employeeProfile: {
                            select: { phone: true }
                        }
                    }
                },
                createdBy: {
                    select: {
                        name: true,
                        email: true,
                        employeeProfile: { select: { department: true, phone: true } },
                    }
                }
            }
        });

        return res.status(200).json({
            message: 'Bagging records retrieved successfully',
            data: records
        })
    } catch (err) {
        console.error('Error retrieving bagging records: ', err);
        return res.status(500).json({
            success: false,
            message: 'Server error',
            error: err.message,
        })
    }
}

export const getIndividualBaggingRecord = async(req, res) => {
    try {
        const userId = req.user?.userId;
        const { baggerId } = req.query; // Optional for managers

        // First get the user with their role
        const user = await prisma.user.findUnique({
            where: { id: userId },
            select: {
                id: true,
                role: true
            }
        });

        if (!user) {
            return res.status(404).json({
                success: false,
                message: 'User not found'
            });
        }

        console.log('User ID: ', user.id);
        let targetEmployeeId;
        if (user.role === 'EMPLOYEE') {
            targetEmployeeId = user.id;
        } else if (user.role === 'MANAGER') {
            if (!baggerId) {
                return res.status(400).json({
                    success: false,
                    message: 'Please enter a baggerId',
                });
            }
            targetEmployeeId = parseInt(baggerId);
        } else {
            return res.status(403).json({
                success: false,
                message: 'Access denied',
            });
        }

        const records = await prisma.baggingRecord.findMany({
            where: {
                baggerId: targetEmployeeId,
            },
            orderBy: { recordDate: 'desc'},
            include: {
                bagger: {
                    select: {
                        id: true,
                        name: true,
                        email: true,
                        role: true,
                        employeeProfile: { select: { phone: true } }
                    }
                },
                createdBy: {
                    select: {
                        name: true,
                        email: true,
                        employeeProfile: { select: { department: true, phone: true } },
                    }
                }
            },
        })

        return res.status(200).json({
            message: 'Bagging records retrieved successfully',
            data: records
        })
    } catch (err) {
        console.error('Error retrieving Individual bagging records: ', err);
        return res.status(500).json({
            success: false,
            message: 'Server error',
            error: err.message,
        })
    }
}

// Supervisor updates a bagging record they created
export const supervisorUpdateBaggingRecord = async (req, res) => {
    try {
        const recordId = req.params.id || req.params.recordId;
        if (!recordId) return res.status(400).json({ success: false, message: 'Missing record id in URL' });

        const supervisorId = req.user.userId;

    const { bagsCount, recordDate, baggerId } = req.body;

        // Fetch the record
        const record = await prisma.baggingRecord.findUnique({ where: { id: recordId } });
        if (!record) return res.status(404).json({ success: false, message: 'Record not found' });

        // Only the supervisor who created this record can update it
        if (record.createdById !== supervisorId) {
            return res.status(403).json({ success: false, message: 'Not authorized to update this record' });
        }

        // Build update payload
        const updateData = {};
        if (bagsCount !== undefined) updateData.bagsCount = parseInt(bagsCount);
        if (recordDate !== undefined) updateData.recordDate = new Date(recordDate);

        // If supervisor provided a new baggerId, validate the user exists and set it
        if (baggerId !== undefined) {
            const parsed = parseInt(baggerId);
            if (isNaN(parsed)) {
                return res.status(400).json({ success: false, message: 'Invalid baggerId' });
            }
            const asUser = await prisma.user.findUnique({ where: { id: parsed } });
            if (!asUser) {
                return res.status(400).json({ success: false, message: 'baggerId user not found' });
            }
            updateData.baggerId = asUser.id;
        }

        // Clear approval so bagger must re-approve
        updateData.approved = null;
        updateData.approvalReason = null;
        updateData.approvedAt = null;

        // Transaction: update record and create audit row
        const result = await prisma.$transaction(async (tx) => {
            const updated = await tx.baggingRecord.update({ where: { id: recordId }, data: updateData });

            await tx.baggingRecordAudit.create({
                data: {
                    recordId: updated.id,
                    action: 'SUPERVISOR_UPDATE',
                    performedById: supervisorId,
                    reason: null,
                    meta: {
                        changedFields: Object.keys(updateData),
                        previousApproved: record.approved,
                        previousBaggerId: record.baggerId,
                        newBaggerId: updateData.baggerId !== undefined ? updateData.baggerId : record.baggerId,
                        timestamp: new Date().toISOString()
                    }
                }
            });

            return updated;
        });

        return res.json({ success: true, message: 'Record updated by supervisor', data: result });
    } catch (err) {
        console.error('Error updating bagging record by supervisor: ', err);
        return res.status(500).json({ success: false, message: 'Server error', error: err.message });
    }
}

// Get bagging records submitted by the authenticated supervisor (paginated)
export const getSupervisorBaggingRecords = async (req, res) => {
    try {
        const supervisorId = req.user.userId;
        const skip = parseInt(req.query.skip) || 0;
        const take = Math.min(parseInt(req.query.take) || 20, 100);
        // Optional status filter: 'pending' => approved IS NULL, 'approved' => true, 'rejected' => false
        const { status } = req.query;
        const where = { createdById: supervisorId };

        if (status) {
            if (status === 'pending') {
                where.approved = null;
            } else if (status === 'approved') {
                where.approved = true;
            } else if (status === 'rejected') {
                where.approved = false;
            } else {
                return res.status(400).json({ success: false, message: "Invalid status. Use 'pending', 'approved' or 'rejected'." });
            }
        }

        const records = await prisma.baggingRecord.findMany({
            where,
            include: {
                bagger: {
                    select: {
                        id: true,
                        name: true,
                        email: true,
                        role: true,
                        employeeProfile: { select: { phone: true } }
                    }
                },
                createdBy: {
                    select: {
                        name: true,
                        email: true,
                        employeeProfile: { select: { department: true, phone: true } },
                    }
                }
            },
            orderBy: { recordDate: 'desc' },
            skip,
            take,
        });

        const totalCount = await prisma.baggingRecord.count({ where });

        return res.json({ success: true, totalCount, count: records.length, items: records });
    } catch (err) {
        console.error('Error fetching supervisor bagging records: ', err);
        return res.status(500).json({ success: false, message: 'Server error', error: err.message });
    }
}
