import express from 'express'
import authenticate from '../../middlewares/authentication/authenticate.js';
import restrictTo from '../../middlewares/authentication/restrictTo.js';
import { getAssistantSalaries, generateAssistantSalaries } from '../../controllers/salary/assistantSalaryController.js';
import { generateDriverSalary, getDriverSalaries } from '../../controllers/salary/driverSalaryController.js';
import { generateFixedDepartmentSalary, getFixedSalary, generateAllFixedSalaries } from '../../controllers/salary/fixedSalaryController.js';
import { getFixedSalarySetting } from '../../controllers/salary/getFixedSalarySetting.js';
import { generateBaggerSalary, getBaggerSalaries } from '../../controllers/salary/baggerSalaryController.js';
import { generateManagerSalary, getManagerSalary } from '../../controllers/salary/managerSalaryController.js';

const router = express.Router()

/**
 * @route   GET /api/salary/assistants
 * @desc    Get assistant salaries based on user role:
 *         - Managers: Can view all assistant salaries (date range optional)
 *         - Driver Assistants: Can only view their own salary (date range required)
 * @access  Only managers and driver assistants
 */
router.get('/assistants', authenticate, restrictTo("MANAGER", "EMPLOYEE"), getAssistantSalaries);

// Manager endpoint to persist assistant salary records for a date range
router.post('/assistants/generate', authenticate, restrictTo("MANAGER"), generateAssistantSalaries);

/**
 * @route   POST /api/salary/drivers/generate
 * @desc    Generate the salary of the driver (within a time period else the month)
 * @access  Manager only, in order to generate the salary of a driver within a time period
 */
router.post('/drivers/generate', authenticate, restrictTo("MANAGER"), generateDriverSalary)

/**
 * @desc    Get driver salaries:
 * @route   GET /api/salary/drivers
 *          - Manager: all driver salaries
 *          - Driver: own salary history
 * @access  Manager & Driver only
 */
router.get('/drivers', authenticate, restrictTo("MANAGER", "EMPLOYEE"), getDriverSalaries);

/**
 * @route   POST /api/salary/fixed/generate
 * @desc    Generate salary for departments like Palleter, Operator
 * @access  Manager only
 */
router.post('/fixed/generate', authenticate, restrictTo("MANAGER"), generateFixedDepartmentSalary)
// Manager endpoint to generate salaries for all fixed-department employees
router.post('/fixed/generate-all', authenticate, restrictTo("MANAGER"), generateAllFixedSalaries)

/**
 * @desc    Get fixed salary:
 * @route   GET /api/salary/fixed
 *          - Manager: all fixed salaries
 *          - Palleter/Operator: own fixed salaries
 * @access  Manager & Palleter/Operator only
 */
router.get('/fixed', authenticate, restrictTo("MANAGER", "EMPLOYEE", "SUPERVISOR"), getFixedSalary)

// Get the latest fixed salary setting for a department (employees can call this with ?department=...)
router.get('/fixed/setting', authenticate, restrictTo("MANAGER", "EMPLOYEE", "SUPERVISOR"), getFixedSalarySetting)

/**
 * @desc    Generate salary for a bagger
 * @route   POST /api/salary/bagger/generate
 * @access  Manager only
 */
router.post('/baggers/generate', generateBaggerSalary)

/**
 * @desc    Get Baggers salaries:
 * @route   GET /api/salary/baggers
 *          - Manager: all Baggers salaries
 *          - Bagger: own salary history
 * @access  Manager & Bagger only
 */
router.get('/baggers', authenticate, restrictTo("MANAGER", "EMPLOYEE"), getBaggerSalaries)

/**
 * @desc    Generate salary for a Manager
 * @route   POST /api/salary/manager/generate
 * @access  Manager only
 */
router.post('/manager/generate', authenticate, restrictTo("MANAGER"), generateManagerSalary)

/**
 * @desc    Get Manager salaries:
 * @route   GET /api/salary/manager
 *          - Manager: own salaries
 * @access  Manager only
 */
router.get('/manager', authenticate, restrictTo("MANAGER"), getManagerSalary)

export default router;