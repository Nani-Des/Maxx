import prisma from "../../../config/prisma.js";
import { checkManager } from "../../utils/bags_helpers/managerHelper.js";
import { errorChecking } from "../../utils/errorConsole.js";

/**
 * Create a new announcement
 * Only managers can make an announcement
 */
export const createAnnouncement = async (req, res) => {
    try {
        const { title, content, expiresAt, audiences } = req.body;

        // Validate required fields
        if (!title || !content || !audiences || !Array.isArray(audiences) || audiences.length === 0) {
            return res.status(400).json({
                status: 'error',
                message: 'Please provide title, content, and at least one audience'
            });
        }

        //Making sure only managers can do this
        const managerId = req.user.userId;
        checkManager(managerId)

        // First validate the audiences are valid enum values
        if (!audiences.every(audience => ['CUSTOMER', 'EMPLOYEE', 'SUPERVISOR'].includes(audience))) {
            return res.status(400).json({
                status: 'error',
                message: 'Invalid audience type. Must be either CUSTOMER or EMPLOYEE or SUPERVISOR'
            });
        }

        const announcement = await prisma.announcement.create({
            data: {
                title,
                content,
                expiresAt: expiresAt ? new Date(expiresAt) : null,
                createdBy: managerId,
                audiences: {
                    create: audiences.map(audience => ({ audience })),
                },
            },
            include: {
                audiences: {
                    select: {
                        audience: true
                    }
                }
            },
        });

        res.status(201).json({
            status: 'success',
            data: announcement,
        });

    } catch (err) {
        errorChecking(res, err, "Error creating announcement");
    }
}

/**
 * Get announcements by audience
 * Eg: /api/announcement?audience=CUSTOMER
 */
export const getAnnouncements = async (req, res) => {
    try {
        const { audience } = req.query;

        const announcements = await prisma.announcement.findMany({
            where: {
                isActive: true,
                OR: [
                    { expiresAt: null },
                    { expiresAt: { gt: new Date() } },
                ],
                audiences: audience
                ? { some: { audience } } // Filter by specific audience if provided
                : undefined,
            },
            orderBy: { createdAt: 'desc' },
            include: {
                audiences: {
                    select: {
                        audience: true
                    }
                }
            },
        });

        res.json({
            status: "Success",
            data: announcements
        });
    } catch (err) {
        errorChecking(res, err, "Error fetching announcements:");
    }
}

/**
 * Update an announcement + audiences
 */
export const updateAnnouncement = async (req, res) => {
    try {
        const { id } = req.params;
        const { title, content, isActive, expiresAt, audiences } = req.body;

        // First update announcement
        const updated = await prisma.announcement.update({
            where: { id: Number(id) },
            data: {
                title,
                content,
                isActive,
                expiresAt: expiresAt ? new Date(expiresAt) : null,
            },
        });

        // Replace audience if provided
        if (audiences) {
            // delete old
            await prisma.audienceOnAnnouncement.deleteMany({
                where: { announcementId: updated.id },
            });

            // add new
            await prisma.audienceOnAnnouncement.createMany({
                data: audiences.map(audience => ({
                    announcementId: updated.id,
                    audience,
                })),
            });
        }

        const announcement = await prisma.announcement.findUnique({
            where: { id: updated.id },
            include: { audiences: true },
        });

        res.json({
            status: "success",
            data: announcement
        });
    } catch (err) {
        errorChecking(res, err, "Error updating announcement:")
    }
}

/**
 * Delete Announcement
 */
export const deleteAnnouncement = async (req, res) => {
    try {
        const { id } = req.params;
        const announcementId = Number(id);

        // First, delete all related audience records
        await prisma.audienceOnAnnouncement.deleteMany({
            where: { 
                announcementId: announcementId 
            }
        });
        
        // Then delete the announcement
        await prisma.announcement.delete({
            where: {
                id: announcementId
            }
        });
        
        res.json({
            status: 'Success',
            message: 'Announcement deleted'
        });
    } catch (err) {
        errorChecking(res, err, "Error deleting announcement")
    }
}

