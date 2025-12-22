// This file is the controller for the manager to get a particular driver's salary within a date range

import prisma from "../../../config/prisma.js";
import { errorChecking } from "../../utils/errorConsole.js";

import { calculateDriverSalary } from "../../utils/salaryHelpers/driverSalaryHelper.js";
import { applyPaymentToAdvances } from '../../utils/salaryHelpers/advancePaymentHelper.js';

// Controller to generate and save driver salary

export const generateDriverSalary = async (req, res) => {
    try {
        const { driverId, startDate, endDate } = req.body;

        if (!driverId) {
            return res.status(400).json({ message: 'driverId is required '});
        }

    // Normalize incoming dates to be inclusive of full days.
    const rawFrom = startDate ? new Date(startDate) : new Date(new Date().getFullYear(), new Date().getMonth(), 1);
    const rawTo = endDate ? new Date(endDate) : new Date();

        // Make fromDate start at 00:00:00.000
        const fromDate = new Date(rawFrom.getFullYear(), rawFrom.getMonth(), rawFrom.getDate(), 0, 0, 0, 0);

        // If the requested end date is today, use the current time so generation includes reports up to this moment.
        const today = new Date();
        const isSameDayAsToday = (d) => d.getFullYear() === today.getFullYear() && d.getMonth() === today.getMonth() && d.getDate() === today.getDate();
        let toDate;
        if (isSameDayAsToday(rawTo)) {
            toDate = new Date(); // now
        } else {
            // otherwise include the full day for the end date
            toDate = new Date(rawTo.getFullYear(), rawTo.getMonth(), rawTo.getDate(), 23, 59, 59, 999);
        }

        // First, get the EmployeeProfile for the driver
        const employeeProfile = await prisma.employeeProfile.findFirst({
            where: {
                userId: parseInt(driverId),
                department: 'Driver'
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
                message: 'Driver not found or is not a valid driver',
                success: false
            });
        }

        // Calculate Salary Components
    const salaryData = await calculateDriverSalary(driverId, fromDate, toDate)

        // Check if no reports found...
        if (salaryData?.salaryData === null) {
            return res.status(404).json({
                message: salaryData.message,
                success: true
            });
        }

        //Check for existing salary record with proper join
        const existingSalary = await prisma.salaryRecord.findFirst({
            where: {
                employeeId: employeeProfile.id, // Use EmployeeProfile.id to get the employee id
                startDate: fromDate,
                endDate: toDate,
            },
            include: {
                employee: {
                    include: {
                        user: {
                            select: {
                                name: true,
                                email: true,
                            }
                        }
                    }
                }
            }
        })

        if (existingSalary) {
            return res.status(200).json({
                message: 'Salary already generated for this period.',
                salary: existingSalary
            })
        }

        // Save Salary Record
                const txResult = await prisma.$transaction(async (tx) => {
                    const created = await tx.salaryRecord.create({
                        data: {
                            employeeId: employeeProfile.id, // Use EmployeeProfile.id
                            role: 'Driver',
                            startDate: fromDate,
                            endDate: toDate,
                            grossAmount: salaryData.grossAmount,
                            advances: salaryData.advances,
                            netAmount: salaryData.netAmount,
                            outstandingAdvances: salaryData.outstandingAdvances,
                            totalDebt: salaryData.totalDebt || 0,
                            totalOldDebtPaid: salaryData.totalOldDebtPaid || 0,
                            netDebt: salaryData.netDebt || 0,
                            driverDebtShare: salaryData.driverDebtShare || 0,
                            assistantCombinedDebtShare: salaryData.assistantCombinedDebtShare || 0,
                            quantitySold: salaryData.quantitySold || 0,
                            commissionEarned: salaryData.commissionEarned || 0,
                            fixedSalary: salaryData.fixedSalary || 0,
                            details: salaryData.details || {}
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

                    const applied = await applyPaymentToAdvances(employeeProfile.id, salaryData.advances || 0, tx);
                    let resultRecord = created;
                    if (applied && applied !== salaryData.advances) {
                        resultRecord = await tx.salaryRecord.update({
                            where: { id: created.id },
                            data: { advances: applied, netAmount: created.grossAmount - applied }
                        });
                    }

                    return resultRecord;
                });

                return res.status(201).json({ message: 'Driver salary generated successfully.', salary: txResult })

    } catch (err) {
        errorChecking(res, err )
    }
}

// @desc    Get salaries for drivers (Manager sees all, Driver sees their own)
// @route   GET /api/salary/drivers
// @access  Managers see all, Drivers see only their own
export const getDriverSalaries = async (req, res) => {
    try {
        const user = req.user;  // from the authenticate middleware
        const { startDate, endDate } = req.query; // From the query

        const fromDate = startDate ? new Date(startDate) : new Date(new Date().getFullYear(), new Date().getMonth(), 1);
        const toDate = endDate ? new Date(endDate) : new Date();

        let whereClause = {
            startDate: { gte: fromDate },
            endDate: { lte: toDate }
        }

        // If the user is a Driver, restrict to their own salaries
        if (user.role === 'EMPLOYEE') {
            
            if (!user.userId) {
                return res.status(400).json({ message: "User ID not found in request." });
            }

            const employee = await prisma.employeeProfile.findUnique({
                where: { userId: user.userId }
            });

            if (!employee || employee.department !== 'Driver') {
                return res.status(403).json({ message: "Access denied. Not a valid driver." });
            }
            whereClause.employeeId = employee.id;
        }

        // Add department filter for managers (to only see driver salaries)
        if (user.role === 'MANAGER') {
            whereClause.employee = {
                department: 'Driver'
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
            message: "Driver salary records fetched successfully",
            salaries
        })

    } catch (err) {
        errorChecking(res, err)
    }
}

