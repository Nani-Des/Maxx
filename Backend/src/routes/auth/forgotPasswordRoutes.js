import express from 'express'
import { requestPasswordReset } from '../../controllers/auth/forgot-password/forgotPasswordController.js'
import { verifyResetOtp } from '../../controllers/auth/forgot-password/verifyResetOtpController.js';
import { resetPassword } from '../../controllers/auth/forgot-password/resetPasswordController.js';

const router = express.Router();

/**
 * @access  All Users
 * @desc    For sending the code to the email
 * @route   '/api/auth/forget-password'
 */
router.post('/forgot-password', requestPasswordReset);

/**
 * @access  All Users
 * @desc    For verifying the otp code
 * @route   '/api/auth/verify-reset-otp'
 */
router.post('/verify-reset-otp', verifyResetOtp);

/**
 * @access  All Users
 * @desc    For resetting the password
 * @route   '/api/auth/reset-password'
 */
router.post('/reset-password', resetPassword);

export default router;