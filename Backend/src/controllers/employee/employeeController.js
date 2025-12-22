// Employee Controller

import prisma from "../../../config/prisma.js";

// @desc    Update Employee Profile
// @route   PUT /api/auth/employee/update
// @access  Private. Only logged-in employees can update their profile

export const updateEmployee = async (req, res) => {
    const userId = req.user.userId // Get the user ID from the decoded user in the authenticate.js file
    const { name, password, email, department, phone } = req.body // Get it from the frontend/Postman

    try {
        // Update the Employee
        const updatedUser = await prisma.user.update({
            where: { id: userId }, // Where the userId matches, Update
            data: {
                name,
                password,
                email,
                employeeProfile : {
                    update: {
                        phone,
                        department,
                    }
                } 
            },
            include: {
                employeeProfile: true,
            }
        })

        res.status(200).json({
            message: 'Profile Updated Successfully', user: updatedUser // Display the profile
        })
    } catch (err) {
        res.status(500).json({
            message: 'Update Failed', error: err.message
        })
    }

}

// @desc    Delete Employee's Account
// @route   DELETE /api/auth/employee/delete
// @access  Private (Only the logged-in Employees (that includes the manager) can delete their own profile)

export const deleteOwnEmployeeAccount = async (req, res) => {
    const userId = req.user.userId // Gets the userID (from my authenticate.js middleware) token, which in the middleware has both the userId and the role of the user

    try {
        // Delete the employee profile first
        await prisma.employeeProfile.deleteMany({
            where: { userId }
        });

        // Then delete from the user model/table as well
        await prisma.user.delete({
            where: { id: userId } // Find the user whose id column (from the database) equals the value stored in the userId.
        })

        // if successful
        res.status(200).json({
            status: 'success',
            message: 'Account deleted successfully'
        })
    } catch (err) {
        // If failed
        res.status(500).json({
            message: 'Account deletion failed', error: err.message
        })
    }
}

