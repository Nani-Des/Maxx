// This file handles the fixed salary logic (used by palleters, operators, baggers if no bags are recorded).

import prisma from "../../../config/prisma.js";

export const calculateFixedSalary = async (userId, department, startDate, endDate) => {
    try {
        // Ensure userId is an integer (Prisma expects Int fields)
        const uid = (typeof userId === 'string') ? parseInt(userId, 10) : userId;
        if (!Number.isInteger(uid)) {
            throw new Error(`Invalid userId provided for salary calculation: ${userId}`);
        }

        // Getting the employeeProfile
        const employee = await prisma.employeeProfile.findUnique({
            where: { userId: uid }
        });

        // Throw an error if the id obtained is not an employee or in a department
        if (!employee) {
            // eslint-disable-next-line no-console
            console.warn('calculateFixedSalary: employee not found', { userId: uid, department });
            throw new Error(`Employee not found or is not a valid ${department}`);
        }
        if ((employee.department || '').trim() !== (department || '').trim()) {
            // eslint-disable-next-line no-console
            console.warn('calculateFixedSalary: department mismatch', { userId: uid, employeeDepartment: employee.department, requestedDepartment: department });
            throw new Error(`Employee not found or is not a valid ${department}`);
        }

        // Getting Latest fixed salary setting for that department
        const fixedSetting = await prisma.fixedSalarySetting.findFirst({
            where: { department },
            orderBy: { createdAt: 'desc' }
        });
        const fixedAmount = fixedSetting?.amount || 0; // Set the fixedAmount to 0 if there isn't any, else set fixedAmount to fixedSetting from the database

        // Getting salary advances (if any) for the employee
        const salaryAdvances = await prisma.salaryAdvance.findMany({
            where: {
                employeeId: employee.id,
                dateIssued: { lte: new Date(endDate) } // less than or equal to the endDate
            }
        });
        // Calculate the total advances taken
        const totalTaken = salaryAdvances.reduce((sum, account) => sum + account.amount, 0);

        // Get already deducted advances
        const previousRecords = await prisma.salaryRecord.findMany({
            where: {
                employeeId: employee.id,
                endDate: { lt: new Date(startDate) }
            },
            select: { advances: true }
        });
        // Sum the already Deducted advances
        const alreadyDeducted = previousRecords.reduce((sum, rec) => sum + rec.advances, 0);
        // Store the difference between what was taken and already deducted in the 'outstanding' variable
        const outstanding = totalTaken - alreadyDeducted;

        // Final Calculations
        const actualDeduct = Math.min(outstanding, fixedAmount); // Take the lesser amount between the 2 (this is to ensure there is no negative calcs)
        const netAmount = fixedAmount - actualDeduct; // Your salary - the salary advance

        return{
            grossAmount: fixedAmount,
            netAmount,
            advances: actualDeduct,
            outstandingAdvances: outstanding - actualDeduct
        }

    } catch (err) {
        throw new Error(`Fixed salary calculation failed: ${err.message}`)
    }
}

