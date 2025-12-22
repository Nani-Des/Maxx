// Controller for managing driver assistants

import prisma from "../../../config/prisma.js";
import { errorChecking } from "../../utils/errorConsole.js";

// @desc    Get all driver assistants
// @route   GET /api/manager/assistants
// @access  Private. Only managers can view all assistants
export const getAllAssistants = async (req, res) => {
    try {
        const { role } = req.user;

        // Allow only managers or supervisors to view this route
        if (role !== 'MANAGER' && role !== 'SUPERVISOR') {
            return res.status(403).json({
                message: 'Access Denied. Only managers and supervisors can get all assistants'
            });
        }

        // Fetch all employees with department containing "assistant" or "Driver's Assistant"
        const assistants = await prisma.employeeProfile.findMany({
            where: {
                OR: [
                    { department: { contains: 'assistant', mode: 'insensitive' } },
                    { department: { contains: "Driver's Assistant" } },
                    { department: { contains: 'Driver Assistant' } }
                ]
            },
            include: {
                user: {
                    select: {
                        id: true,
                        name: true,
                        email: true,
                        role: true
                    }
                }
            },
            orderBy: {
                user: {
                    name: 'asc'
                }
            }
        });

        res.status(200).json({
            message: 'Assistants fetched successfully',
            assistants
        });

    } catch (err) {
        errorChecking(res, err);
    }
};

// @desc    Get assistants assigned to a specific report
// @route   GET /api/manager/reports/:reportId/assistants
// @access  Private. Only managers can view report assistants
export const getReportAssistants = async (req, res) => {
    try {
        const { role } = req.user;
        const { reportId } = req.params;

        // Allow only managers or supervisors to view this route
        if (role !== 'MANAGER' && role !== 'SUPERVISOR') {
            return res.status(403).json({
                message: 'Access Denied. Only managers and supervisors can access a specific report'
            });
        }

        // Fetch assistants assigned to this report
        const assignedAssistants = await prisma.driverReportAssistant.findMany({
            where: {
                driverReportId: reportId
            },
            include: {
                assistant: {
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
                }
            }
        });

        res.status(200).json({
            message: 'Report assistants fetched successfully',
            assignedAssistants
        });

    } catch (err) {
        errorChecking(res, err);
    }
};
