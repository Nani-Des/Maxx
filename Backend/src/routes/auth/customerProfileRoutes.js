// Allows to view the Customer Dashboard. Technically it brings the user (Customer) information

import express from 'express'
import authenticate from '../../middlewares/authentication/authenticate.js'
import prisma from '../../../config/prisma.js'

const router = express.Router();

router.get('/dashboard', authenticate, async(req, res) => {
    try {
        // Get user ID from the authenticated request
        const userId = req.user.userId;

        // Find the User and include their customer profile
        const user = await prisma.user.findUnique ({
            where: { id: userId},
            include: {customerProfile: true},
        });

        // Return the customer Profile
        res.json ({ user });
    } catch (err) {
        console.log(err) 
        res.status(500).json({
            message: 'Something went wrong', error: err.message
        })
    }
})

export default router;
