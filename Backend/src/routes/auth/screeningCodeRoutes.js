// Routes for the Screening Code Controller

import express from "express";
import { generateCodeController, revokeCodeController, verifyCodeController, getCodesController, deleteCodeController } from "../../controllers/auth/screeningCodeController.js";
import authenticate from '../../middlewares/authentication/authenticate.js'
import restrictTo from '../../middlewares/authentication/restrictTo.js';


const router = express.Router();

/**
 * @route   POST api/auth/manager/codes
 * @desc    Allows for manager to generate the code
 * @access  Private. Manager Only
 */
router.post("/manager/codes", authenticate, restrictTo("MANAGER"), generateCodeController)

// List codes for manager
router.get('/manager/codes', authenticate, restrictTo('MANAGER'), getCodesController)

// Manager delete code
router.delete('/manager/codes/:id', authenticate, restrictTo('MANAGER'), deleteCodeController)

/**
 * @route   PATCH api/auth/manager/codes/:id/revoke
 * @desc    Allows for manager to revoke (disable) the code
 * @access  Private. Manager Only
 */
router.patch("/manager/codes/:id/revoke", authenticate, restrictTo("MANAGER"), revokeCodeController) // Updating the revoke status

// Employee Registration
router.post("/employee/codes/verify",verifyCodeController)

export default router
