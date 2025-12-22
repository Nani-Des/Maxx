// This file is used to join the driver report to the Driver assistant

import prisma from "../../../config/prisma.js";
import { errorChecking } from "../../utils/errorConsole.js";

export const assignAssistantToReport = async (req, res) => {
    try {
        const { driverReportId, assistantId } = req.body;

        if (!driverReportId || !assistantId ) {
            return res.status(400).json({ message: 'driverReportId and assistantId are required'});
        }

        // Prevent duplicates
        const exists = await prisma.driverReportAssistant.findFirst({
            where: {driverReportId, assistantId},
        });

        if (exists) {
            return res.status(409).json({ message: 'This Assistant has been already assigned to this report'})
        }

            // Enforce maximum of 2 assistants per report
            const currentCount = await prisma.driverReportAssistant.count({ where: { driverReportId } });
            if (currentCount >= 2) {
                return res.status(400).json({ message: 'Cannot assign more than 2 assistants to a report', maxAllowed: 2 });
            }

        const newAssignment = await prisma.driverReportAssistant.create({
            data: {
                driverReportId,
                assistantId,
            }
        })

        // Fetch assistant details for audit metadata
        const assistantDetails = await prisma.employeeProfile.findUnique({
            where: { id: assistantId },
            include: { user: { select: { id: true, name: true, email: true } } }
        });

        const assistantMeta = assistantDetails
            ? {
                assistantId: assistantDetails.id,
                userId: assistantDetails.userId,
                name: assistantDetails.user?.name ?? null,
                email: assistantDetails.user?.email ?? null,
                department: assistantDetails.department ?? null,
                phone: assistantDetails.phone ?? null,
            }
            : null;

        // Create audit row recording this assignment
        try {
            await prisma.driverReportAudit.create({
                data: {
                    reportId: driverReportId,
                    action: 'ASSIGN_ASSISTANT',
                    performedById: req.user?.userId ?? null,
                    reason: null,
                    meta: {
                        assistant: assistantMeta,
                        assignedAt: new Date().toISOString(),
                    },
                }
            });
        } catch (auditErr) {
            // Log but don't fail the API call because audit insertion shouldn't block core functionality
            console.error('Failed to create driver report audit for assignment:', auditErr);
        }

        res.status(201).json({ message: 'Assistant assigned', assignment: newAssignment})

    } catch (err) {
        errorChecking(res, err)
    }
}


