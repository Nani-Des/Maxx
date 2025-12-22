// This middleware restricts certain routes based on the user's Role
// It takes an argument which is the user Role (i.e 'MANAGER', 'EMPLOYEE', or 'CUSTOMER')

export default function restrictTo(...allowedRoles) {
    // The '...' in the above line simply allows for any number of arguments, which then stores it as an array inside the function
    return (req, res, next) => {
        try {
            // Should be able to get the role from my 'authenticate.js'
            // Allows for optional chaining. Meaning it won't throw an error, it will just set 'userRole' to undefined
            const userRole = req.user?.role

            // If there is no role or one of the allowed routes, block access
            if (!userRole || !allowedRoles.includes(userRole)){
                return res.status(403).json({message: "You do not have Permission to perform this action"})
            }

            // If role is allowed move on to the next middleware
            next()
        } catch (err) {
            res.status(500).json({
                // Catch any errors
                message: "Server Error in Role Check.", error: err.message
            })
        }
        
    }
}

