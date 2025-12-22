// Handles logic for baggers (based on bagsProcessed, using baggerRatePer100)

import prisma from "../../../config/prisma.js";

export const calculateBaggerSalary = async (userId, startDate, endDate) => {
    try {
        // Ensure userId is an integer (Prisma expects Int for userId fields)
        const userIdInt = Number(userId);
        if (!Number.isInteger(userIdInt)) {
            throw new Error('Invalid userId. Expected an integer value.');
        }
        // Getting the employee profile
        const employee = await prisma.employeeProfile.findUnique({
            where: { userId: userIdInt }
        });

        // Throw an error if the id obtained is not an employee or not a bagger (case-insensitive)
        if (!employee || (employee.department || '').toLowerCase() !== 'bagger') {
            throw new Error('Not a valid bagger');
        }

        // Getting total bags processed within date range (only approved records)
        const bagRecords = await prisma.baggingRecord.findMany({
            where: {
                baggerId: employee.userId, // Use employee.userId (User id)
                approved: true,
                recordDate: {
                    gte: new Date(startDate), // greater than or equal to startDate
                    lte: new Date(endDate) // lesser than or equal to endDate
                }
            }
        });

        // Calculating the total bags produced
        const totalBags = bagRecords.reduce((sum, rec) => sum + rec.bagsCount, 0)

        // Get latest price setting for baggerRatePer100
        const priceSetting = await prisma.priceSetting.findFirst({
            orderBy: { createdAt: 'desc' }
        });

        const ratePer100 = priceSetting?.baggerRatePer100 || 0; // Set the ratePer100 to 0 if there isn't any, else set ratePer100 to the baggerRatePer100 from the database 

        // Calculating the gross salary of the bagger
        const grossAmount = (totalBags / 100) * ratePer100;

        // Salary advance (if any) logic for the bagger
        const advances = await prisma.salaryAdvance.findMany({
            where: {
                employeeId: employee.id,
                dateIssued: { lte: new Date(endDate) } // less than or equal to the endDate
            }
        });
        // Calculate the total advances taken
        const totalTaken = advances.reduce((sum, account) => sum + account.amount, 0);

        // Get already deducted advances
        const previous = await prisma.salaryRecord.findMany({
            where: {
                employeeId: employee.id,
                endDate: { lt: new Date(startDate) }
            },
            select: { advances: true }
        });
        // Sum the already Deducted advances
        const alreadyDeducted = previous.reduce((sum, rec) => sum + rec.advances, 0);
        // Store the difference between what was taken and already deducted in the 'outstanding' variable
        const outstanding = totalTaken - alreadyDeducted;

        // Final Calculations
        const actualDeduct = Math.min(outstanding, grossAmount);
        const netAmount = grossAmount - actualDeduct; // Your salary - the salary advance

        return {
            grossAmount,
            netAmount,
            advances: actualDeduct,
            outstandingAdvances: outstanding - actualDeduct,
            totalBags,
        }

    } catch (err) {
        throw new Error(`Bagger salary calculation failed: ${err.message}`)
    }
}



