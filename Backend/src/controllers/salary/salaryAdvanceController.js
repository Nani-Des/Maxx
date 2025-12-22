// This controller is used to handle salary advance requests

import prisma from '../../../config/prisma.js'

export const createSalaryAdvance = async (req, res) => {
    try {
        const { employeeId, amount, reason } = req.body;

        // Check if the requester(i.e the one issuing) is manager
        if (req.user?.role !== 'MANAGER') {
            return res.status(403).json({ 
                message: 'Only Managers can issue salary advances'
            })
        } 

        // Parse and validate employeeId and amount (frontend may send strings)
        const employeeIdInt = parseInt(employeeId);
        const amountFloat = parseFloat(amount);
        if (Number.isNaN(employeeIdInt) || Number.isNaN(amountFloat) || amountFloat <= 0) {
            return res.status(400).json({
                message: 'Make sure to select employee and enter a numeric amount greater than 0'
            })
        }

        // Try to find EmployeeProfile by profile id first (employeeProfile.id)
        let employee = await prisma.employeeProfile.findUnique({
            where: { id: employeeIdInt },
            include: {
                user: {
                    select: {
                        id: true,
                        name: true,
                        email: true,
                        role: true
                    }
                }
            }
        });

        // If not found, maybe the frontend sent the user's id (user.id). Try to find by userId.
        if (!employee) {
            const maybeUserId = employeeIdInt;
            employee = await prisma.employeeProfile.findFirst({
                where: { userId: maybeUserId },
                include: {
                    user: {
                        select: { id: true, name: true, email: true, role: true }
                    }
                }
            });
        }

        // if the employee does not exist throw an error
        if (!employee) {
            return res.status(404).json({
                message: 'Employee not found. Make sure you selected an employee from the list.'
            });
        }

        // Use the resolved EmployeeProfile.id (profile id) when creating the record
        const profileId = employee.id;

        // Creating the record in the database
        const newAdvance = await prisma.salaryAdvance.create({
            data: {
                employeeId: profileId,
                amount: amountFloat,
                remainingAmount: amountFloat,
                reason: reason || null
            },
        });

        res.status(201).json({ 
            message: 'Salary advance recorded successfully', 
            data: {
                ...newAdvance,
                employee: {
                    name: employee.user.name,
                    email: employee.user.email,
                    department: employee.department
                }
            }
        })

    } catch (err) {
        console.error('Error creating salary advance: ', err)
        res.status(500).json({
            success: false,
            message: 'Server error',
            error: err.message
        })
    }
}

export const viewSalaryAdvance = async (req, res) => {
    try {
        if (req.user?.role !== 'MANAGER') {
            return res.status(403).json({ 
                message: 'Only Managers can view all salary advances'
            })
        }

        // Optional query params for filtering
        const { employeeId, startDate, endDate } = req.query;

        const where = {};

        // Resolve employeeId: allow either employeeProfile.id or user's id
        if (employeeId) {
            const parsed = Number.parseInt(employeeId);
            if (!Number.isNaN(parsed)) {
                // Try to find a matching employee profile by id first
                const asProfile = await prisma.employeeProfile.findUnique({ where: { id: parsed } });
                if (asProfile) {
                    where.employeeId = asProfile.id;
                } else {
                    // Try by userId
                    const asByUser = await prisma.employeeProfile.findFirst({ where: { userId: parsed } });
                    if (asByUser) where.employeeId = asByUser.id;
                }
            }
        }

        // Date range filtering on dateIssued (fallback to createdAt if missing)
        if (startDate || endDate) {
            where.AND = [];
            if (startDate) {
                const s = new Date(startDate);
                if (!Number.isNaN(s.getTime())) {
                    where.AND.push({ dateIssued: { gte: s } });
                }
            }
            if (endDate) {
                const e = new Date(endDate);
                if (!Number.isNaN(e.getTime())) {
                    // include the whole day by setting time to end of day
                    e.setHours(23, 59, 59, 999);
                    where.AND.push({ dateIssued: { lte: e } });
                }
            }
            // If no valid date parsed, remove AND
            if (where.AND.length === 0) delete where.AND;
        }

        // Fetch advances with filters
        const salaryAdvance = await prisma.salaryAdvance.findMany({
            where,
            orderBy: { dateIssued: 'desc' },
            include: {
                employee: {
                    include: {
                        user: {
                            select: {
                                id: true,
                                name: true,
                                email: true,
                                role: true,
                            }
                        }
                    }
                }
            }
        });

        // Compute aggregate sum efficiently via prisma.aggregate when possible
        const agg = await prisma.salaryAdvance.aggregate({
            _sum: { amount: true },
            where,
        });
        const totalAdvances = (agg && agg._sum && agg._sum.amount) ? agg._sum.amount : 0;
        const totalCount = salaryAdvance.length;

        res.status(200).json({ 
            message: 'Salary advance records retrieved successfully', 
            summary: {
                totalAdvances: totalAdvances,
                totalCount: totalCount,
                averageAdvance: totalCount > 0 ? totalAdvances / totalCount : 0
            },
            data: salaryAdvance,
        })

    } catch (err) {
        console.error('Error retrieving salary advances: ', err)
        res.status(500).json({
            success: false,
            message: 'Server error',
            error: err.message
        })
    }
}
