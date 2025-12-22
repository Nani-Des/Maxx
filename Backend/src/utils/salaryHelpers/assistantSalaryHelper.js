// This file fetches DriverReportAssistant records (which is joined with DriverReport model and EmployeeProfile model) and calculates each assistant's total salary from reports within a date range

import prisma from '../../../config/prisma.js'

export const calculateAssistantSalaries = async (startDate = null, endDate = null, assistantId = null) => {
    // Building date filter - optional for managers, required for assistants
    const dateFilter = startDate && endDate ? {
        driverReport: {
            reportDate: {
                gte: new Date(startDate),
                lte: new Date(endDate)
            },
            approved: true,
        },
    } : { driverReport: { approved: true } };

    // Build assistant filter - if assistantId is provided, only show that assistant's data
    const assistantFilter = assistantId ? { assistantId } : {};

    // Combine filters
    const whereClause = {
        ...dateFilter,
        ...assistantFilter
    };

    // Get the most recent pricing and commission settings from the database
    const priceSetting = await prisma.priceSetting.findFirst({
        orderBy: { createdAt: 'desc' }
    });

    if (!priceSetting) {
        throw new Error("No Price Setting found");
    }

    const { commissionPerBag, assistantShare } = priceSetting;

    // Fetch all assistant assignments with filters
    const assignments = await prisma.driverReportAssistant.findMany({
        where: whereClause,
        include: {
            assistant: {
                include: {
                    user: {
                        select: {
                            name: true
                        }
                    }
                }
            },
            driverReport: {
                select: {
                    id: true,
                    reportDate: true,
                    quantitySold: true,
                    driver: {
                        select: {
                            name: true
                        }
                    }
                }
            },
        },
    });

    // Aggregate total debts and old debts paid in the fetched assignments (from driverReport)
    const totalDebtAmount = assignments.reduce((sum, a) => sum + (a.driverReport?.debtAmount || 0), 0);
    const totalOldDebtPaid = assignments.reduce((sum, a) => sum + (a.driverReport?.oldDebtPaid || 0), 0);

    // Build report-level helper maps: count of assistants per report and per-report net debt
    const reportCounts = {}; // reportId -> number of assistant assignments
    const reportNetDebtMap = {}; // reportId -> max(0, debt - oldDebtPaid) for that report
    for (const a of assignments) {
        const rid = a.driverReport.id;
        reportCounts[rid] = (reportCounts[rid] || 0) + 1;
    }
    for (const a of assignments) {
        const rid = a.driverReport.id;
        if (reportNetDebtMap[rid] === undefined) {
            const debt = a.driverReport?.debtAmount || 0;
            const oldPaid = a.driverReport?.oldDebtPaid || 0;
            reportNetDebtMap[rid] = Math.max(0, debt - oldPaid);
        }
    }
    const totalPerReportNetDebt = Object.values(reportNetDebtMap).reduce((s, v) => s + v, 0);

    // Check if no data found
    if (assignments.length === 0) {
        const errorMessage = assistantId 
            ? "No salary data found for this assistant in the specified period"
            : startDate && endDate 
                ? "No assistant salary data found for the specified date range"
                : "No assistant salary data found";
        
        throw new Error(errorMessage);
    }

    // Results grouped by assistant
    const assistantSalaries = {};

    for (const assignment of assignments) {
        const assistantId = assignment.assistantId;
        const assistantName = assignment.assistant.user.name;
        const bagsSold = assignment.driverReport.quantitySold;
        const reportDate = assignment.driverReport.reportDate;
        const driverName = assignment.driverReport.driver.name;

        // How much this assistant earns from this single report
        const assistantEarning = bagsSold * commissionPerBag * assistantShare;

        // If this assistant hasn't been set yet, create their record
        if (!assistantSalaries[assistantId]) {
            assistantSalaries[assistantId] = {
                assistantId,
                assistantName,
                totalEarned: 0,
                totalBags: 0,
                reportCount: 0,
                assignments: [], // Array to store individual assignment details
                employeeDetails: {
                    department: assignment.assistant.department,
                    phone: assignment.assistant.phone,
                    salary: assignment.assistant.salary
                }
            };
        }

        // Add to their total salary and stats
        assistantSalaries[assistantId].totalEarned += assistantEarning;
        assistantSalaries[assistantId].totalBags += bagsSold;
        assistantSalaries[assistantId].reportCount += 1;

        // Compute this assignment's raw debt deduction (per-report assistant portion split equally)
        const rid = assignment.driverReport.id;
        const numAssistantsOnReport = reportCounts[rid] || 1;
        const reportNetDebt = reportNetDebtMap[rid] || 0;
        const rawDebtDeduction = (reportNetDebt * 0.5) / numAssistantsOnReport; // assistant portion split equally per report

        // Add assignment details (including raw debt deduction for later proportional scaling)
        assistantSalaries[assistantId].assignments.push({
            reportId: rid,
            reportDate: reportDate,
            bagsSold: bagsSold,
            earning: assistantEarning,
            driverName: driverName,
            assignmentId: assignment.id,
            rawDebtDeduction
        });

        // Accumulate raw debt deduction per assistant for later capping/scaling
        assistantSalaries[assistantId].rawDebtDeduction = (assistantSalaries[assistantId].rawDebtDeduction || 0) + rawDebtDeduction;
    }
    // Now cap per-assistant total debt deduction to their totalEarned and scale assignment-level deductions proportionally
    const assistantsList = Object.values(assistantSalaries);
    for (const asst of assistantsList) {
        const totalRaw = asst.rawDebtDeduction || 0;
        if (totalRaw <= 0) {
            asst.debtDeduction = 0;
            continue;
        }
        const cap = Math.min(totalRaw, asst.totalEarned || 0);
        asst.debtDeduction = cap;
        // Reduce assistant totalEarned by the capped amount
        asst.totalEarned = (asst.totalEarned || 0) - cap;

        // Scale assignment-level deductions proportionally so they sum to the capped amount
        const scale = cap / totalRaw;
        for (const a of asst.assignments) {
            if (a.rawDebtDeduction) {
                a.debtDeduction = (a.rawDebtDeduction || 0) * scale;
            } else {
                a.debtDeduction = 0;
            }
        }
        // Remove rawDebtDeduction helper
        delete asst.rawDebtDeduction;
    }

    // Add pricing information to the response
    const result = {
        pricing: {
            commissionPerBag,
            assistantShare,
            effectiveDate: priceSetting.effectiveDate,
            createdAt: priceSetting.createdAt
        },
        assistants: assistantsList,
        summary: {
            totalAssistants: assistantsList.length,
            totalBagsSold: assistantsList.reduce((sum, assistant) => sum + assistant.totalBags, 0),
            totalEarnings: assistantsList.reduce((sum, assistant) => sum + assistant.totalEarned, 0),
            totalDebt: totalDebtAmount,
            totalOldDebtPaid: totalOldDebtPaid,
            totalPerReportNetDebt: totalPerReportNetDebt,
            assistantCombinedDebtShare: totalPerReportNetDebt * 0.5,
        },
        dateRange: startDate && endDate ? {
            startDate,
            endDate
        } : null
    };

    return result;
}


