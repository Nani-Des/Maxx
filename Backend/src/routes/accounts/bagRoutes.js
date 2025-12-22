import express from 'express'
import authenticate from '../../middlewares/authentication/authenticate.js'
import { approveBaggingRecord, createBaggingRecord, getAllBaggingRecords, getIndividualBaggingRecord, getSupervisorBaggingRecords, supervisorUpdateBaggingRecord } from '../../controllers/accounts/baggingRecordController.js'
import { createBacklogRequest, checkBacklogPermission } from '../../controllers/backlogController.js';
import { createBagDelivery, getAllBagDeliveries } from '../../controllers/accounts/bagDeliveryController.js'
import { getBagInventorySummary } from '../../controllers/accounts/bagInventoryController.js'
import restrictTo from '../../middlewares/authentication/restrictTo.js'

const router = express.Router()

// @desc    In order to create a new bag delivery
// @route   POST /api/bag/deliveries
// @access  Private. Only Manager/ Supervisor can create a bag delivery (i.e from the supplier)
router.post('/deliveries', authenticate, restrictTo("MANAGER", "SUPERVISOR"), createBagDelivery)

// @desc    In order to view all bag Deliveries
// @route   GET /api/bag/deliveries
// @access  Private. Only Manager can view bag delivery (i.e from the supplier)
router.get('/deliveries', authenticate, restrictTo("MANAGER", "SUPERVISOR"), getAllBagDeliveries)

// @desc    In order to create a new bag record
// @route   POST /api/bag/records
// @access  Private. Only Supervisors/manager can create a bag record
router.post('/records', authenticate, restrictTo("MANAGER", "SUPERVISOR"), createBaggingRecord)

// Supervisor can request backlog permission for bagging records
router.post('/backlog-requests', authenticate, restrictTo('SUPERVISOR'), createBacklogRequest)

// Check whether supervisor has an active granted backlog for a date/reportType
router.get('/backlog-requests/check', authenticate, restrictTo('SUPERVISOR'), checkBacklogPermission)

// @route   PATCH /api/bag/records/:id
// @desc    Approve/disapprove of bagging report
// @access  Private  Authenticated Bagger only
router.patch('/records/:id', authenticate, restrictTo("EMPLOYEE"), approveBaggingRecord)

// @route   PATCH /api/bag/records/:id/update
// @desc    Updating of bagging report
// @access  Private. Only Supervisors/manager can update an already created bag record
router.patch('/records/:id/update', authenticate, restrictTo("SUPERVISOR","MANAGER"), supervisorUpdateBaggingRecord)

// @route GET /api/bag/records/submitted 
// @desc reports created by the authenticated supervisor/Only ones created by that supervisor
// Private  Authenticated supervisor only
router.get('/records/submitted', authenticate, restrictTo('SUPERVISOR'), getSupervisorBaggingRecords);

// @desc    In order to view all bag records
// @route   GET /api/bag/records
// @access  Private. Only Manager and Supervisors can view bag records
router.get('/records', authenticate, restrictTo("MANAGER", "SUPERVISOR"), getAllBaggingRecords)

// @desc    In order to view individual bag records
// @route   GET /api/bag/records
// @access  Private. Only Manager and Bagger can view bag records
router.get('/records/individual', authenticate, getIndividualBaggingRecord)

// @desc    In order to view inventory of the bags (i.e remaining bags)
// @route   GET /api/bag/inventory
// @access  Private. Only Manager can view bag inventory
router.get('/inventory', authenticate, getBagInventorySummary)


export default router;
