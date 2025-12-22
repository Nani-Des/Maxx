// This file is what verifies the the otp sent

/**
 * Verify OTP for password reset
 * Route: POST /api/auth/verify-reset-otp
 * Body: { email: "user@gmail|yahoo.com", otp eg.: "123456" }
*/

import prisma from '../../../../config/prisma.js'
import bcrypt from 'bcryptjs'
import { errorChecking } from '../../../utils/errorConsole.js';

export const verifyResetOtp = async (req, res) => {
    try {
        const { email, otp } = req.body;

        // First, Validate the input
        if (!email || !otp) {
            return res.status(400).json({ 
                message: "Email and OTP are required and valid"
            })
        }

        // Second, find the user
        const user = await prisma.user.findUnique({ where: { email } });
        if (!user) {
            console.warn(`Password reset requested for non-existent email: ${email}`)
            return res.status(400).json({ message: 'Invalid email or OTP.' })
        }

        // Third, find the latest password reset request from the database
        const resetRecord = await prisma.passwordReset.findFirst({
            where: { userId: user.id },
            orderBy: { createdAt: 'desc' },
        });

        if (!resetRecord) {
            return res.status(400).json({ message: 'Invalid email or OTP.' })
        }

        const now = new Date();

        // Four, Check if account is locked due to wrong number of attempts
        if (resetRecord.lockUntil && now < resetRecord.lockUntil){
            return res.status(403).json({
                message: `Too many wrong attempts, Try again after ${resetRecord.lockUntil.toLocaleString()}.`,
            });
        }

        // 5. Checking to see if the OTP is expired
        if (now > resetRecord.otpExpiresAt) {
            return res.status(400).json({ message: 'OTP has expired. Please request a new one.' });
        }

        // 6. Comparing provided OTP with stored hash
        const otpString = String(otp); // Ensure it's a string before hashing
        if (!/^\d{6}$/.test(otpString)) { // Make sure it is a numeric string with exactly 6 digits
            return res.status(400).json({ message: 'Invalid OTP format. Must be 6 digits.' });
        }
        const isMatch = await bcrypt.compare(otpString, resetRecord.otpHash);

        if (!isMatch) {
            // Increment wrong attempt count
            const updatedAttempts = resetRecord.attempts + 1;
            let lockUntil = resetRecord.lockUntil;

            // If max number of attempts are exceeded, set the exponential lock
            if (updatedAttempts >= resetRecord.maxAttempts){
                const lockHours = Math.pow(2, Math.floor(updatedAttempts/ resetRecord.maxAttempts)); // So the max in the database which is 5 possible divided by what is set in the database as max attempt number(which is also 5)
                lockUntil = new Date(now.getTime() + lockHours * 60 * 60 * 1000);
            }

            await prisma.passwordReset.update({
                where: { id: resetRecord.id },
                data: {
                    attempts: updatedAttempts,
                    lockUntil,
                },
            });

            return res.status(400).json({ message: 'Invalid email or OTP.' })
        }

        // 7. If the OTP is valid, we mark verification as a success
        await prisma.passwordReset.update({
            where: { id: resetRecord.id },
            data: { attempts: 0 }, // reset attempts on success
        });

        return res.status(200).json({ 
            message: 'OTP verified successfully.',
            userType: user.role.toLowerCase() // Return user type for navigation in the frontend
        })

    } catch (err) {
        errorChecking(res, err, "Error Verifying OTP.");
    }
}

