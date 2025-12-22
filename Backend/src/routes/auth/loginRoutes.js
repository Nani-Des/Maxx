// Login Routes.

import express from 'express';
import { login } from '../../controllers/auth/loginController.js';
import { checkLogin } from '../../middlewares/authentication/checkLoginCredentials.js';

const router = new express.Router();

// @route   POST /api/auth/login
// @desc    Login for all users (employees, customer, managers)
// @access  Public
router.post('/', checkLogin, login)

export default router
