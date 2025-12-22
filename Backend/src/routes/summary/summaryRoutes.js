// For the routes for the various summaries

import express from 'express';
import { getSummary } from '../../controllers/manager/summaryController.js';
import authenticate from '../../middlewares/authentication/authenticate.js';
import restrictTo from '../../middlewares/authentication/restrictTo.js';

const router = express.Router();

/**
 * @route   GET /api/manager/summary eg: GET /api/manager/summary?startDate=2025-07-01&endDate=2025-07-31
 * @desc    Get summary of the reports:
 *         - Managers: Can view/query to get the summaries can add the date range(which is optional) default is today
 * @access  Only managers
 */

router.get("/summary", authenticate, restrictTo("MANAGER"), getSummary);


export default router;
