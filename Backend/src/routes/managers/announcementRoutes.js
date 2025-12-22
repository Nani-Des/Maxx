import express from 'express'
import { createAnnouncement, getAnnouncements, updateAnnouncement, deleteAnnouncement } from '../../controllers/manager/announcementController.js'
import authenticate from '../../middlewares/authentication/authenticate.js';
import restrictTo from '../../middlewares/authentication/restrictTo.js';

const router = express.Router();

/**
 * @desc    Customer & employee can view announcements
 * @route   GET api/announcement
 * @access  All logged in Users (Customers and Employees)
 */
router.get("/", authenticate, getAnnouncements)

/**
 * @desc    Managers can create/post/make announcements
 * @route   POST api/announcement
 * @access  Manager Only access
 */
router.post('/', authenticate, restrictTo("MANAGER"), createAnnouncement);

/**
 * @desc    Managers update announcements
 * @route   PUT api/announcement/:id
 * @access  Manager Only access
 */
router.put('/:id', authenticate, restrictTo("MANAGER"), updateAnnouncement);

/**
 * @desc    Managers can delete announcements
 * @route   DELETE api/announcement/:id
 * @access  Manager Only access
 */
router.delete('/:id', authenticate, restrictTo("MANAGER"), deleteAnnouncement);

export default router;