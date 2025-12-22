import express from 'express';

import { setPriceSetting, getLatestPriceSetting } from '../../controllers/pricing/priceSettingController.js';
import authenticate from '../../middlewares/authentication/authenticate.js'
import restrictTo from '../../middlewares/authentication/restrictTo.js';


const router = express.Router();

/**
 * @route   POST /api/price-setting
 * @desc    Manager sets price per bag + commissions
 * @access  Private (Manager only)
 */
router.post('/', authenticate, restrictTo('MANAGER'), setPriceSetting);

/**
 * @route   GET /api/price-setting/latest
 * @desc    Get latest price and commission setting
 * @access  Private (Any authenticated user)  
 */
router.get('/latest', authenticate, getLatestPriceSetting)


export default router;
