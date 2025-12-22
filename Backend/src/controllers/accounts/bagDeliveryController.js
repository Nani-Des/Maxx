// This file allows the manager to record the bulk delivery of bags to the warehouse/company

import prisma from "../../../config/prisma.js";
import { checkManager } from "../../utils/bags_helpers/managerHelper.js";

// POST /api/bag/deliveries
// @desc Record the bulk delivery of bags to the warehouse/company
// @access Private (Only managers can access this route)
export const createBagDelivery = async (req, res) => {
    try {
        // Get the data from the body
        const { 
            quantityDelivered, 
            notesTaken,
            supplierName
         } = req.body;
        const userId = req.user?.userId; // Get the userID from the token
        const manager = await checkManager(userId); // Checks to see if the token/user is a manager

        // Create record in the database
        const delivery = await prisma.bagDeliveryRecord.create({
            data:{
                managerId: manager.id,
                quantity: quantityDelivered,
                deliveryDate: new Date(),
                notes: notesTaken || null,
                supplier: supplierName || null,
            }
        })

        const user = await prisma.user.findUnique({
            where: {id: userId},
            select: {
                id: true,
                name: true,
                email: true,
                role: true
            }
        })

        // If successful
        return res.status(201).json({
            message: 'Bagging delivery saved successfully', 
            data: {
                ...delivery,
                manager: {
                    name: user.name,
                    email: user.email,
                    role: user.role,
                    department: manager.department
                }
            }
        })
    } catch (err) {
        // If there is an error
        return res.status(500).json({
            success: false,
            message: 'Server error',
            error: err.message,
        })
    }
}

// GET /api/bag/deliveries
// @desc Get all bag delivery records
// @access Private (Only managers can access this route)
export const getAllBagDeliveries = async (req, res) => {
    try {
        const userId = req.user?.userId; // Get the userID from the token
        await checkManager(userId); // Checks to see if the token/user is a manager

        const deliveries = await prisma.bagDeliveryRecord.findMany({
            orderBy: { deliveryDate: 'desc'},
            include: {
                manager: {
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
        })

        return res.status(200).json({
            message: 'Bagging deliveries retrieved successfully', 
            data: deliveries
        })
    } catch (err) {
        // If there is an error
        return res.status(500).json({
            success: false,
            message: 'Server error',
            error: err.message,
        })
    }
}

