// This file is used to set fixed salaries of employees

import prisma from "../../../config/prisma.js";
import { errorChecking } from "../../utils/errorConsole.js";

export const setFixedSalaries = async (req, res) => {
    try {
        const { department, amount } = req.body;
        const { user } = req;

        if (!department || !amount || isNaN(amount)) {
            return res.status(400).json({ message: "Please enter the department (eg format: 'Palleter', 'Operations Manager') and amount is entered and a number"})
        }

        const manager = await prisma.user.findUnique({
            where: {id: user.userId}
        })

        // Check latest setting for department to avoid duplicate identical entries
        const latestSetting = await prisma.fixedSalarySetting.findFirst({
            where: { department },
            orderBy: { createdAt: 'desc' }
        });

        if (latestSetting) {
            // Update the latest setting for this department
            const updated = await prisma.fixedSalarySetting.update({
                where: { id: latestSetting.id },
                data: {
                    amount: amount
                },
                include: {
                    createdBy: {
                        select: {
                            name: true,
                            email: true
                        }
                    }
                }
            });

            return res.status(200).json({
                success: true,
                message: `Fixed salary for ${department} updated`,
                salary: updated
            })
        }

        const salary = await prisma.fixedSalarySetting.create({
            data: {
                createdById: manager.id,
                department: department,
                amount: amount
            },
            include: {
                createdBy: {
                    select: {
                        name: true,
                        email: true
                    }
                }
            }
        })

        return res.status(201).json({
            success: true,
            message: `Fixed Salary Set for ${department}`,
            salary
        })

    } catch (err) {
        errorChecking(res, err)
    }
}

