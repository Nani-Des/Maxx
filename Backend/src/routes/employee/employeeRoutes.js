// Employee Routes

import express from 'express';
import { registerEmployee } from '../../controllers/auth/employeeAuthController.js';
import { registerManager } from '../../controllers/auth/registerManagerAuthController.js';
import { validateEmployees } from '../../middlewares/authentication/validateEmployeeRegister.js';
import { checkPasswordNumber } from '../../middlewares/authentication/checkPassword&Number.js';
import authenticate from '../../middlewares/authentication/authenticate.js';
import { deleteOwnEmployeeAccount, updateEmployee } from '../../controllers/employee/employeeController.js';
import { passwordLength } from '../../middlewares/update/checkPassword_Update.js';
import validateUpdate from '../../middlewares/update/checkFields.js';
import { registerSupervisor } from '../../controllers/auth/supervisorAuthController.js';

const router = express.Router();

// @route   POST /api/auth/employees/register
// @desc    Register a new employee
// @access  Protected only employees can register using this link
router.post('/register', validateEmployees, checkPasswordNumber, registerEmployee);

// @route   POST /api/auth/employees/register-manager
// @desc    Register a new manager
// @access  Private. Only employee who is a manager can register
router.post('/register-manager', validateEmployees, checkPasswordNumber,  registerManager )

// @route   POST /api/auth/employees/register-manager
// @desc    Register a new manager
// @access  Private. Only employee who is a manager can register
router.post('/register-supervisor', validateEmployees, checkPasswordNumber, registerSupervisor)

// @desc    Update Employee Profile
// @route   PUT /api/auth/employee/update
// @access  Protected. Only logged-in employees can update their profile
router.put('/update', authenticate, passwordLength, validateUpdate , updateEmployee)

// @desc    Delete Employee's Account
// @route   DELETE /api/auth/employee/delete
// @access  Private (Only the logged-in employees can delete their own profile)
router.delete('/delete', authenticate, deleteOwnEmployeeAccount)


export default router
