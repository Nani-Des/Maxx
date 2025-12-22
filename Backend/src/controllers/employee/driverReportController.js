// Driver Report logic
// The report for drivers. One that the driver submits daily

import prisma from "../../../config/prisma.js";
import { errorChecking } from "../../utils/errorConsole.js";

export const submitDriverReport = async (req, res) => {
    try {
        const supervisorId = req.user.userId;
        console.log("Supervisor ID: ", supervisorId);

        const {
            driverId,
            loads, // array of { quantity: number, isFirstLoad: boolean}
            quantitySold,
            giftQty = 0,
            returnedQty = 0,
            wasteQty = 0,
            debtAmount = 0.0,
            oldDebtPaid = 0,
            assistants = undefined, // optional: array of assistant ids or objects
            backlogRequestId = undefined, // optional: id of a granted backlog request
            reportDate = undefined, // optional: ISO date string for the report (when using backlog)
        } = req.body;

        // Resolve backlogRequest: if backlogRequestId provided, validate it; otherwise, if supervisor and date is in past, try to auto-resolve latest GRANTED request
        let backlogRequest = null;
        const now = new Date();
        const selectedDate = reportDate ? new Date(reportDate) : new Date();
        if (isNaN(selectedDate.getTime())) return res.status(400).json({ success: false, message: 'Invalid reportDate' });

        if (backlogRequestId) {
            backlogRequest = await prisma.backlogRequest.findUnique({ where: { id: Number(backlogRequestId) } });
            if (!backlogRequest) {
                return res.status(400).json({ success: false, message: 'Invalid backlogRequestId' });
            }
        } else {
            // Auto-resolve only for supervisors creating reports for past dates
            const isPast = selectedDate < new Date(new Date().toDateString()); // compare date-only
            if (req.user && req.user.role === 'SUPERVISOR' && isPast) {
                backlogRequest = await prisma.backlogRequest.findFirst({
                    where: {
                        supervisorId: req.user.userId,
                        reportType: 'DRIVER',
                        status: 'GRANTED',
                        startDate: { lte: selectedDate },
                        endDate: { gte: selectedDate },
                        OR: [{ expiresAt: null }, { expiresAt: { gt: now } }]
                    },
                    orderBy: { grantedAt: 'desc' }
                });
            }
        }

        if (backlogRequest) {
            if (backlogRequest.reportType !== 'DRIVER') {
                return res.status(400).json({ success: false, message: 'Backlog request is not for driver reports' });
            }
            if (backlogRequest.status !== 'GRANTED') {
                return res.status(400).json({ success: false, message: 'Backlog request is not granted' });
            }
            if (backlogRequest.expiresAt && now > new Date(backlogRequest.expiresAt)) {
                return res.status(400).json({ success: false, message: 'Backlog request has expired' });
            }
            if (selectedDate < new Date(backlogRequest.startDate) || selectedDate > new Date(backlogRequest.endDate)) {
                return res.status(400).json({ success: false, message: 'reportDate is outside the allowed backlog range' });
            }
            // Enforce maxReports (count existing backlogged reports linked to this backlog request)
            if (backlogRequest.maxReports) {
                const existingCount = await prisma.driverReport.count({ where: { backlogRequestId: backlogRequest.id } });
                if (existingCount >= backlogRequest.maxReports) {
                    return res.status(400).json({ success: false, message: 'Backlog request maxReports exceeded' });
                }
            }
        }
    // Checks if loads exists (not null/undefined), verifies it's an array and makes sure or ensures the array has at least one element
        if(!loads || !Array.isArray(loads) || loads.length ===0){
            return res.status(400).json({
                message: 'At least one load entry is required.'
            })
        }

        // Fetch latest price per bag from manager settings
        const latestPrice = await prisma.priceSetting.findFirst({
            orderBy: {effectiveDate: 'desc'},
        });

        if (!latestPrice){
            return res.status(400).json({message: 'Price setting not found. Ask manager to set it'});
        }

        const pricePerBag = latestPrice.pricePerBag;
        const amountSold = quantitySold * pricePerBag;
        // debtAmount is provided by the User (manager/supervisor) (monetary). 
        // receivedAmount is amountSold minus debtAmount plus any old debt paid.
        const receivedAmount = amountSold - (Number(debtAmount) || 0) + (oldDebtPaid || 0);

        
        console.log('Calculation values:', {
            quantitySold,
            pricePerBag,
            amountSold,
            debtAmount,
            oldDebtPaid,
            receivedAmount
        });

        // Ensure the driver exists (fail fast with a clear message)
        const driverExists = await prisma.user.findUnique({ where: { id: driverId } });
        if (!driverExists) {
            return res.status(400).json({ message: 'Driver not found' });
        }

        // Use a transaction so report and loads are created automatically
        // Normalize assistant ids (client may send [1,2] or [{assistantId:1}, {id:2}])
        const assistantIdsRaw = Array.isArray(assistants)
            ? assistants.map(a => (typeof a === 'number' ? a : (a.assistantId ?? a.id ?? null))).filter(Boolean)
            : [];

        // Deduplicate and coerce to numbers
        const assistantIds = [...new Set(assistantIdsRaw.map(Number))];

        // Enforce maximum of 2 assistants per report on create
        if (assistantIds.length > 2) {
            return res.status(400).json({ success: false, message: 'A report can have at most 2 assistants', maxAllowed: 2 });
        }

        // Validate assistant ids exist as EmployeeProfile.id before starting transaction
        if (assistantIds.length > 0) {
            const found = await prisma.employeeProfile.findMany({ where: { id: { in: assistantIds } }, select: { id: true } });
            const foundIds = found.map(f => f.id);
            const missing = assistantIds.filter(id => !foundIds.includes(id));
            if (missing.length > 0) {
                return res.status(400).json({ success: false, message: 'Some assistant ids are invalid', missing });
            }
        }

        try {
            const created = await prisma.$transaction(async (tx) => {
                // Final enforcement of maxReports inside transaction to reduce races. That is if there is a backlog
                if (backlogRequest && backlogRequest.maxReports) {
                    const existingCount = await tx.driverReport.count({ where: { backlogRequestId: backlogRequest.id } });
                    if (existingCount >= backlogRequest.maxReports) {
                        // throw a sentinel error to be handled by outer catch
                        throw new Error('BACKLOG_MAX_EXCEEDED');
                    }
                }

                const report = await tx.driverReport.create({
                    data: {
                        driver: {
                            connect: { id: driverId }
                        },
                        // If created under a backlog request, set the linkage/flags
                        ...(backlogRequest ? { isBacklogged: true, backloggedAt: new Date(), backlogRequest: { connect: { id: backlogRequest.id } } } : {}),
                        quantitySold,
                        reportDate: backlogRequest ? new Date(reportDate || new Date()) : undefined,
                        giftQty,
                        returnedQty,
                        wasteQty,
                        debtAmount,
                        oldDebtPaid,
                        pricePerBag,
                        amountSold,
                        receivedAmount,
                        // Connect supervisor as the creator of the report
                        createdBy: { connect: { id: supervisorId } },
                    }
                });

            // Prepare load rows with the created report id
                const loadData = loads.map(load => ({
                    driverId,
                    reportId: report.id,
                    quantity: load.quantity,
                    isFirstLoad: load.isFirstLoad ?? false,
                }));

                // Validate that the sum of load quantities equals the sum of reported values
                const loadsTotal = loadData.reduce((s, l) => s + (Number(l.quantity) || 0), 0);
                const expectedTotal = (Number(quantitySold) || 0) + (Number(giftQty) || 0) + (Number(returnedQty) || 0) + (Number(wasteQty) || 0);
                if (loadsTotal !== expectedTotal) {
                    // Provide helpful details to the client to show difference
                    const diff = expectedTotal - loadsTotal;
                    return res.status(400).json({
                        success: false,
                        message: 'Load quantities do not match totals',
                        details: {
                            loadsTotal,
                            expectedTotal,
                            difference: diff,
                            note: diff > 0 ? 'There are fewer load bags than the sum of reported quantities (loads total is less).' : 'There are more load bags than the sum of reported quantities (loads total is greater).'
                        }
                    });
                }

            // Bulk insert load rows
            if (loadData.length > 0) {
                await tx.driverLoad.createMany({ data: loadData });
            }

            // If assistants were provided, attach them
            let assistantMeta = [];
            if (assistantIds.length > 0) {
                // create join rows
                const assData = assistantIds.map(id => ({ driverReportId: report.id, assistantId: id }));
                await tx.driverReportAssistant.createMany({ data: assData });

                // Fetch assistant details for audit metadata
                const assistantDetails = await tx.employeeProfile.findMany({
                    where: { id: { in: assistantIds } },
                    include: { user: { select: { id: true, name: true, email: true } } }
                });

                assistantMeta = assistantDetails.map(a => ({
                    assistantId: a.id,
                    userId: a.userId,
                    name: a.user?.name ?? null,
                    email: a.user?.email ?? null,
                    department: a.department ?? null,
                    phone: a.phone ?? null,
                }));
            }

            // Create audit row for creation
            await tx.driverReportAudit.create({
                data: {
                    reportId: report.id,
                    action: 'CREATE',   
                    performedById: supervisorId,
                    reason: null,
                    meta: { 
                        loadsCount: loadData.length, 
                        quantitySold: quantitySold, 
                        amountSold: amountSold, 
                        pricePerBag: pricePerBag, 
                        giftQuantity: giftQty, 
                        returnedQuantity: returnedQty, 
                        wasteQuantity: wasteQty, 
                        debtAmount: Number(debtAmount) || 0, // monetary value provided by User
                        oldDebtPaid: oldDebtPaid, 
                        receivedAmount: receivedAmount, // numeric amount (no currency suffix)
                        assistants: assistantMeta
                    }
                }
            });

                return { reportId: report.id, loadsCreated: loadData.length, report: report, loads: loads, assistants: assistantIds };
            });

            return res.status(201).json({
                message: 'Report submitted successfully', 
                reportId: created.reportId,
                loadsCreated: created.loadsCreated,
                data: created.report,
                assistants: assistants
            });
        } catch (err) {
            if (err && err.message === 'BACKLOG_MAX_EXCEEDED') {
                return res.status(400).json({ success: false, message: 'Backlog request maxReports exceeded' });
            }
            throw err;
        }

    } catch (err) {
        console.error(err);
        res.status(500).json({
            message: 'Server error submitting report',
            error: err.message
        })
    }
}

// Driver approves or rejects a report
export const approveDriverReport = async (req, res) => {
    try {
        const reportId = req.params.id || req.params.reportId; // Report Id that is passed from the link
        if (!reportId) {
            return res.status(400).json({
                success: false,
                message: 'Missing report id in URL'
            })
        }

        // Allow the clients to send "true"/"false" strings only for the approved
        let { approved, reason } = req.body // Driver Decision
        if (typeof approved === 'string') {
            approved = approved === 'true';
        }

        // require a reason when rejecting
        if (approved === false && (!reason || reason.toString().trim() === '')) {
            return res.status(400).json({
                success: false,
                message: 'Please provide a reason when rejecting the report'
            })
        }

        // Find the report
        const report = await prisma.driverReport.findUnique({
            where: { id: reportId },
        });
        if(!report) {
            return res.status(404).json({ success: false, message: 'Report not found' });
        }

        // Authorization to allow only the driver who owns the particular report may approve/reject
        const driverId = req.user.userId;
        if (report.driverId !== driverId && req.user.role !== "MANAGER") {
            return res.status(403).json({ success: false, message: 'Not authorized to approve/reject this report' });
        }

        // Prevent changing an already-decided report approval.
        // Exception: allow a MANAGER to reject (approved = false) even if the report was previously approved.
        if (report.approved !== null && report.approved !== undefined) {
            // If the report was already decided, only allow a manager to change it to a rejection.
            if (!(req.user && req.user.role === "MANAGER" && approved === false)) {
                return res.status(400).json({ success: false, message: `Report has already been set at ${report.approved}`})
            }
            // otherwise fall through and allow manager to perform the rejection
        }

        // Transaction: Update the driver report and insert audit row automatically
        const result = await prisma.$transaction(async (tx) => {
            const updated = await tx.driverReport.update({
                where: { id: report.id },
                data: {
                    approved,
                    approvalReason: reason,
                    approvedAt: new Date(),
                }
            });

            // Get driver details (one that approved the report)
            const driverUser = await tx.user.findUnique({
                where: { id: driverId },
                select: { name: true, email: true }
            })

            // gather assistant details for this report
            const assigned = await tx.driverReportAssistant.findMany({
                where: { driverReportId: updated.id },
                include: {
                    assistant: { include: { user: { select: { id: true, name: true, email: true } } } }
                }
            });

            const assistantsMeta = assigned.map(a => ({
                assistantId: a.assistantId,
                userId: a.assistant?.userId ?? null,
                name: a.assistant?.user?.name ?? null,
                email: a.assistant?.user?.email ?? null,
                department: a.assistant?.department ?? null,
            }));

            const audit = await tx.driverReportAudit.create({
                data: {
                    reportId: updated.id,
                    action: approved ? 'APPROVED' : 'REJECTED',
                    performedById: driverId,
                    reason: approved ? null : reason,
                    meta: {
                        performedByRole: req.user.role,
                        approvedAt: new Date().toISOString(),
                        driverName: driverUser?.name,
                        driverEmail: driverUser?.email,
                        assistants: assistantsMeta,
                    },
                }
            })

            return { updated, audit };
        });

        res.json({
            status: "success",
            message: approved ? "Report approved successfully" : "Report rejected",
            data: result.updated,
            auditId: result.audit.id,
        })
    } catch (err) {
        errorChecking(res, err, "Error approving report: ")
    }
}

export const supervisorUpdateReport = async (req, res) => {
    try {
        const reportId = req.params.id || req.params.reportId
        if (!reportId) {
            return res.status(400).json({ success: false, message: 'Missing report id in URL.' })
        }

        const supervisorId = req.user.userId;

        // Validate payload - allow the fields to be updated
        const {
            quantitySold,
            giftQty,
            returnedQty,
            wasteQty, 
            debtAmount,
            oldDebtPaid,
            loads,
            assistants = undefined, // optional: array of assistant ids or objects
            driverId = undefined, // optional: allow supervisor to reassign driver
        } = req.body;

        // basic validation
        if (loads && (!Array.isArray(loads))) {
            return res.status(400).json({ success: false, message: 'loads must be an array' });
        }

        //fetch report
        const report = await prisma.driverReport.findUnique({ where: { id: reportId } });
        if (!report) return res.status(404).json({ success: false, message: 'Report not found' });

        // Build update object: only include fields that are updated
        const updateData = {};
        if (quantitySold !== undefined) updateData.quantitySold = quantitySold;
        if (giftQty !== undefined) updateData.giftQty = giftQty;
        if (returnedQty !== undefined) updateData.returnedQty = returnedQty;
        if (wasteQty !== undefined) updateData.wasteQty = wasteQty;
    if (debtAmount !== undefined) updateData.debtAmount = Number(debtAmount);
        if (oldDebtPaid !== undefined) updateData.oldDebtPaid = oldDebtPaid;

        // Allow updating the assigned driver when provided. Validate existence
        // and prevent changing the driver after the report has been approved by the driver.
        if (driverId !== undefined) {
            // validate driver exists
            const foundDriver = await prisma.user.findUnique({ where: { id: Number(driverId) } });
            if (!foundDriver) {
                return res.status(400).json({ success: false, message: 'Driver not found' });
            }

            if (report.approved === true) {
                return res.status(400).json({ success: false, message: 'Cannot modify driver after driver has approved the report' });
            }

            // Use relation connect to reassign driver
            updateData.driver = { connect: { id: Number(driverId) } };
        }

        // Fetch latest price per bag from manager settings
        const latestPrice = await prisma.priceSetting.findFirst({
            orderBy: {effectiveDate: 'desc'},
        });

        if (!latestPrice){
            return res.status(400).json({message: 'Price setting not found. Ask manager to set it'});
        }

        const pricePerBag = latestPrice.pricePerBag;

        // recompute amountSold and receivedAmount if quantitySold or pricePerBag or debts changed
        const finalQuantitySold = (quantitySold !== undefined) ? quantitySold : report.quantitySold;
        const finalPrice = pricePerBag
        const finalAmountSold = finalQuantitySold* finalPrice;
        updateData.amountSold = finalAmountSold

    const finalDebtAmount = (debtAmount !== undefined) ? Number(debtAmount) : report.debtAmount;
    updateData.debtAmount = finalDebtAmount;

        // If loads are provided in the update, validate totals match the provided/new quantities
        if (loads) {
            const newLoadsTotal = loads.reduce((s, l) => s + (Number(l.quantity) || 0), 0);
            const finalQuantitySold = (quantitySold !== undefined) ? quantitySold : report.quantitySold;
            const finalGift = (giftQty !== undefined) ? giftQty : report.giftQty;
            const finalReturned = (returnedQty !== undefined) ? returnedQty : report.returnedQty;
            const finalWaste = (wasteQty !== undefined) ? wasteQty : report.wasteQty;
            const expectedTotalUpdate = (Number(finalQuantitySold) || 0) + (Number(finalGift) || 0) + (Number(finalReturned) || 0) + (Number(finalWaste) || 0);
            if (newLoadsTotal !== expectedTotalUpdate) {
                const diff = expectedTotalUpdate - newLoadsTotal;
                return res.status(400).json({
                    success: false,
                    message: 'Load quantities do not match updated totals',
                    details: {
                        loadsTotal: newLoadsTotal,
                        expectedTotal: expectedTotalUpdate,
                        difference: diff,
                        note: diff > 0 ? 'There are fewer load bags than the sum of reported quantities (loads total is less).' : 'There are more load bags than the sum of reported quantities (loads total is greater).'
                    }
                });
            }
        }
    const finalOldDebtPaid = (oldDebtPaid != undefined) ? oldDebtPaid : report.oldDebtPaid;
    // receivedAmount = amountSold - debtAmount + oldDebtPaid
    updateData.receivedAmount = finalAmountSold - finalDebtAmount + (finalOldDebtPaid || 0);

        // Clear approval so driver must re-approve
        updateData.approved = null;
        updateData.approvalReason = null;
        updateData.approvedAt = null;

        // Transaction: update report, optionally replace loads, create audit (for the manager)
        // normalize assistant ids if provided (null means not provided; empty array means provided but empty = remove all)
        const assistantIdsRaw = Array.isArray(assistants)
            ? assistants.map(a => (typeof a === 'number' ? a : (a.assistantId ?? a.id ?? null))).filter(Boolean)
            : null;

        const assistantIds = assistantIdsRaw !== null ? [...new Set(assistantIdsRaw.map(Number))] : null;

        // Enforce maximum of 2 assistants when provided in update
        if (assistantIds !== null && assistantIds.length > 2) {
            return res.status(400).json({ success: false, message: 'A report can have at most 2 assistants', maxAllowed: 2 });
        }

        // If assistantIds were provided (not null), validate that they exist
        if (assistantIds !== null && assistantIds.length > 0) {
            const found = await prisma.employeeProfile.findMany({ where: { id: { in: assistantIds } }, select: { id: true } });
            const foundIds = found.map(f => f.id);
            const missing = assistantIds.filter(id => !foundIds.includes(id));
            if (missing.length > 0) {
                return res.status(400).json({ success: false, message: 'Some assistant ids are invalid', missing });
            }
        }
        // Prevent assistant modifications if the driver has already approved the report
        if (report.approved === true) {
            // Driver has approved; disallow changing assistants
            if (assistantIds !== null) {
                return res.status(400).json({ success: false, message: 'Cannot modify assistants after driver has approved the report' });
            }
        }
        const result = await prisma.$transaction(async (tx) => {
            // If loads provided, delete existing loads for this report and recreate them
            if (loads) {
                await tx.driverLoad.deleteMany({ where: { reportId } });

                const newLoads = loads.map(l => ({
                    driverId: report.driverId,
                    reportId,
                    quantity: l.quantity,
                    isFirstLoad: l.isFirstLoad ?? false
                }));

                if (newLoads.length > 0) {
                    await tx.driverLoad.createMany({ data: newLoads });
                }
            }

            // If assistants provided, replace assistant links
            let assistantMeta = [];
            if (assistantIds && Array.isArray(assistantIds)) {
                // delete existing assistant links
                // Read existing assignments to detect removed vs added
                const existingAssignments = await tx.driverReportAssistant.findMany({ where: { driverReportId: reportId } });
                const existingIds = existingAssignments.map(a => a.assistantId);

                const toRemove = existingIds.filter(id => !assistantIds.includes(id));
                const toAdd = assistantIds.filter(id => !existingIds.includes(id));

                // Remove ones not present in new list
                if (toRemove.length > 0) {
                    await tx.driverReportAssistant.deleteMany({ where: { driverReportId: reportId, assistantId: { in: toRemove } } });
                }

                // Add new ones
                if (toAdd.length > 0) {
                    const newAssData = toAdd.map(id => ({ driverReportId: reportId, assistantId: id }));
                    await tx.driverReportAssistant.createMany({ data: newAssData });
                }

                // Fetch assistant details for audit for both added and removed
                const relevantIds = [...new Set([...toAdd, ...toRemove, ...assistantIds])];
                const assistantDetails = await tx.employeeProfile.findMany({
                    where: { id: { in: relevantIds } },
                    include: { user: { select: { id: true, name: true, email: true } } }
                });

                const detailsMap = new Map(assistantDetails.map(a => [a.id, a]));

                assistantMeta = assistantDetails.map(a => ({
                    assistantId: a.id,
                    userId: a.userId,
                    name: a.user?.name ?? null,
                    email: a.user?.email ?? null,
                    department: a.department ?? null,
                    phone: a.phone ?? null,
                }));

                // Create audits for removals and additions
                try {
                    if (toRemove.length > 0) {
                        const removedMeta = toRemove.map(id => {
                            const a = detailsMap.get(id);
                            return {
                                assistantId: id,
                                userId: a?.userId ?? null,
                                name: a?.user?.name ?? null,
                                email: a?.user?.email ?? null,
                                department: a?.department ?? null,
                            };
                        });

                        await tx.driverReportAudit.create({
                            data: {
                                reportId,
                                action: 'UNASSIGN_ASSISTANT',
                                performedById: supervisorId,
                                reason: null,
                                meta: { removed: removedMeta, timestamp: new Date().toISOString() }
                            }
                        });
                    }

                    if (toAdd.length > 0) {
                        const addedMeta = toAdd.map(id => {
                            const a = detailsMap.get(id);
                            return {
                                assistantId: id,
                                userId: a?.userId ?? null,
                                name: a?.user?.name ?? null,
                                email: a?.user?.email ?? null,
                                department: a?.department ?? null,
                            };
                        });

                        await tx.driverReportAudit.create({
                            data: {
                                reportId,
                                action: 'ASSIGN_ASSISTANT',
                                performedById: supervisorId,
                                reason: null,
                                meta: { added: addedMeta, timestamp: new Date().toISOString() }
                            }
                        });
                    }
                } catch (auditErr) {
                    console.error('Failed to create assistant change audit:', auditErr);
                }
            }

            const updated = await tx.driverReport.update({
                where: { id: reportId },
                data: updateData
            });

            // Create audit row describing what changed
            await tx.driverReportAudit.create({
                data: {
                    reportId: updated.id,
                    action: 'SUPERVISOR_UPDATE',
                    performedById: supervisorId,
                    reason: null,
                    meta: {
                        changedFields: Object.keys(updateData),
                        loadsReplaced: !!loads,
                        previousApproved: report.approved,
                        timestamp: new Date().toISOString(),
                        assistants: assistantMeta
                    }
                }
            })

            return updated;
        })

        return res.json({ success: true, message: 'Report updated', data: result });
    } catch (err) {
        errorChecking(res, err, "Failed to update report")
    }
}

// Controller to get reports belonging to the authenticated driver (paginated)
export const getMyReports = async (req, res) => {
    try{
        const driverId = req.user.userId;
        const skip = parseInt(req.query.skip) || 0;
        const take = Math.min(parseInt(req.query.take) || 20, 100);

        // Optional status filter: 'pending' => approved IS NULL, 'approved' => true, 'rejected' => false
        const { status } = req.query;
        const where = { driverId };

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

        let reports;
        try {
            reports = await prisma.driverReport.findMany({
            where,
            include: {
                loads: true,
                assistants: {
                    include: {
                        assistant: {
                            include: {
                                user: { select: { id: true, name: true, email: true } }
                            }
                        }
                    }
                }
            },
            orderBy: { reportDate: 'desc' },
            skip,
            take,
        });
        } catch (e) {
            // Mitigate transient Postgres prepared-statement duplication (42P05) by retrying once
            const msg = e && e.message ? e.message : '';
            if (msg.includes('prepared statement') || msg.includes('42P05')) {
                console.warn('Prepared-statement duplicate detected, retrying findMany once');
                await new Promise((r) => setTimeout(r, 50));
                reports = await prisma.driverReport.findMany({
                    where,
                    include: {
                        loads: true,
                        assistants: {
                            include: {
                                assistant: {
                                    include: {
                                        user: { select: { id: true, name: true, email: true } }
                                    }
                                }
                            }
                        }
                    },
                    orderBy: { reportDate: 'desc' },
                    skip,
                    take,
                });
            } else {
                throw e;
            }
        }

        let totalCount;
        try {
            totalCount = await prisma.driverReport.count({ where });
        } catch (e) {
            const msg = e && e.message ? e.message : '';
            if (msg.includes('prepared statement') || msg.includes('42P05')) {
                console.warn('Prepared-statement duplicate detected, retrying count once');
                await new Promise((r) => setTimeout(r, 50));
                totalCount = await prisma.driverReport.count({ where });
            } else {
                throw e;
            }
        }

        return res.json({
            success: true,
            totalCount,
            count: reports.length,
            items: reports,
        });
    } catch (err) {
        console.error(err);
        return res.status(500).json({ success: false, message: 'Failed to fetch your reports', error: err.message });
    }
}

// Get reports submitted by the authenticated supervisor (paginated)
export const getSupervisorReports = async (req, res) => {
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

        let reports;
        try {
            reports = await prisma.driverReport.findMany({
            where,
            include: { 
                loads: true, 
                driver: { select: { id: true, name: true, email: true } } ,
                assistants: {
                    include: {
                        assistant: {
                            include: {
                                user: { select: { id: true, name: true, email: true } }
                            }
                        }
                    }
                }
            },
            orderBy: { reportDate: 'desc' },
            skip,
            take,
        });
        } catch (e) {
            const msg = e && e.message ? e.message : '';
            if (msg.includes('prepared statement') || msg.includes('42P05')) {
                console.warn('Prepared-statement duplicate detected, retrying supervisor findMany once');
                await new Promise((r) => setTimeout(r, 50));
                reports = await prisma.driverReport.findMany({
                    where,
                    include: { 
                        loads: true, 
                        driver: { select: { id: true, name: true, email: true } } ,
                        assistants: {
                            include: {
                                assistant: {
                                    include: {
                                        user: { select: { id: true, name: true, email: true } }
                                    }
                                }
                            }
                        }
                    },
                    orderBy: { reportDate: 'desc' },
                    skip,
                    take,
                });
            } else {
                throw e;
            }
        }

        let totalCount;
        try {
            totalCount = await prisma.driverReport.count({ where });
        } catch (e) {
            const msg = e && e.message ? e.message : '';
            if (msg.includes('prepared statement') || msg.includes('42P05')) {
                console.warn('Prepared-statement duplicate detected, retrying supervisor count once');
                await new Promise((r) => setTimeout(r, 50));
                totalCount = await prisma.driverReport.count({ where });
            } else {
                throw e;
            }
        }

        return res.json({
            success: true,
            totalCount,
            count: reports.length,
            items: reports,
        });
    } catch (err) {
        console.error(err);
        return res.status(500).json({ success: false, message: 'Failed to fetch supervisor reports', error: err.message });
    }
}
