// This controller is used to calculate the salary for the manager. 
// This file helps to validate the manager, call the helper (managerSalaryHelper) and save the result in salaryRecord

import prisma from "../../../config/prisma.js"
import { calculateManagerSalary } from "../../utils/salaryHelpers/managerSalaryHelper.js";
import { applyPaymentToAdvances } from '../../utils/salaryHelpers/advancePaymentHelper.js';
import { errorChecking } from "../../utils/errorConsole.js"


export const generateManagerSalary = async (req, res) => {
    try {
        const { managerId, startDate, endDate } = req.body;

        if (!managerId) {
            return res.status(400).json({ message: 'managerId is required'});
        }

        const fromDate = startDate ? new Date(startDate) : new Date(new Date().getFullYear(), new Date().getMonth(), 1);
        const toDate = endDate ? new Date(endDate) : new Date();

        // Get the EmployeeProfile from the database for the manager
        const employeeProfile = await prisma.employeeProfile.findFirst({
            where: {
                userId: parseInt(managerId),
                department: 'Manager'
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

        if (!employeeProfile) {
            return res.status(404).json({
                success: false,
                message: 'Manager not found or is not a valid manager' 
            });
        }

        // Check if salary already exists for this period
        const existingSalary = await prisma.salaryRecord.findFirst({
            where: {
                employeeId: employeeProfile.id,
                startDate: fromDate,
                endDate: toDate
            }
        });

        if (existingSalary){
            return res.status(200).json({
                message: 'Salary already generated for this period.',
                salary: existingSalary
            });
        }

        // Calculating salary using helper
        const salary = await calculateManagerSalary(employeeProfile.id, fromDate, toDate);

        // Save Salary record
                const txResult = await prisma.$transaction(async (tx) => {
                    const created = await tx.salaryRecord.create({
                        data: {
                            employeeId: employeeProfile.id,
                            role: "Manager",
                            startDate: fromDate,
                            endDate: toDate,
                            grossAmount: salary.grossAmount,
                            advances: salary.advances,
                            netAmount: salary.netAmount,
                            outstandingAdvances: salary.outstandingAdvances,
                            // persisted totals (manager has no report-level debts, default to 0)
                            totalDebt: 0,
                            totalOldDebtPaid: 0,
                            netDebt: 0,
                            driverDebtShare: 0,
                            assistantCombinedDebtShare: 0,
                            quantitySold: 0,
                            commissionEarned: 0,
                            fixedSalary: salary.grossAmount || 0,
                            details: {}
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
                    });

                    const applied = await applyPaymentToAdvances(employeeProfile.id, salary.advances || 0, tx);
                    let resultRecord = created;
                    if (applied && applied !== salary.advances) {
                        resultRecord = await tx.salaryRecord.update({
                            where: { id: created.id },
                            data: { advances: applied, netAmount: created.grossAmount - applied }
                        });
                    }

                    return resultRecord;
                });

                return res.status(201).json({ message: 'Manager salary generated successfully.', salary: txResult });
        
    } catch (err) {
        errorChecking(res, err);
    }
}

// @desc    Get salaries for Managers (Manager sees their own salaries)
// @route   GET /api/salary/manager
// @access  Manager only
export const getManagerSalary = async (req, res) => {
    try {
        const user = req.user;
        const { startDate, endDate } = req.query;

        if (!user.userId){
            return res.status(400).json({ message: 'User ID not found in request. Make sure you are logged in.' });
        }

        const fromDate = startDate ? new Date(startDate) : new Date(new Date().getFullYear(), new Date().getMonth(), 1);
        const toDate = endDate ? new Date(endDate) : new Date();

        let whereClause = {
            startDate: { gte: fromDate },
            endDate: { lte: toDate }
        }

        // If the user is a Manager, restrict to their own salaries
        if (user.role === 'MANAGER'){
            const employee = await prisma.employeeProfile.findUnique({
                where: { userId: user.userId }
            });
            if (!employee || employee.department !== 'Manager'){
                return res.status(403).json({ message: "Access denied. Not a valid manager." });
            }
            whereClause.employeeId = employee.id;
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
            message: "Manager salary records fetched successfully",
            salaries
        })
    } catch (err){
        errorChecking(res, err)
    }
}
