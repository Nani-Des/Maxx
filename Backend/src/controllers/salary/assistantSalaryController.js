import { errorChecking } from "../../utils/errorConsole.js";
import { calculateAssistantSalaries } from "../../utils/salaryHelpers/assistantSalaryHelper.js";
import prisma from "../../../config/prisma.js";
import { applyPaymentToAdvances } from '../../utils/salaryHelpers/advancePaymentHelper.js';

// Controller/ logic for assistantSalaries of the drivers

export const getAssistantSalaries = async (req, res) => {
    try {
        const { startDate, endDate } = req.query;
        const { user } = req; // Get the authenticated user

        let assistantId = null;

        // If user is an employee, we need to check their department
        if (user.role === "EMPLOYEE") {
            // Fetch employee profile to get department information and ID
            const employeeProfile = await prisma.employeeProfile.findUnique({
                where: { userId: user.userId },
                select: { id: true, department: true }
            });

            // Check if the employee is a driver's assistant
            if (employeeProfile && (
                employeeProfile.department === "Driver ' s Assistant" || 
                employeeProfile.department?.toLowerCase().includes("assistant")
            )) {
                assistantId = employeeProfile.id; // Use EmployeeProfile.id, not User.id
                
                // Assistants must provide date range
                if (!startDate || !endDate) {
                    return res.status(400).json({ 
                        message: 'startDate and endDate are required for assistant salary view'
                    });
                }
            } else {
                return res.status(403).json({ 
                    message: "Access denied. Only managers and driver's assistants can view salary data",
                    debug: {
                        userRole: user.role,
                        userDepartment: employeeProfile?.department,
                        userId: user.userId,
                        employeeProfileId: employeeProfile?.id
                    }
                });
            }
        }
        // If user is a manager, they can see all salaries with optional date range
        else if (user.role === "MANAGER") {
            // Date range is optional for managers
            // assistantId remains null to show all assistants
        }
        else {
            return res.status(403).json({ 
                message: "Access denied. Only managers and driver's assistants can view salary data",
                debug: {
                    userRole: user.role,
                    userId: user.userId
                }
            });
        }

        // Normalize query dates if provided so 'today' queries include current-day records
        let qFrom = startDate ? new Date(startDate) : null;
        let qTo = endDate ? new Date(endDate) : null;
        if (qFrom && qTo) {
            const rawFrom = qFrom;
            const rawTo = qTo;
            const fromDate = new Date(rawFrom.getFullYear(), rawFrom.getMonth(), rawFrom.getDate(), 0, 0, 0, 0);
            const today = new Date();
            const isSameDayAsToday = (d) => d.getFullYear() === today.getFullYear() && d.getMonth() === today.getMonth() && d.getDate() === today.getDate();
            let toDate;
            if (isSameDayAsToday(rawTo)) {
                toDate = new Date();
            } else {
                toDate = new Date(rawTo.getFullYear(), rawTo.getMonth(), rawTo.getDate(), 23, 59, 59, 999);
            }
            qFrom = fromDate;
            qTo = toDate;
        }

        const result = await calculateAssistantSalaries(qFrom, qTo, assistantId);
        res.status(200).json(result);
        
    } catch (err) {
        // Handle specific "no data" errors
        if (err.message.includes("No salary data found")) {
            return res.status(404).json({ 
                message: err.message,
                error: "NO_DATA_FOUND"
            });
        }
        
        errorChecking(res, err, "Error getting salaries");
    }
}

// POST /api/salary/assistants/generate
// Manager-only endpoint to persist assistant salary records for a date range
export const generateAssistantSalaries = async (req, res) => {
    try {
        const { startDate, endDate } = req.body;
        if (!startDate || !endDate) {
            return res.status(400).json({ message: 'startDate and endDate are required' });
        }

        // Normalize incoming dates to be inclusive of full days.
        const rawFrom = new Date(startDate);
        const rawTo = new Date(endDate);

        const fromDate = new Date(rawFrom.getFullYear(), rawFrom.getMonth(), rawFrom.getDate(), 0, 0, 0, 0);
        const today = new Date();
        const isSameDayAsToday = (d) => d.getFullYear() === today.getFullYear() && d.getMonth() === today.getMonth() && d.getDate() === today.getDate();
        let toDate;
        if (isSameDayAsToday(rawTo)) {
            toDate = new Date(); // now
        } else {
            toDate = new Date(rawTo.getFullYear(), rawTo.getMonth(), rawTo.getDate(), 23, 59, 59, 999);
        }

        // Get aggregated assistant salaries (may throw if no data)
        let aggregated;
        try {
            // Pass normalized Date objects to the helper so its date filter matches the same boundaries
            aggregated = await calculateAssistantSalaries(fromDate, toDate, null);
        } catch (err) {
            // If there is no assistant data for the provided range, return a clear 404 with message
            if (err.message && err.message.toLowerCase().includes('no assistant salary data')) {
                return res.status(404).json({ message: err.message, created: [], summary: { attempted: 0, created: 0 } });
            }
            throw err;
        }

        const assistants = aggregated.assistants || [];
        const created = [];
        const errors = [];

        for (const a of assistants) {
            // Defensive handling: assistantId may be EmployeeProfile.id or (less likely) a User.id
            let employeeProfileId = Number(a.assistantId);
            const gross = Number(a.totalEarned) || 0;
            const net = gross; // advances not applied here
            const advances = 0;

            if (isNaN(employeeProfileId)) {
                errors.push({ assistant: a, message: 'invalid assistantId' });
                console.warn('Skipping assistant with invalid id:', a);
                continue;
            }

            // Skip zero-earning assistants
            if (gross <= 0) {
                continue;
            }

            try {
                // Ensure we have a matching EmployeeProfile.id. If not found by id, try finding by userId
                let profile = await prisma.employeeProfile.findUnique({ where: { id: employeeProfileId } });
                if (!profile) {
                    profile = await prisma.employeeProfile.findUnique({ where: { userId: employeeProfileId } });
                    if (profile) {
                        employeeProfileId = profile.id;
                    }
                }

                if (!profile) {
                    errors.push({ assistant: a, message: `No EmployeeProfile found for id/userId ${a.assistantId}` });
                    console.warn('No employee profile for assistantId:', a.assistantId);
                    continue;
                }

                // Avoid duplicate/overlapping salary records for the same employee and period
                // Overlap condition: record.startDate <= toDate AND record.endDate >= fromDate
                const overlapping = await prisma.salaryRecord.findMany({
                    where: {
                        AND: [
                            { startDate: { lte: toDate } },
                            { endDate: { gte: fromDate } }
                        ],
                        employeeId: employeeProfileId,
                        role: "Driver Assistant"
                    },
                    orderBy: { startDate: 'desc' }
                });

                if (overlapping && overlapping.length > 0) {
                    // Return the overlapping records instead of creating duplicates
                    overlapping.forEach(s => created.push({ employeeId: employeeProfileId, message: 'already exists', salary: s }));
                    continue;
                }

                                                // Create salary record and apply advances inside a transaction
                                                const txRec = await prisma.$transaction(async (tx) => {
                                                    const created = await tx.salaryRecord.create({
                                                            data: {
                                                                employeeId: employeeProfileId,
                                                                role: "Driver Assistant",
                                                                startDate: fromDate,
                                                                endDate: toDate,
                                                                grossAmount: gross,
                                                                advances: advances,
                                                                netAmount: net,
                                                                outstandingAdvances: 0,
                                                                totalDebt: 0,
                                                                totalOldDebtPaid: 0,
                                                                netDebt: 0,
                                                                driverDebtShare: 0,
                                                                assistantCombinedDebtShare: 0,
                                                                quantitySold: 0,
                                                                commissionEarned: 0,
                                                                fixedSalary: 0,
                                                                details: {}
                                                            }
                                                        });

                                                    const applied = await applyPaymentToAdvances(employeeProfileId, advances || 0, tx);
                                                    let result = created;
                                                    if (applied && applied !== advances) {
                                                        result = await tx.salaryRecord.update({
                                                            where: { id: created.id },
                                                            data: { advances: applied, netAmount: created.grossAmount - applied }
                                                        });
                                                    }

                                                    return result;
                                                });

                                                created.push({ employeeId: employeeProfileId, salary: txRec });
            } catch (err) {
                console.error('Error creating salary for assistant', a, err?.message || err);
                errors.push({ assistant: a, error: err?.message || String(err) });
            }
        }

        return res.status(201).json({ message: 'Assistant salaries processed', created, errors, summary: { attempted: assistants.length, created: created.length, errors: errors.length } });

    } catch (err) {
        errorChecking(res, err, 'Failed to generate assistant salaries');
    }
}


