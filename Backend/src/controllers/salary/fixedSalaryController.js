// This file is used to generate the salary of employees in departments with fixed salaries

import prisma from '../../../config/prisma.js'

import { calculateFixedSalary } from '../../utils/salaryHelpers/fixedSalaryHelper.js'
import { applyPaymentToAdvances } from '../../utils/salaryHelpers/advancePaymentHelper.js';
import { errorChecking } from '../../utils/errorConsole.js'


export const generateFixedDepartmentSalary = async (req, res) => {
    try {
        const { userId, startDate, endDate, department } = req.body;

        if (!userId || !department){
            return res.status(400).json({ message: "userId and department are required" });
        }

        const fromDate = startDate ? new Date(startDate) : new Date(new Date().getFullYear(), new Date().getMonth(), 1);
        const toDate = endDate ? new Date(endDate) : new Date();

        const employee = await prisma.employeeProfile.findFirst({
            where: {
                userId: parseInt(userId),
                department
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
            return res.status(404).json({ message: `No employee found in ${department}` });
        }

        // Check if salary is already generated
        const existing = await prisma.salaryRecord.findFirst({
            where: {
                employeeId: employee.id,
                startDate: fromDate,
                endDate: toDate
            }
        });

        if (existing) {
            return res.status(200).json({
                message: "Salary already generated for this period.",
                salary: existing
            });
        }

        // Calculate salary
        let salary;
        salary = await calculateFixedSalary(userId, department, fromDate,toDate);

                const txResult = await prisma.$transaction(async (tx) => {
                    const created = await tx.salaryRecord.create({
                        data: {
                            employeeId: employee.id,
                            role: dept,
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
                            fixedSalary: salary.grossAmount || 0,
                            details: {}
                        },
                        include: {
                            employee:{
                                include:{
                                    user:{
                                        select: {
                                            name: true, 
                                            email: true
                                        }
                                    }
                                }
                            }
                        }
                    });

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

                return res.status(201).json({ message: `${department} salary generated successfully.`, salary: txResult });

    } catch (err){
        errorChecking(res, err);
    }
}

// Manager endpoint to generate salaries for all fixed-department employees
export const generateAllFixedSalaries = async (req, res) => {
    try {
        const { startDate, endDate } = req.body || {};

        const fromDate = startDate ? new Date(startDate) : new Date(new Date().getFullYear(), new Date().getMonth(), 1);
        const toDate = endDate ? new Date(endDate) : new Date();

        // Load all fixed salary settings
        const settings = await prisma.fixedSalarySetting.findMany();
        const summary = { attempted: 0, created: 0, errors: 0, details: [] };

        for (const s of settings) {
            const dept = s.department;
            // find employees in this department
            const employees = await prisma.employeeProfile.findMany({ where: { department: dept } });

            for (const emp of employees) {
                summary.attempted += 1;
                try {
                    // Calculate fixed salary for this employee using existing helper
                    // Ensure emp has a userId
                    if (!emp.userId) throw new Error('Employee missing userId');

                    const salary = await calculateFixedSalary(emp.userId.toString(), dept, fromDate, toDate);

                    // Validate salary shape early to catch calculation errors
                    if (!salary || typeof salary.grossAmount !== 'number' || Number.isNaN(salary.grossAmount)) {
                        throw new Error('Invalid salary computed: ' + JSON.stringify(salary));
                    }

                    // create salary record and apply advances in transaction
                    const txRes = await prisma.$transaction(async (tx) => {
                        const created = await tx.salaryRecord.create({
                            data: {
                                employeeId: emp.id,
                                role: dept,
                                startDate: fromDate,
                                endDate: toDate,
                                grossAmount: salary.grossAmount,
                                advances: salary.advances,
                                netAmount: salary.netAmount,
                                outstandingAdvances: salary.outstandingAdvances
                            }
                        });

                        const applied = await applyPaymentToAdvances(emp.id, salary.advances || 0, tx);
                        let result = created;
                        if (applied && applied !== salary.advances) {
                            result = await tx.salaryRecord.update({ where: { id: created.id }, data: { advances: applied, netAmount: created.grossAmount - applied } });
                        }
                        return result;
                    });

                    summary.created += 1;
                    summary.details.push({ employeeId: emp.id, department: dept, salaryId: txRes.id });
                } catch (err) {
                    summary.errors += 1;
                    const detail = {
                        employeeId: emp.id,
                        userId: emp.userId,
                        department: dept,
                        error: err?.message || String(err),
                    };
                    // include stack if available
                    if (err?.stack) detail.stack = err.stack;
                    summary.details.push(detail);
                    // Log full context server-side for debugging (include setting id and date range)
                    // eslint-disable-next-line no-console
                    console.error('Failed to generate fixed salary for employee', { employee: emp.id, userId: emp.userId, department: dept, settingId: s.id, startDate: fromDate, endDate: toDate, error: err?.message, stack: err?.stack });
                }
            }
        }

        return res.status(201).json({ message: 'Fixed salaries generated', summary });
    } catch (err) {
        errorChecking(res, err);
    }
}

export const getFixedSalary = async (req, res) => {
    try {
        const user = req.user; // from the authenticate middleware
        const { startDate, endDate } = req.query;

        const fromDate = startDate ? new Date(startDate) : new Date(new Date().getFullYear(), new Date().getMonth(), 1);
        const toDate = endDate ? new Date(endDate) : new Date();

        // Find salary records that overlap the requested range.
        // Overlap condition: record.startDate <= toDate AND record.endDate >= fromDate
        let whereClause = {
            AND: [
                { startDate: { lte: toDate } },
                { endDate: { gte: fromDate } }
            ]
        }

        // If the user is a Palleter or Operator or supervisor, restrict to their own salaries
        if (user.role === 'EMPLOYEE'){
            if (!user.userId){
                return res.status(400).json({ message: "User ID not found in request." });
            }
            
            const employee = await prisma.employeeProfile.findUnique({
                where: { userId: user.userId }
            });
            
            // Accept common fixed-department roles in a case-insensitive manner
            const dept = (employee.department || '').toLowerCase();
            if (!employee || (dept !== 'palleter' && dept !== 'operator' && dept !== 'supervisor')){
                return res.status(403).json({ message: "Access denied. Not a valid palleter or operator." });
            }
            whereClause.employeeId = employee.id;
        }

        // Managers may view all fixed salary records; no department restriction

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
                                email: true,
                            }
                        }
                    }
                }
            }
        })

        res.status(200).json({
            message: "Fixed salary records fetched successfully",
            salaries
        })
    } catch (err) {
        errorChecking(res, err);
    }
}

