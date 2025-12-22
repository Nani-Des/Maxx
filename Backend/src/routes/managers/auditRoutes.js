import express from 'express';
import authenticate from '../../middlewares/authentication/authenticate.js';
import restrictTo from '../../middlewares/authentication/restrictTo.js';
import { getBaggingRecordAudits, getDriverReportAudits } from '../../controllers/managers/auditController.js';

const router = express.Router();

// @desc    View bagging report audit as from supervisor as well as approval or rejection from employee
// @route   GET /api/manager/audits/bagging
// optional, you can add filters. Eg: GET /api/manager/audits/bagging?skip=0&take=50
// @access  Private. Only managers can View Audits
router.get('/audits/bagging', authenticate, restrictTo('MANAGER'), getBaggingRecordAudits);

// @desc    View driver report audit as from supervisor as well as approval or rejection from employee
// @route   GET /api/manager/audits/driver-reports
// optional, you can add filters. Eg: GET /api/manager/audits/driver-reports?skip=0&take=50
// @access  Private. Only managers can View Audits
router.get('/audits/driver-reports', authenticate, restrictTo('MANAGER'), getDriverReportAudits);

export default router;
