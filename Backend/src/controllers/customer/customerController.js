// Customer Controller

import prisma from "../../../config/prisma.js";

// @desc    Update Customer Profile
// @route   PUT /api/auth/customer/update
// @access  Private (Only the logged-in customer can update their own profile)

export const updateCustomerProfile = async (req, res) => {
    const userId = req.user.userId
    const { name,password, email, phone, address} = req.body

    try {
        // Update the main user (customer) table
        const updatedUser = await prisma.user.update({
            where: { id: userId},
            data: {
                name,
                password,
                email,
                customerProfile: {
                    update: {
                        phone,
                        address,
                    }
                }
            },
            include: {
                customerProfile: true
            }
        });
        
        res.status(200).json({
            message: 'Profile updated successfully', user: updatedUser // Display
        })

    } catch (err) {
        res.status(500).json({
            message: 'Update failed', error: err.message // If it fails
        })
    }
}

// @desc    Delete Customer's Account
// @route   DELETE /api/auth/customer/delete
// @access  Private (Only the logged-in customer can delete their own profile)

export const deleteOwnCustomerAccount = async (req, res) => {
    const userId = req.user.userId // Gets the userID (from my authenticate.js middleware) token, which in the middleware has both the userId and the role of the user

    try {
         // Delete the customer profile first
        await prisma.customerProfile.deleteMany({
            where: { userId }
        });
        
        //Then delete the user
        await prisma.user.delete({
            where : { id: userId} // Find the user whose id column (from the database) equals the value stored in the userId.
        })

        // If successful
        res.status(200).json({
            message: "Your Account has been Deleted Successfully"
        })
    } catch (err) {
        // If failed
        res.status(500).json({
            message: "Unable to delete Customer Account", error: err.message
        })
    }

}

