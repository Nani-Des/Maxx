// Manager Dashboard

import express from 'express';
import authenticate from '../../middlewares/authentication/authenticate.js';
import { deleteCustomerByEmail, deleteCustomerById, deleteEmployeeByEmail, deleteEmployeeById, viewAllCustomers, viewAllEmployees, viewDashboard } from '../../controllers/manager/managerController.js';
import restrictTo from '../../middlewares/authentication/restrictTo.js';
import { validateModelName } from '../../middlewares/validateModel_ByID.js';
import { validateModelName_Email } from '../../middlewares/validateModel_ByEmail.js';
import { getDriverReports } from '../../controllers/manager/managerReportController.js';
import { exportDriverReportsToExcel } from '../../controllers/manager/excelExportController.js';
import { exportDriverReportsToPdf } from '../../controllers/manager/pdfExportController.js';
import { createSalaryAdvance, viewSalaryAdvance } from '../../controllers/salary/salaryAdvanceController.js';
import { setFixedSalaries } from '../../controllers/accounts/setFixedSalaries.js';
import { getFixedSalaries } from '../../controllers/accounts/getFixedSalaries.js';
import { getAllAssistants, getReportAssistants } from '../../controllers/manager/assistantController.js';
import { listBacklogRequests, grantBacklogRequest, rejectBacklogRequest } from '../../controllers/backlogController.js';
import { getBacklogRequestById, listBacklogAssignments } from '../../controllers/backlogController.js';
import { assignAssistantToReport } from '../../controllers/accounts/assignAssistantController.js';
import auditRoutes from './auditRoutes.js';
import { getOutstandingAdvances } from '../../controllers/manager/outstandingAdvancesController.js';

const router = express.Router();

// @desc    View Dashboard
// @route   GET /api/auth/manager/dashboard
// @access  Private. Only manager can view his/her dashboard
router.get('/dashboard', authenticate, viewDashboard )

// @desc    View all Employees
// @route   GET /api/auth/manager/employees
// @access  Private. Only manager/supervisor can view all employees
router.get('/employees', authenticate, restrictTo("MANAGER", "SUPERVISOR"), viewAllEmployees)

// @desc    View All Customers
// @route   GET /api/auth/manager/customers
// @access  Private. Only manager can view all Customers
router.get('/customers', authenticate, restrictTo("MANAGER"), viewAllCustomers)

// @desc    Delete Customer By ID
// @route   DELETE /api/auth/manager/customer/id/:id
// @access  Private. Only Manager can delete a particular customer.
router.delete('/customer/id/:id', authenticate,// First; is the User logged in?
    restrictTo("MANAGER"), // Second: Is the user the manager?
    validateModelName("CustomerProfile"),// Validates if the id belongs to the respective user (in this case the customer)
    deleteCustomerById, // Proceed to delete if all is good
)

//@desc    Delete Customer By email
// @route   DELETE /api/auth/manager/customer/email/:email
// @access  Protected. Manager can delete a particular customer.
router.delete('/customer/email/:email', authenticate, restrictTo("MANAGER"), validateModelName_Email("CustomerProfile"), deleteCustomerByEmail)

// @desc    Delete Employee By ID
// @route   DELETE /api/auth/manager/employee/id/:id
// @access  Private. Only Manager can delete a particular Employee
router.delete('/employee/id/:id', authenticate, restrictTo("MANAGER"), validateModelName("EmployeeProfile"), deleteEmployeeById)

//@desc    Delete Employee By email
// @route   DELETE /api/auth/manager/employee/email/:email
// @access  Private. Only Manager can delete a particular Employee.
router.delete('/employee/email/:email', authenticate, restrictTo("MANAGER"), validateModelName_Email("EmployeeProfile"), deleteEmployeeByEmail)


// ‼️===============================
// =====Main working of manager======
// ===============================

// @desc    Fetches Driver reports
// @route   GET /api/manager/driver-reports
// @access  Private. Only manager/supervisors can access
router.get('/driver-reports', authenticate, restrictTo("MANAGER", "SUPERVISOR"), getDriverReports)

// @desc    Exports Driver reports in Excel format
// @route   GET /api/manager/driver-reports/export/excel
// @access  Private. Only manager can access
router.get('/driver-reports/export/excel', authenticate, restrictTo('MANAGER'), exportDriverReportsToExcel)

// @desc    Exports Driver reports in PDF format
// @route   GET /api/manager/driver-reports/export/pdf
// @access  Private. Only manager can access
router.get('/driver-reports/export/pdf', authenticate, restrictTo('MANAGER'), exportDriverReportsToPdf)

// @desc    For salary advance of employees
// @route   POST /api/manager/salary-advances
// access   Private. Only Manager can access
router.post('/salary-advances', authenticate, restrictTo('MANAGER'), createSalaryAdvance)

// @desc    For salary advance of employees
// @route   POST /api/manager/salary-advances
// access   Private. Only Manager can access
router.get('/salary-advances', authenticate, restrictTo('MANAGER'), viewSalaryAdvance)

// @desc    For setting the fixed salaries of employees
// @route   POST /api/manager/fixed-salaries
// access   Private. Only Manager can access
router.post('/fixed-salaries', authenticate, restrictTo('MANAGER'),setFixedSalaries)

// @desc    Get outstanding advances per employee
// @route   GET /api/auth/manager/outstanding-advances
// @access  Manager only
router.get('/outstanding-advances', authenticate, restrictTo('MANAGER'), getOutstandingAdvances);

// @desc    Get fixed salary settings
// @route   GET /api/manager/fixed-salaries
// access   Private. Only Manager can access
router.get('/fixed-salaries', authenticate, restrictTo('MANAGER'), getFixedSalaries)

// @desc    Get all driver assistants
// @route   GET /api/manager/assistants
// @access  Private. Only managers can view all assistants
router.get('/assistants', authenticate, restrictTo('MANAGER', "SUPERVISOR"), getAllAssistants)

// @desc    Get assistants assigned to a specific report
// @route   GET /api/manager/reports/:reportId/assistants
// @access  Private. Only managers can view report assistants
router.get('/reports/:reportId/assistants', authenticate, restrictTo('MANAGER', "SUPERVISOR"), getReportAssistants)

// @desc    Assign assistant to a driver report
// @route   POST /api/manager/assign-assistant
// @access  Private. Only managers and supervisors can assign assistants
router.post('/assign-assistant', authenticate, restrictTo('MANAGER', 'SUPERVISOR'), assignAssistantToReport)

// @access  Backlog request management (manager)
// @route   GET /api/manager/backlog-requests
// @desc    To get the lists of the backlog requests from supervisors
router.get('/backlog-requests', authenticate, restrictTo('MANAGER'), listBacklogRequests)

// @desc    Manager accepting/granting permission to the supervisor to backlog 
// @route   POST /api/manager/backlog-requests/:id/grant
// @access  Manager only
router.post('/backlog-requests/:id/grant', authenticate, restrictTo('MANAGER'), grantBacklogRequest)

// @desc    Manager accepting/granting permission to the supervisor to backlog
// @route   POST /api/manager/backlog-requests/:id/reject
// @access  Manager only
router.post('/backlog-requests/:id/reject', authenticate, restrictTo('MANAGER'), rejectBacklogRequest)

// @desc    GET a single backlog request details
// @route   GET /api/manager/backlog-requests/:id
// @access  Manager only
router.get('/backlog-requests/:id', authenticate, restrictTo('MANAGER'), getBacklogRequestById)

// @desc    GET assignments for a backlog request
// @route   GET /api/manager/backlog-requests/:id/assignments
// @access  Manager only
router.get('/backlog-requests/:id/assignments', authenticate, restrictTo('MANAGER'), listBacklogAssignments)

// Mount audit routes (manager-only)
// That means that the route is going to be: /api/manager + Whatever the request is in the auditsRoutes.js
router.use('/', auditRoutes);


export default router;
