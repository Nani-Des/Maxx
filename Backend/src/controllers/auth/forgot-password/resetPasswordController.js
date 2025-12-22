// File that always for updating the password in the database

/**
 * Reset Password after OTP verification
 * Route: POST /api/auth/reset-password
 * Body: { email: "user@gmail|yahoo.com", otp: "123456", newPassword: "SecurePass123" }
 */

import prisma from "../../../../config/prisma.js";
import bcrypt from "bcryptjs";
import { errorChecking } from "../../../utils/errorConsole.js";

export const resetPassword = async (req, res) => {
    try {
        const { email, otp, newPassword } = req.body;

        // First, Validate input
        if (!email || !otp || !newPassword){
            return res.status(400).json({ message: 'Email, OTP, and new Password are required' });
        }

        if (newPassword.length < 6) {
            return res.status(400).json({ message: 'Password must be at least 6 characters long.' });
        }
        console.log("Debug", email, otp, newPassword)

        // 2. Finding the user in the database
        const user = await prisma.user.findUnique({ where: { email } })
        if (!user) {
            return res.status(400).json({ message: 'Invalid email or OTP' });
        }

        console.log("Debug: ", user.email);

        // 3. Finding the latest password reset request
        const resetRecord = await prisma.passwordReset.findFirst({
            where: { userId: user.id },
            orderBy: { createdAt: 'desc' }
        })
        console.log("Debug: ", resetRecord);
        if (!resetRecord) {
            return res.status(400).json({ message: 'Invalid email or OTP' });
        }

        const now = new Date();

        // 4. Checking if OTP is expired
        if (now > resetRecord.otpExpiresAt) {
            return res.status(400).json({ message: 'OTP code has expired. Please request a new one. '});
        }

        // 5. Comparing OTP with stored hash
        const otpString = String(otp);
        if (!/^\d{6}$/.test(otpString)) { // Make sure it is a numeric string with exactly 6 digits
            return res.status(400).json({ message: 'Invalid OTP format. Must be 6 digits.' });
        }
        console.log("Debug: ", otpString);
        const isMatch = await bcrypt.compare(otpString, resetRecord.otpHash);
        if (!isMatch) {
            return res.status(400).json({ message: 'Invalid email or OTP.' })
        }

        // Hash new password
        const hashedPassword = await bcrypt.hash(newPassword, 10)

        // 7. Update user password
        await prisma.user.update({
            where: { id: user.id },
            data: { password: hashedPassword },
        });

        // 8. Delete reset record (so OTP can't be reused)
        await prisma.passwordReset.delete({
            where: { id: resetRecord.id },
        });

        return res.status(200).json({ message: 'Password has been reset successfully. ' });
    } catch (err) {
        errorChecking(res, err)
    }
}


