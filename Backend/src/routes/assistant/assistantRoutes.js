import express from 'express'
import authenticate from '../../middlewares/authentication/authenticate.js'
import restrictTo from '../../middlewares/authentication/restrictTo.js'
import { getAssignedReports } from '../../controllers/assistant/assistantReportsController.js'

const router = express.Router();

// Assistant: get reports assigned to the logged-in assistant
router.get('/reports', authenticate, restrictTo('EMPLOYEE', 'MANAGER', 'SUPERVISOR'), getAssignedReports);

export default router;
