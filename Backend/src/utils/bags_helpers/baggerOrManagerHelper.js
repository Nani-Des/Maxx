// helper functions for bagging records. Helps check if the employee is a manager or a bagger or both

import prisma from "../../../config/prisma.js";

export const checkBaggerOrManager = async (userId) => {
    const employee = await prisma.employeeProfile.findUnique({
        where: { userId },
    });

    if (!employee) throw new Error('Employee profile not found');

    const allowedDepartments = ['supervisor', 'manager'];

    if (!allowedDepartments.includes(employee.department.toLowerCase())) {
        throw new Error('Access Denied')
    }

    return employee;
}

