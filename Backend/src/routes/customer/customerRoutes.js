import express from 'express';
import { registerCustomer } from '../../controllers/auth/customerAuthController.js';
import { validateCustomerRegister } from '../../middlewares/authentication/validateCustomerRegister.js';
import { checkPasswordNumber } from '../../middlewares/authentication/checkPassword&Number.js';
import { deleteOwnCustomerAccount, updateCustomerProfile } from '../../controllers/customer/customerController.js';
import authenticate from '../../middlewares/authentication/authenticate.js';
import { passwordLength } from '../../middlewares/update/checkPassword_Update.js';
import validateUpdate from '../../middlewares/update/checkFields.js';

const router = express.Router();

// @route   POST /api/auth/customers/register
// @desc    Register a new customer
// @access  Public
router.post('/register', validateCustomerRegister, checkPasswordNumber, registerCustomer)

// @desc    Update Customer Profile
// @route   PUT /api/customer/update
// @access  Private (Only the logged-in customer can update their own profile)
router.put('/update', authenticate, passwordLength, validateUpdate, updateCustomerProfile);

// @desc    Delete Customer's Account
// @route   DELETE /api/auth/customer/delete
// @access  Private (Only the logged-in customer can delete their own profile)
router.delete('/delete', authenticate, deleteOwnCustomerAccount)

export default router;
