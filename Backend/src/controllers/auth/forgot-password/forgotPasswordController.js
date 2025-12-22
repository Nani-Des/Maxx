// This is the forgot password controller
/**
 * Request OTP for password reset
 * Route: POST /api/auth/forgot-password
 * Body: { email: "user@gmail|yahoo.com" }
 */

import prisma from '../../../../config/prisma.js'
import bcrypt from 'bcryptjs'
import { errorChecking } from '../../../utils/errorConsole.js' 
import { sendOtpEmail } from '../../../utils/sendEmail.js';

export const requestPasswordReset = async (req, res) => {
    try {
        const { email } = req.body;

        // First, Making sure the email is provided from the user
        if (!email){
            return res.status(400).json({ message: 'Email is required' });
        }

        // Second, Checking if the user exists in the database
        const user = await prisma.user.findUnique({ where: { email } });
        if (!user) {
            console.warn(`Password reset requested for non-existent email: ${email}`)
            return res.status(200).json({
                message: 'If that account exists, a reset OTP has been sent.',
            })
        }

        // third, check recent password reset entry
        const lastReset = await prisma.passwordReset.findFirst({
            where: { userId: user.id },
            orderBy: { createdAt: 'desc' },
        });
        if (lastReset) {
            const now = new Date();
            const coolDownMinutes = 1 // Minimum of wait time between request. Time before you can send another request
            if (lastReset.lastRequestAt && now - lastReset.lastRequestAt < coolDownMinutes * 60 * 1000){
                return res.status(429).json({ 
                    message: `Please wait ${coolDownMinutes} minute(s) before requesting another One Time Password(OTP)` 
                });
            }
        }

        // Fourth, generate a random 6-digit OTP
        const otp = Math.floor(100000 + Math.random() * 900000).toString();

        // Fifth, Hash the OTP before saving it to the DB
        const otpHash = await bcrypt.hash(otp, 10)
        
        // Sixth, Save the reset quest in DB
        await prisma.passwordReset.create({
            data: {
                userId: user.id,
                otpHash,
                otpExpiresAt: new Date(Date.now() + 1000 * 60 * 10), // Expires in 10 minutes
                attempts: 0,
                maxAttempts: 5,
                requestCount: lastReset ? lastReset.requestCount + 1 : 1,
                lastRequestAt: new Date(),
                ipAddress: req.ip,
            }
        })

        // 7. TODO: Send OTP to user email — integrate with email service later
        console.log(`DEBUG: OTP for ${email} is ${otp}`); // REMOVE in production

        // Send OTP to user's email
        const domain = email.split('@')[1].toLowerCase();
        const provider = domain.includes('yahoo') ? 'yahoo' : 'gmail'
        await sendOtpEmail(email, otp, provider);

        res.status(200).json({
            message: 'If that account exists, a reset OTP has been sent.'
        })

    } catch (err) {
        errorChecking(res, err)
    }
}
