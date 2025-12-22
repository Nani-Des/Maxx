// This file is used to generate the salaries of baggers. It is for managers only

import prisma from  '../../../config/prisma.js'
import { calculateBaggerSalary } from '../../utils/salaryHelpers/baggerSalaryHelper.js';
import { applyPaymentToAdvances } from '../../utils/salaryHelpers/advancePaymentHelper.js';
import { errorChecking } from '../../utils/errorConsole.js'


// @desc    Generate salary for a bagger
// @route   POST /api/salary/baggers/generate
// @access  Manager only
export const generateBaggerSalary = async (req, res) => {
    try {
        const { userId, startDate, endDate } = req.body;

        if (!userId){
            return res.status(400).json({ message: "userId is required" });
        }

    // Normalize incoming dates to be inclusive of full days.
    const rawFrom = startDate ? new Date(startDate) : new Date(new Date().getFullYear(), new Date().getMonth(), 1);
    const rawTo = endDate ? new Date(endDate) : new Date();

    const fromDate = new Date(rawFrom.getFullYear(), rawFrom.getMonth(), rawFrom.getDate(), 0, 0, 0, 0);
    const today = new Date();
    const isSameDayAsToday = (d) => d.getFullYear() === today.getFullYear() && d.getMonth() === today.getMonth() && d.getDate() === today.getDate();
    let toDate;
    if (isSameDayAsToday(rawTo)) {
        toDate = new Date(); // now
    } else {
        toDate = new Date(rawTo.getFullYear(), rawTo.getMonth(), rawTo.getDate(), 23, 59, 59, 999);
    }

        // Fetch the bagger's profile
        const employee = await prisma.employeeProfile.findFirst({
            where: {
                userId: parseInt(userId),
                department: "Bagger"
            },
            include: {
                user: {
                    select: {
                        name: true,
                        email: true
                    }
                }
            }
        });

        if (!employee) {
            return res.status(404).json({ message: "No bagger found with this userId"});
        }

        // Check if salary already generated for an overlapping time range
        // Overlap condition: record.startDate <= toDate AND record.endDate >= fromDate
        const overlappingSalaries = await prisma.salaryRecord.findMany({
            where: {
                AND: [
                    { startDate: { lte: toDate } },
                    { endDate: { gte: fromDate } }
                ],
                employeeId: employee.id,
                role: "Bagger"
            },
            orderBy: { startDate: 'desc' }
        });

        if (overlappingSalaries && overlappingSalaries.length > 0) {
            // If overlapping salary records exist, return them instead of creating a duplicate
            return res.status(200).json({
                message: "Salary already generated for an overlapping period.",
                salaries: overlappingSalaries
            });
        }

        // Calculate the salary using the bagger helper
        const salary = await calculateBaggerSalary(userId, fromDate, toDate);

        // Save the salary record
                // Use a transaction to create salary record and apply advance payments atomically
                const txResult = await prisma.$transaction(async (tx) => {
                    const created = await tx.salaryRecord.create({
                        data: {
                            employeeId: employee.id,
                            role: "Bagger",
                            startDate: fromDate,
                            endDate: toDate,
                            grossAmount: salary.grossAmount,
                            advances: salary.advances,
                            netAmount: salary.netAmount,
                            outstandingAdvances: salary.outstandingAdvances,
                            totalDebt: 0,
                            totalOldDebtPaid: 0,
                            netDebt: 0,
                            driverDebtShare: 0,
                            assistantCombinedDebtShare: 0,
                            quantitySold: 0,
                            commissionEarned: 0,
                            fixedSalary: 0,
                            details: {}
                        },
                        include: {
                            employee: {
                                include:{
                                    user: {
                                        select: {
                                            name: true,
                                            email: true,
                                        }
                                    }
                                }
                            }
                        }
                    });

                    // Apply advances within the same transaction
                    const applied = await applyPaymentToAdvances(employee.id, salary.advances || 0, tx);
                    let resultRecord = created;
                    if (applied && applied !== salary.advances) {
                        resultRecord = await tx.salaryRecord.update({
                            where: { id: created.id },
                            data: { advances: applied, netAmount: created.grossAmount - applied }
                        });
                    }

                    return resultRecord;
                });

                return res.status(201).json({ message: "Bagger Salary generated successfully.", salary: txResult });

    } catch (err){
        errorChecking(res, err);
    }
}

// @desc    Get salaries for Baggers (Manager sees all, Driver sees their own)
// @route   GET /api/salary/baggers
// @access  Managers see all, Bagger sees only theirs
export const getBaggerSalaries = async (req, res) => {
    try {
        const user = req.user; // Getting the user from the authenticate middleware
        const { startDate, endDate } = req.query; // From the query

    // Normalize query date range to include full days. If endDate is today, use 'now' for inclusive generation/query.
    const rawFromQ = startDate ? new Date(startDate) : new Date(new Date().getFullYear(), new Date().getMonth(), 1);
    const rawToQ = endDate ? new Date(endDate) : new Date();
    const fromDate = new Date(rawFromQ.getFullYear(), rawFromQ.getMonth(), rawFromQ.getDate(), 0, 0, 0, 0);
    const today = new Date();
    const isSameDayAsTodayQ = (d) => d.getFullYear() === today.getFullYear() && d.getMonth() === today.getMonth() && d.getDate() === today.getDate();
    let toDate;
    if (isSameDayAsTodayQ(rawToQ)) {
        toDate = new Date();
    } else {
        toDate = new Date(rawToQ.getFullYear(), rawToQ.getMonth(), rawToQ.getDate(), 23, 59, 59, 999);
    }

        // Build whereClause to find SalaryRecords that overlap the requested range.
        // Overlap condition: record.startDate <= toDate AND record.endDate >= fromDate
        let whereClause = {
            AND: [
                { startDate: { lte: toDate } },
                { endDate: { gte: fromDate } }
            ]
        };

        // If the user is a Bagger, restrict to their own salaries
        if (user.role === 'EMPLOYEE') {
            if (!user.userId) {
                return res.status(400).json({ message: "User Id not found in request."});
            }

            const employee = await prisma.employeeProfile.findUnique({
                where: { userId: user.userId }
            });

            if (!employee || (employee.department || '').toLowerCase() != 'bagger') {
                return res.status(403).json({ message: "Access Denied. Not a valid Bagger." });
            }
            whereClause.employeeId = employee.id;
        }

        // Adding department filter for managers (to only see Bagger salaries)
        if (user.role === 'MANAGER') {
            // Use case-insensitive filter to include 'bagger', 'Bagger', etc.
            whereClause.employee = {
                department: { contains: 'bagger', mode: 'insensitive' }
            };
        }

        const salaries = await prisma.salaryRecord.findMany({
            where: whereClause,
            orderBy: {
                startDate: 'desc'
            },
            include: {
                employee: {
                    include: {
                        user: {
                            select: {
                                name: true,
                                email: true
                            }
                        }
                    }
                }
            }
        })

        res.status(200).json({
            message: "Bagger Salary records fetched successfully",
            salaries
        })
    } catch (err) {
        errorChecking(res,err)
    }
}
