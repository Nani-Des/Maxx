// Helper function to help check if the user is a manager

import prisma from "../../../config/prisma.js";

export const checkManager = async (userId) => {
    const employee = await prisma.employeeProfile.findUnique({
        where: { userId },
    });

    // Check if the user is an employee and whether a manager or a supervisor
    if (!employee || !['manager','supervisor'].includes((employee.department||'').toLowerCase())) {
        throw new Error('Access Denied: Only managers/supervisor can access this route');
    }

    return employee;
}



