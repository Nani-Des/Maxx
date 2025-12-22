// A helper file to help me calculate the Driver Salary

/**
 * Calculate salary for a single driver between startDate and endDate
 * Includes commission share, fixed salary, and deducts advances and debt
 */

import prisma from '../../../config/prisma.js'

export const calculateDriverSalary = async (driverId, startDate, endDate) => {
    try {
        // Ensure driverId is an integer (Prisma expects Int for driverId/userId fields)
        const driverIdInt = Number(driverId);
        if (!Number.isInteger(driverIdInt)) {
            throw new Error('Invalid driverId. Expected an integer value.');
        }
        // Get all the driver reports within the date range that have been approved
        const reports = await prisma.driverReport.findMany({
            where: {
                driverId: driverIdInt,
                approved: true,
                reportDate: {
                    gte: new Date(startDate),
                    lte: new Date(endDate)
                }
            }
        })
        // Return null if no approved reports exist for that driver in the time frame 
        if (reports.length === 0) {
            return {
                success: true,
                message: "No approved reports found for this driver in the selected period.",
                salaryData: null,
            };
        }

        /// Getting the latest price setting
        const priceSetting = await prisma.priceSetting.findFirst({
            orderBy: {
                createdAt: 'desc',
            }
        })
        // Throw an Error if Price setting is not found
        if (!priceSetting) {
            throw new Error("No price settings found");
        }

    // Sum total quantity sold and total debt / old debt paid amounts for the period
    const totalQuantitySold = reports.reduce((acc, report) => acc + report.quantitySold, 0)
    const totalDebtAmount = reports.reduce((acc, report) => acc + (report.debtAmount || 0), 0)
    const totalOldDebtPaid = reports.reduce((acc, report) => acc + (report.oldDebtPaid || 0), 0)

    // Per-report net debt (report-level debt after subtracting oldDebtPaid for that report)
    // and per-report split: driver pays 50%, assistants pay the other 50% (split among assistants on that report).
    const perReportNetDebt = reports.map(r => Math.max(0, (r.debtAmount || 0) - (r.oldDebtPaid || 0)));
    const totalPerReportNetDebt = perReportNetDebt.reduce((s, v) => s + v, 0);
    const driverDebtShare = totalPerReportNetDebt * 0.5; // sum of 50% per report
    const assistantCombinedDebtShare = totalPerReportNetDebt * 0.5; // sum of assistant shares per report

    // Build a per-report breakdown and per-assistant provisional deductions (before capping to earnings)
    const perReportBreakdown = [];
    const perAssistantRaw = {}; // assistantEmployeeId -> amount
    for (let i = 0; i < reports.length; i++) {
        const r = reports[i];
        const reportNet = perReportNetDebt[i] || 0;
        const assistantPortion = reportNet * 0.5; // 50% split to assistants for this report
        const assistants = Array.isArray(r.assistants) ? r.assistants : [];
        const nAssistants = assistants.length;
        const perAssistant = nAssistants > 0 ? assistantPortion / nAssistants : 0;

        // collect assistant ids (may be nested wrapper with assistant property)
        const assistantIds = assistants.map(a => {
            if (a && a.assistant) return a.assistant.id || a.assistantId || null;
            if (a && a.id) return a.id;
            return null;
        }).filter(Boolean);

        // accumulate provisional deduction per assistant
        for (const aid of assistantIds) {
            perAssistantRaw[aid] = (perAssistantRaw[aid] || 0) + perAssistant;
        }

        perReportBreakdown.push({
            reportId: r.id,
            reportDate: r.reportDate,
            amountSold: r.amountSold || 0,
            debtAmount: r.debtAmount || 0,
            oldDebtPaid: r.oldDebtPaid || 0,
            reportNetDebt: reportNet,
            driverShare: reportNet * 0.5,
            assistantShareTotal: assistantPortion,
            assistantSharePerAssistant: nAssistants > 0 ? perAssistant : 0,
            assistantCount: nAssistants,
            assistantIds
        });
    }

        // Calculate commission for the driver
        const commissionPerBag = priceSetting.commissionPerBag // Currently 3 cedis
        const driverShare = priceSetting.driverShare // e.g. 50 for 50%
        const driverCommissionAmount = commissionPerBag * totalQuantitySold * driverShare

        // Get any fixed salary for this driver
        const employee = await prisma.employeeProfile.findUnique({
            where: {
                userId: driverIdInt,
            }
        })
        
        // Fetch fixed salary for driver role (from FixedSalary Settings) In case the a drivers receive a fixed salary regardless of sales
        let fixedSalary = 0;
        if (employee?.department === 'Driver') {
            const fixedSalarySetting = await prisma.fixedSalarySetting.findFirst({
                where: {
                    department: "Driver",
                },
                orderBy: { createdAt: 'desc' }
            })
            fixedSalary = fixedSalarySetting?.amount || 0;
        }

        // Get total salary advances up to the end of the period
        const salaryAdvances = await prisma.salaryAdvance.findMany({
            where: {
                employeeId: employee?.id, // Using employeeProfile id
                dateIssued: {
                    lte: new Date(endDate), // All advances up to the end of this period
                },
            },
        });
        // Calculating all the advances ever taken
        const totalAdvancesTaken = salaryAdvances.reduce((sum, adv) => sum + adv.amount, 0);

        // Get advances already deducted in previous salary records
        const previousSalaryRecords = await prisma.salaryRecord.findMany({
            where: {
                employeeId: employee?.id,
                endDate: {
                    lt: new Date(startDate) // Only records before current period
                }
            },
            select: {
                advances: true
            }
        });
        const totalAdvancesAlreadyDeducted = previousSalaryRecords.reduce((sum, record) => sum + record.advances, 0);

        // Calculate outstanding advances (advances taken minus advances already deducted from previous salaries)
        const outstandingAdvances = totalAdvancesTaken - totalAdvancesAlreadyDeducted;

    // Calculating final gross and net Salary
    // Use the per-report driverDebtShare computed above (50% of each report's net debt)
    const baseGross = driverCommissionAmount + fixedSalary;
    const netDebt = totalPerReportNetDebt; // sum of per-report net debts

    // Cap advance deduction to prevent negative salary after driver debt share is removed
    const availableAfterDriverDebt = baseGross - driverDebtShare;
    const actualAdvanceDeduction = Math.min(outstandingAdvances, Math.max(0, availableAfterDriverDebt));
    const netAmount = baseGross - driverDebtShare - actualAdvanceDeduction;

    // Calculate remaining outstanding advances after this deduction
    const remainingOutstandingAdvances = outstandingAdvances - actualAdvanceDeduction;

        return {
            grossAmount: baseGross,
            netAmount,
            advances: actualAdvanceDeduction, // Return actual amount deducted
            outstandingAdvances: remainingOutstandingAdvances, // Return remaining balance
            totalDebt: totalDebtAmount,
            totalOldDebtPaid: totalOldDebtPaid,
            netDebt: netDebt,
            driverDebtShare: driverDebtShare,
            assistantCombinedDebtShare: assistantCombinedDebtShare,
            quantitySold: totalQuantitySold,
            commissionEarned: driverCommissionAmount,
            fixedSalary,
            // Details for audit and breakdown (stored in SalaryRecord.details)
            details: {
                perReportBreakdown,
                perAssistantRaw: perAssistantRaw
            }
        }

    } catch (err) {
        console.error('Error calculating driver salary:', err);
        throw new Error(`Failed to calculate Driver Salary: ${err.message}`);
    }
}

