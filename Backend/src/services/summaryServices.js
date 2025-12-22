// This file help to get the summary for the manager. The main idea is to display this on the dashboard
// It sums the quantity sold, gifted quantity, returned quantity, waste quantity, debt amount, old debt paid

// So this file just helps to sum the totals of everything

import prisma from "../../config/prisma.js";

/**
 * Get Summary of driver reports within a date rang
 * @param {Date} startDate - Start of the range (default: today)
 * @param {Date} endDate - end of the range (default: today)
 */

export const getManagerSummary = async (startDate, endDate) => {
    const totals = await prisma.driverReport.aggregate({
        // Getting totals for the driver's report
        _sum: {
            quantitySold: true,
            giftQty: true,
            returnedQty: true,
            wasteQty: true,
            debtAmount: true,
            oldDebtPaid: true,
        },
        where: {
            reportDate: {
                gte: startDate,
                lte: endDate,
            },
            // Exclude explicitly rejected reports (approved === false)
            approved: { not: false },
        }
    })
    // Exclude reports that were explicitly rejected by drivers (approved === false)
    // so managers see only pending or approved reports in summaries.

    // Getting Latest price setting (for revenue calculation)
    const latestPriceSetting = await prisma.priceSetting.findFirst({
        orderBy: {createdAt: 'desc'},
    })

    // Computing revenue (sold * price)
    const bagsSold = totals._sum.quantitySold || 0;
    const revenue = bagsSold * (latestPriceSetting?.pricePerBag || 0);

    // Getting Expenses in the same range
    const expenses = await prisma.expense.aggregate({
        _sum: { amount: true },
        where: {
            expenseDate: {
                gte: startDate,
                lte: endDate,
            },
        },
    });

    const totalExpenses = expenses._sum.amount || 0;

    // (Basic net profit calculation)
    // netProfit = revenue - debtAmount - expenses + oldDebtPaid
    const netProfit = revenue - (totals._sum.debtAmount || 0) - totalExpenses + (totals._sum.oldDebtPaid || 0);

    return {
        bagsSold,
        giftQty: totals._sum.giftQty || 0,
        returns: totals._sum.returnedQty || 0,
        waste: totals._sum.wasteQty || 0,
        debt: totals._sum.debtAmount || 0,
        oldDebtPaid: totals._sum.oldDebtPaid || 0,
        revenue,
        expenses: totalExpenses,
        netProfit,
    }

}
