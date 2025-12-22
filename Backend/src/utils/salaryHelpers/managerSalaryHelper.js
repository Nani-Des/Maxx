// This is a helper for the calculation of the manager's salary in the managerSalaryController.js logic
// The file fetches the manager's fixed salary setting, get all the salary advances taken, checks how much has already been deducted in previous salaries and calculate the outstanding advances and net salary


import prisma from "../../../config/prisma.js";

export const calculateManagerSalary = async (managerId, fromDate, toDate) => {
    const fixedSalarySetting = await prisma.fixedSalarySetting.findFirst({
        where: { department: "Manager" },
        orderBy: { createdAt: "desc" }
    });
    const fixedSalary = fixedSalarySetting?.amount || 0;

    // Get total salary advances taken by this manager
    const salaryAdvances = await prisma.salaryAdvance.findMany({
        where: {
            employeeId: managerId,
            dateIssued: { lte: toDate }
        }
    });
    const totalAdvancesTaken = salaryAdvances.reduce((sum, adv) => sum + adv.amount, 0);

    // Get advances already deducted in past salary records
    const previousSalaryRecords = await prisma.salaryRecord.findMany({
        where: {
            employeeId: managerId,
            endDate: {
                lt: fromDate
            }
        },
        select: {
            advances: true
        }
    });
    const totalAdvancesAlreadyDeducted = previousSalaryRecords.reduce((sum, rec) => sum + rec.advances, 0);

    const outstandingAdvances = totalAdvancesTaken - totalAdvancesAlreadyDeducted;

    // Calculate net salary
    const grossAmount = fixedSalary;
    const actualAdvanceDeduction = Math.min(outstandingAdvances, grossAmount);
    const netAmount = grossAmount - actualAdvanceDeduction;
    const remainingOutstandingAdvances = outstandingAdvances - actualAdvanceDeduction

    return {
        grossAmount,
        advances: actualAdvanceDeduction,
        netAmount,
        outstandingAdvances: remainingOutstandingAdvances
    }
}


