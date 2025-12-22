// This middleware checks if the model/table is the right one
/** This middleware ensures that if say you want to delete an email for a certain customer,
 * But using the employee route you are alerted that the email belongs to the employee
 * and not the customer so It cannot deleted.
 */
//

import prisma from "../../config/prisma.js";

export const validateModelName_Email = (modelName) => {
    return async(req, res, next) => {
        // Get email from the link(route)
        const { email } = req.params

        // Validate Format
        if (!email || !email.includes('@')) {
            return res.status(400).json("Invalid or Missing Email")
        }

        try {
            // Finding user by email. In the schema we have an email section
            const user = await prisma.user.findUnique({where: {email}})

            if(!user) {
                return res.status(404).json({message: "User not found with that email"})
            }

            let record;// An empty variable to hold the id it would later obtain form Prisma(database)

            // Try and catch block for the actual work
            switch (modelName) {
                case 'CustomerProfile': // If it is a customerProfile specified in the argument, find/make sure of the id
                    record = await prisma.customerProfile.findUnique({ where: { userId: user.id}}); // Match the userId in the CustomerProfile Table with the id in the User table, then assign the record with the variable record
                    break;
                case 'EmployeeProfile': // If it is an employeeProfile specified in the argument, find/make sure of the id
                    record = await prisma.employeeProfile.findUnique({ where: { userId: user.id}}); // Match the userId in the EmployeeProfile Table with the id in the User table, then assign the record with the variable record
                    break; 
                default: // Else
                    return res.status(400).json({ message: "Unknown Model/Table specified"})
            }

            if (!record) { // If there is no record at all.
                return res.status(500).json({
                    message: `No ${modelName === 'CustomerProfile' ? 'customer' : 'employee'} found with that email`
                })
            }

            //If I want to call the record later on in the future
            res.record = record;

            next();

        } catch (err) {
            res.status(500).json({
                message: "Couldn't get Record(email). Server Error during Validation", error: err.message
            })
        }

    }
}

