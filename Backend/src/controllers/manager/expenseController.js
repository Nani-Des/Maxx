import prisma from "../../../config/prisma.js";
import { checkManager } from "../../utils/bags_helpers/managerHelper.js";
import { errorChecking } from "../../utils/errorConsole.js";
import { ExpenseCategory } from "../../types/prismaTypes.js";

// Valid expense categories
const VALID_CATEGORIES = Object.values(ExpenseCategory);

/**
 * This file is for new expense (Manager Only access)
 */

export const createExpense = async (req, res) => {
    try {
        const { category, description, amount, expenseDate } = req.body;

        // Validation for the required fields
        if (!category || !amount || !expenseDate || isNaN(amount)) {
            return res.status(400).json({
                status: "Failed",
                message: "Category, amount (which is a number), and expenseDate are required",
            });
        }

        // Validate expense category
        if (!VALID_CATEGORIES.includes(category)) {
            return res.status(400).json({
                status: "Failed",
                message: `Invalid category. Must be one of: ${VALID_CATEGORIES.join(', ')}`,
            });
        }

        // Create an expense record in the database
        const expense = await prisma.expense.create({
            data: {
                category,
                description,
                amount: parseFloat(amount),
                expenseDate: new Date(expenseDate),
                managerId: req.user.userId, // Logged-manager ID
            }
        })

        res.status(201).json({
            status: "success",
            data: expense,
        });
    } catch (err) {
        errorChecking(res, err, "Failed to create expense")
    }
};

export const getExpenses = async (req, res) => {
    try {
        let { startDate, endDate, category } = req.query;
        const filters = {};

        // Date range filter
        if (startDate && endDate) {
            filters.expenseDate = { // Filtering by expenseDate (which is in the database)
                gte: new Date(startDate),
                lte: new Date(endDate),
            };
        }
        // Category Filter
        if (category) {
            if (!VALID_CATEGORIES.includes(category)) {
                return res.status(400).json({
                    status: "Failed",
                    message: `Invalid category filter. Must be one of: ${VALID_CATEGORIES.join(', ')}`,
                });
            }
            filters.category = category;
        }

        // Get it from the database
        const expenses = await prisma.expense.findMany({
            where: filters,
            orderBy: { expenseDate: "desc" }, // Order from the latest first
            include: {
                manager: {
                    select: {
                        name: true,
                        id: true,
                        email: true,
                    }
                }
            }
        });

        // Calculate total spent
        const totalSpent = expenses.reduce((sum, a) => sum + a.amount, 0);

        res.status(200).json({
            status: "success",
            totalSpent,
            count: expenses.length,
            data: expenses,
        });
    } catch (err) {
        errorChecking(res, err, "Failed to fetch expenses");
    }
}

/**
 * Deletion of an expense by ID of the expense(Manager only)
 */
export const deleteExpense = async (req, res) => {
    try {
        const { id } = req.params;

        // check if the expense exists
        const expense = await prisma.expense.findUnique({
            where: { id: Number(id) },
        })
        if (!expense) {
            return res.status(404).json({
                status: "Failed",
                message: "Expense not found",
            })
        }

        // Now deleting that expense
        await prisma.expense.delete({
            where: { id: Number(id) },
        });
        
        res.status(200).json({
            status: "success",
            message: "Expense deleted successfully",
        });
    } catch (err) {
        errorChecking(res, err, "Failed to delete expense")
    }
}

/**
 * Updating of an expense by ID of the expense(Manager only)
 */
export const updateExpense = async (req, res) => {
    try {
        const { id } = req.params;
        const { category, expenseDate, amount, description } = req.body;

        checkManager(req.user.id);

        // Finding that expense
        const expense = await prisma.expense.findUnique({
            where: { id: Number(id) }
        })
        if(!expense) {
            return res.status(404).json({
                status: "Failed",
                message: "Expense not Found"
            })
        }

        // Validate category if provided
        if (category && !VALID_CATEGORIES.includes(category)) {
            return res.status(400).json({
                status: "Failed",
                message: `Invalid category. Must be one of: ${VALID_CATEGORIES.join(', ')}`,
            });
        }

        // Now updating the expense
        const updatedExpense = await prisma.expense.update({
            where: { id: Number(id) },
            data: {
                category: category || expense.category,
                amount: amount != undefined ? Number(amount) : expense.amount,
                expenseDate: expenseDate || expense.expenseDate,
                description: description || expense.description,
            },
        });

        res.status(200).json({
            status: "Success",
            message: "Expense updated Successfully",
            expense: updatedExpense
        })
    } catch (err) {
        errorChecking(res, err, "Failed to update Expense Record")
    }
}
