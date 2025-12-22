import express from "express";
import { createExpense, getExpenses, deleteExpense, updateExpense } from "../../controllers/manager/expenseController.js";
import authenticate from "../../middlewares/authentication/authenticate.js";
import restrictTo from "../../middlewares/authentication/restrictTo.js";

const router = express.Router();

/**
 * @desc    To add/create an expense
 * @route   POST /api/manager/expense
 * @access  Private (Only managers)
 */
router.post("/expense", authenticate, restrictTo("MANAGER"), createExpense);

/**
 * @desc    To view/get all expenses
 * @route   GET /api/manager/expense
 * @access  Private (Only managers)
 */
router.get("/expenses", authenticate, restrictTo("MANAGER"), getExpenses);

/**
 * @desc    To update an expense record
 * @route   DELETE /api/manager/expense/:id
 * @access  Private (Only managers)
 */
router.put("/expenses/:id", authenticate, restrictTo("MANAGER"), updateExpense)

/**
 * @desc    To delete/remove an expense
 * @route   DELETE /api/manager/expense
 * @access  Private (Only managers)
 */
router.delete("/expense/:id", authenticate, restrictTo("MANAGER"), deleteExpense)

export default router;