// Allows to view the Employee Dashboard. Technically it brings the user (Employee) information

import express from 'express'
import authenticate from '../../middlewares/authentication/authenticate.js'
import prisma from '../../../config/prisma.js'

const router = express.Router();

router.get('/dashboard', authenticate, async(req, res) => {
    try {
        // Getting the userId from the authenticated (authenticate file) request
        const userId = req.user.userId

        // Find the user and Provide the Employee details
        const user = await prisma.user.findUnique ({
            where: {id: userId},
            include: {employeeProfile: true}
        })

        // Return the Employee profile
        res.json({ user })

    } catch (err) {
        console.log(err)
        res.status(500).json({
            message: "Something went Wrong" , error: err.message
        })
    }
})


export default router