// Manager Routes

import express from 'express';
import authenticate from '../../middlewares/authentication/authenticate.js';
import { deleteManagerById, deleteOwnManagerAccount } from '../../controllers/manager/managerController.js';
import restrictTo from '../../middlewares/authentication/restrictTo.js';

const router = express.Router();

// @desc    Delete Manager's Own Account
// @route   DELETE /api/auth/manager/delete
// @access  Private (Only logged-in managers can delete their own account)
router.delete('/delete', authenticate, restrictTo("MANAGER"), deleteOwnManagerAccount);

// @desc    Delete Manager by ID (Admin only)
// @route   DELETE /api/admin/manager/delete/id/:id
// @access  Private (Admin only)
router.delete('/delete/id/:id', authenticate, restrictTo("MANAGER"), deleteManagerById);

export default router;
