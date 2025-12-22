// This file is used to check the remaining bag inventory. So what was supplied minus what has been used

import prisma from "../../../config/prisma.js"
import { checkManager } from "../../utils/bags_helpers/managerHelper.js";

// GET /api/bag/inventory 
// @access // Private. Only Manager views remaining bags
export const getBagInventorySummary = async (req, res) => {
    try {
        const userId = req.user?.userId;
        await checkManager(userId);

        const totalDelivered = await prisma.bagDeliveryRecord.aggregate({
            _sum: {quantity: true},
        });

        const totalUsed = await prisma.baggingRecord.aggregate({
            _sum: { bagsCount: true }
        })

        const delivered = totalDelivered._sum.quantity || 0
        const used = totalUsed._sum.bagsCount || 0
        const remaining = delivered - used;

        return res.status(200).json({
            totalDelivered: delivered,
            totalUsed: used,
            remainingBags: remaining
        })
    } catch (err) {
        return res.status(500).json({
            success: false,
            message: 'Server error',
            error: err.message
        })
    }
}


