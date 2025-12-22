/**
 * This file allows the manager to
 * a. View all submitted driver activity reports
 * b. Filter by time periods: daily, weekly, monthly or yearly
 * c. View total bags sold, total gifts, returns, waste etc
 */

import prisma from '../../../config/prisma.js'

// Controller to get driver reports with optional filters
export const getDriverReports = async (req, res) => {
    try{
        // Get query parameters from the request
        const { filter, startDate, endDate, driverName } = req.query;

        const requestedTake = parseInt(req.query.take) || 100 // Number of records to return (default to 100).
        const MAX_TAKE = 100 // Maximum number of takes
        // Get page by page (pagination) values from query (default would be from page 0 to page 100 so skip=0, take=100, this means show the first 100 records, such that 100 records are shown at a time). 
        const skip = parseInt(req.query.skip) || 0; // number of records to skip
        const take = Math.min(requestedTake, MAX_TAKE) || MAX_TAKE // Math.min is just signifying never to take more than 100 at a time. So that it doesn't slow down the database

        let where = {}; // This object is passed to Prisma to filter data

        // If a filter i.e daily, weekly etc is provided
        if (filter){
            const now = new Date(); // To get the current date and time
            let start, end; // The date range for filtering

            //Choosing start and end dates based on the filter type
            switch (filter) {
                case 'daily':
                    // Filter for today's reports only
                    start = new Date(now.setHours(0,0,0,0)); //Today at 00:00:00:00. Hour, minute, second, millisecond
                    end = new Date(now.setHours(23,59,59,999)); // Today at 23:59
                    break;
                case 'weekly':
                    // Filter reports from the start of this week (Sunday) to end (Saturday)
                    const day = now.getDay(); // 0 = Sunday, 6 = Saturday
                    start = new Date(now);
                    start.setDate(now.getDate() - day);
                    start.setHours(0,0,0,0);
                    end = new Date(start);
                    end.setDate(start.getDate() + 6);
                    end.setHours(23,59,59,999);
                    break;
                case 'monthly':
                    // Filter all reports in the current month
                    start = new Date(now.getFullYear(), now.getMonth(), 1); // 1st of the month
                    end = new Date(now.getFullYear(), now.getMonth() + 1, 0); // Last day of month
                    end.setHours(23, 59, 59, 999);
                    break;
                case 'yearly':
                    // Filter all reports in the current year
                    start = new Date(now.getFullYear(), 0, 1);
                    end = new Date(now.getFullYear(), 11, 31, 23, 59,59, 999); // Dec 31
                    break;
            }
            // Apply the date range filter to the query
            where.reportDate = { gte: start, lte: end};
        }

        // If custom date range is provided
        if(startDate && endDate) {
            where.reportDate = {
                gte: new Date(startDate),
                lte: new Date(endDate)
            }
        }

        // Search by Driver Name
        if (driverName) {
            where.driver = {
                name: {
                    contains: driverName,
                    mode: 'insensitive',
                },
            }
        }

        
        
        // Always exclude reports explicitly rejected by drivers (approved === false)
        // Managers should not see rejected items in their dashboard or exports.
        where.approved = { not: false };

        // Fetch reports with filters
        const reports = await prisma.driverReport.findMany({
            where,
            include: {
                driver: {
                    select: {
                        id: true,
                        name: true,
                        email: true,
                        role: true,
                        createdAt: true,
                        employeeProfile: {
                            select:{
                                department: true,
                                phone: true,
                            }
                        }
                    }
                },
                loads: true,
                // Include assistants: join through DriverReportAssistant to fetch assistant details
                assistants: {
                    select: {
                        assistant: {
                            select: {
                                id: true,
                                user: {
                                    select: {
                                        id: true,
                                        name: true,
                                        email: true,
                                    }
                                },
                                // assistant is an EmployeeProfile; include department and phone
                                department: true,
                                phone: true,
                            }
                        }
                    }
                },
            },
            orderBy: {reportDate: 'desc' },
            skip,
            take,
        });

        // Get the latest price setting for commission calculations
        const latestPriceSetting = await prisma.priceSetting.findFirst({
            orderBy: { effectiveDate: 'desc' }
        });

        // ‼️============================
        // Calculate summary and other totals here
        // ===============================
        const summary = {
            totalSold: 0,
            totalGifted: 0,
            totalReturned: 0,
            totalWaste: 0,
            totalDebt: 0,
            totalOldDebt: 0,
            totalRevenue: 0,
            netProfit: 0,
            oldDebtPaid: 0,
        };
        const other = {
            totalCommission: 0,
            driverCommission: 0,
            assistantCommission: 0,
            baggerCommission: 0
        };
        
        // Iteratively summing the totals
        for (const report of reports) {
            summary.totalSold += report.quantitySold || 0;
            summary.totalGifted += report.giftQty || 0;
            summary.totalReturned += report.returnedQty || 0;
            summary.totalWaste += report.wasteQty || 0;
            summary.totalDebt += report.debtAmount || 0;
            summary.totalOldDebt += report.oldDebtPaid || 0;
        }
        
        // Count total matching reports
        const totalCount = await prisma.driverReport.count({where})

        // Calculate commissions and revenue
        if (latestPriceSetting) {
            summary.totalRevenue = summary.totalSold * latestPriceSetting.pricePerBag;
            
            // Calculate different commission types 
            other.driverCommission = summary.totalSold * latestPriceSetting.commissionPerBag * latestPriceSetting.driverShare; // Driver Commission
            other.assistantCommission = summary.totalSold * latestPriceSetting.commissionPerBag * latestPriceSetting.assistantShare; // The Driver Assistant 
            other.baggerCommission = summary.totalSold * latestPriceSetting.commissionBagger; // The baggers commission
            
            // Total commission (sum of all commission types)
            other.totalCommission = other.driverCommission + other.assistantCommission + other.baggerCommission;
            
            // Calculate net profit (Revenue - Total Commission)
            summary.netProfit = summary.totalRevenue - other.totalCommission;
        }

        // Warning the user (manager) in case the user wants to access more than 100 records at a time and return only a 100 records
        if (requestedTake> MAX_TAKE) {
            console.warn(`User tried to take ${requestedTake} records. Only ${MAX_TAKE} is allowed. Only ${MAX_TAKE} would be returned.`)
        }

        res.json({
            success: true, 
            totalCount, // total number of matching reports
            count: reports.length, // how many are returned in this page
            summary, // total values for the page
            other, // total others (commission and revenue)
            reports, // the actual data
            warning: requestedTake > MAX_TAKE ? `Requested ${requestedTake} records, but max is ${MAX_TAKE}. Returning only ${MAX_TAKE}.` : undefined
        });

    } catch (err) {
        console.error(err); // Print error to server logs
        res.status(500).json({
            success: false,
            message: 'Failed to fetch reports',
            error: err.message
        })
    }
}
