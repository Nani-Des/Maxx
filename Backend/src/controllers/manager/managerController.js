// Manager Controller (logic)

import prisma from '../../../config/prisma.js';
import { checkManager } from '../../utils/bags_helpers/managerHelper.js';

// @desc    View Dashboard
// @route   GET /api/auth/manager/dashboard
// @access  Private. Only manager can view his/her dashboard
export const viewDashboard = async (req, res) => {
    try {
        const {userId, role} = req.user;

        // Allow only MANAGER or ADMIN to access
        if (role !== 'MANAGER' && role !== 'ADMIN'){
            return res.status(403).json({
                message: 'Access denied. Not a manager'
            })
        }

        const user = await prisma.user.findUnique({
            where: {id: userId},
            include: {employeeProfile: true},
        })

        res.json({
            message: `Welcome ${role.toLowerCase()}!`,
            id: user.id,
            email: user.email,
            role: user.role,
            name: user.name,
            employeeProfile: user.employeeProfile
            // Area to include stats, reports, salaries etc. goes here
        })
    } catch (err) {
        res.status(500).json({
            message: 'Something went wrong ', error: err.message 
        })
    }
}

// @desc    View all Employees
// @route   GET /api/auth/manager/employees
// @access  Private. Only manager can view all employees
export const viewAllEmployees = async(req, res) => {
    const { role } = req.user;

    // Allow only managers/admins/supervisors to view this route
    if (role !== 'MANAGER' && role !== 'SUPERVISOR' && role !== 'ADMIN') {
        return res.status(403).json({
            message: 'Access Denied. Only managers/supervisors can view this route'
        })
    }

    try {
        // Fetch all the users that have an employee profile
        const employees = await prisma.user.findMany({
            where: {
                OR: [
                    { role: 'EMPLOYEE'},
                    { role: 'MANAGER'}, // When I upgrade employees to Managers later on in the future
                    { role: 'SUPERVISOR'} // Include supervisors as they are also employees
                ],
                employeeProfile: {
                    // Just so that other Users say (Customers) would not show
                    // So basically return users who are associated (linked) with an employeeProfile record
                    isNot: null,
                },
            },
            select: {
                // Show only;
                id: true,
                name: true,
                email: true,
                role: true,
                employeeProfile: true
            }
        });
        res.json({ employees })
    } catch (err){
        res.status(500).json({ message: 'Failed to fetch Employees.', error: err.message})
    }
}

// @desc    View All Customers
// @route   GET /api/auth/manager/customers
// @access  Private. Only manager can view all Customers
export const viewAllCustomers = async(req, res) => {
    const { role } = req.user;
    // Just making sure it is the Manager
    if (role !== 'MANAGER' && role !== 'ADMIN') {
        res.status(403).json({
            message: 'Only Managers are able to view this route/link'
        })
    }

    try {
        // Fetch all the users with a Customer Profile
        const customers = await prisma.user.findMany({
            where: {
                role: "CUSTOMER",
                customerProfile: {
                    // Allows to take only linked users that are customers only
                    isNot: null,
                },
            },
            include: {
                customerProfile: true,
            }
        });

        res.json({ customers })
    } catch (err) {
        res.status(500).json({
            message: "Couldn't obtain the Customers", error: err.message
        })
    }
}

// @desc    Delete Customer By ID
// @route   DELETE /api/auth/manager/customer/id/:id
// @access  Protected. Manager can delete a particular customer.
export const deleteCustomerById = async (req, res) => {
    const { id } = req.params // Get the id number or email from the route/link
    console.log("id: ", id);

    try {

        // Delete the customer profile first
        await prisma.customerProfile.deleteMany({
            where: { userId: parseInt(id) }
        });

        // Delete the employee profile if it exists
        await prisma.employeeProfile.deleteMany({
            where: { userId: parseInt(id) }
        });
        
        //Then delete the user
        await prisma.user.delete({
            where: ({ 
                id: parseInt(id)
            })
        })

        res.status(200).json({
            message: `Customer with ${id} deleted Successfully`
        })
    } catch (err) {
        res.status(500).json({
            message: `Failed to delete customer by ID`, error: err.message
        })
    }

} 

//@desc    Delete Customer By email
// @route   DELETE /api/auth/manager/customer/email/:email
// @access  Protected. Manager can delete a particular customer.
export const deleteCustomerByEmail = async(req, res) => {
    const { email } = req.params;

    try {
        // Find the user by email
        const user = await prisma.user.findUnique({where: {email}})
        if(!user) {
            return res.status(404).json({ message: "User not found"})
        }
        
        // Delete the customer profile first. To avoid foreign key collisions
        await prisma.customerProfile.deleteMany({
            where: {userId: user.id}
        })

        //Then delete the user
        await prisma.user.delete({
            where: { email }
        })

        res.status(200).json({
            message: `Successfully Deleted Customer with ${email}`
        })
    } catch (err) {
        res.status(500).json({
            message: "Failed to delete Customer by email"
        })
    }
}

// @desc    Delete Employee By ID
// @route   DELETE /api/auth/manager/employee/id/:id
// @access  Private. Only Manager can delete a particular Employee.
export const deleteEmployeeById = async(req, res) => {
    const { id } = req.params

    try {
        // Delete the Employee profile first
        await prisma.employeeProfile.deleteMany({
            where: { userId: parseInt(id) }
        });

        // Delete the customer profile if one exists
        await prisma.customerProfile.deleteMany({
            where: { userId: parseInt(id) }
        });

        // Then Delete from the User table
        await prisma.user.delete({
            where: { id: parseInt(id)}
        })
        
        res.status(200).json({
            message: `Successfully Deleted Employee with ID ${id}`
        })
    } catch (err) {
        res.status(500).json({
            message: "Failed to delete Employee by ID", error: err.message
        })
    }
}

//@desc    Delete Employee By email
// @route   DELETE /api/auth/manager/employee/email/:email
// @access  Private. Only Manager can delete a particular Employee.
export const deleteEmployeeByEmail = async(req, res) => {
    const {email} = req.params

    try {
        // Find the user by email
        const user = await prisma.user.findUnique({where: {email}})
        if(!user) {
            return res.status(404).json({ message: "User not found"})
        }
        
        // Delete the customer profile first. To avoid foreign key collisions
        await prisma.employeeProfile.deleteMany({
            where: {userId: user.id}
        })

        //Then delete the user
        await prisma.user.delete({
            where: { email }
        })

        res.status(200).json({
            message: `Successfully deleted Employee with email ${email}`
        })

    } catch (err) {
        res.status(500).json({
            message: "Failed to delete Employee by email", error: err.message
        })
    }
}

// @desc    Delete Manager's Own Account
// @route   DELETE /api/auth/manager/delete
// @access  Private (Only logged-in managers can delete their own account)
export const deleteOwnManagerAccount = async(req, res) => {
    
    try {
        const userId = req.user.userId; // Get the user ID from the authenticated user

        checkManager(userId); // Ensure the user is a manager

        // Delete all related profiles first to avoid foreign key constraints

        // Delete employee profile if exists (since manager is also an employee)
        await prisma.employeeProfile.deleteMany({
            where: { userId }
        });

        // Delete customer profile if exists
        await prisma.customerProfile.deleteMany({
            where: { userId }
        });

        // Finally delete the user
        await prisma.user.delete({
            where: { id: userId }
        });

        res.status(200).json({
            status: 'success',
            message: 'Manager account deleted successfully'
        });
    } catch (err) {
        res.status(500).json({
            message: 'Failed to delete manager account',
            error: err.message
        });
    }
}

// @desc    Delete Manager Account by ID (Admin only)
// @route   DELETE /api/admin/manager/id/:id
// @access  Private (Admin only)
export const deleteManagerById = async(req, res) => {
    try {
        const { id } = req.params;
        // First check if the target user is actually a manager
        checkManager(parseInt(id));

        // Delete all related profiles first to avoid foreign key constraints

        // Delete employee profile if exists (since manager is also an employee)
        await prisma.employeeProfile.deleteMany({
            where: { userId: parseInt(id) }
        });

        // Delete customer profile if exists
        await prisma.customerProfile.deleteMany({
            where: { userId: parseInt(id) }
        });

        // Finally delete the user
        await prisma.user.delete({
            where: { id: parseInt(id) }
        });

        res.status(200).json({
            status: 'success',
            message: `Manager with ID ${id} deleted successfully`
        });
    } catch (err) {
        res.status(500).json({
            message: 'Failed to delete manager account',
            error: err.message
        });
    }
};

