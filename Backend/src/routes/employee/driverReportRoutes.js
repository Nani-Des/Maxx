// This file defines and exposes API routes for drivers' daily activity report

import express from 'express';
import { submitDriverReport, getMyReports, approveDriverReport, supervisorUpdateReport, getSupervisorReports } from '../../controllers/employee/driverReportController.js';
import { createBacklogRequest, checkBacklogPermission } from '../../controllers/backlogController.js';
import { getBacklogRequestById, listBacklogAssignments } from '../../controllers/backlogController.js';
import authenticate from '../../middlewares/authentication/authenticate.js';
import restrictTo from '../../middlewares/authentication/restrictTo.js';
import { assignAssistantToReport } from '../../controllers/accounts/assignAssistantController.js';


const router = express.Router();

// @route   POST /api/driver-report/submit
// @desc    Submit daily response (loads, sales, gifts, etc)
// Private  Authenticated supervisor only
router.post('/submit', authenticate, restrictTo('SUPERVISOR'), submitDriverReport);

// Supervisor requests manager permission to backfill reports for a date range
router.post('/backlog-requests', authenticate, restrictTo('SUPERVISOR'), createBacklogRequest);

// Check whether supervisor has an active granted backlog for a date/reportType
router.get('/backlog-requests/check', authenticate, restrictTo('SUPERVISOR'), checkBacklogPermission);

// @desc    Supervisor can view their backlog request details
// @route   GET /api/driver-report/backlog-requests/:id
// @access  Supervisor only
router.get('/backlog-requests/:id', authenticate, restrictTo('SUPERVISOR'), getBacklogRequestById);

// @desc    GET assignments for a backlog request
// @route   GET /api/driver-report/backlog-requests/:id/assignments
// @access  Supervisor only
router.get('/backlog-requests/:id/assignments', authenticate, restrictTo('SUPERVISOR'), listBacklogAssignments);

// @route GET /api/driver-report/submitted 
// @desc reports created by the authenticated supervisor/Only ones created by that supervisor
// Private  Authenticated supervisor only
router.get('/submitted', authenticate, restrictTo('SUPERVISOR'), getSupervisorReports);

// @route   PATCH /api/driver-report/:id
// @desc    Approve/disapprove of report
// Private  Authenticated Driver only
router.patch('/:id', authenticate, restrictTo("EMPLOYEE", "MANAGER"), approveDriverReport)

// @route   PATCH /api/driver-report/:id/update
// @desc    Update the report
// Private  Authenticated Supervisor only
router.patch('/:id/update', authenticate, restrictTo("SUPERVISOR"), supervisorUpdateReport)

// @route   GET /api/driver-report/my
// @desc    Get paginated driver reports for the authenticated driver
// @access  Private - EMPLOYEE
router.get('/my', authenticate, restrictTo('EMPLOYEE'), getMyReports);

// @route   POST /api/driver-report/assign-assistant
// @desc    Allow the manager to join a particular driver's assistant to the report
// @access  Private. Only managers and supervisors can join/assign
router.post('/assign-assistant', authenticate, restrictTo("MANAGER","SUPERVISOR"),assignAssistantToReport)



export default router;
