// This middleware checks if the model/table is the right one
/** This middleware ensures that if say you want to delete an id for a certain customer,
 * But using the employee route you are alerted that the id belongs to the employee
 * and not the customer so It cannot deleted.
 */
//

import prisma from "../../config/prisma.js";

export const validateModelName = (modelName) => {
    return async(req, res, next) => {
        // Get the id from the link and convert to from string to a number
        const id = Number(req.params.id)

        // If it couldn't convert to a number display this...
        if (isNaN(id)) {
            res.status(400).json({ message: "Invalid ID Format. It has to be a number"})
        }

        try {
            if (modelName === "CustomerProfile") {
                // Fetch the user and their profile
                const user = await prisma.user.findUnique({
                    where: { id: parseInt(id) },
                    include: { customerProfile: true }
                });

                if (!user) {
                    return res.status(404).json({ message: "User not found" });
                }

                // Check if the user has a customer profile
                if (!user.customerProfile) {
                    return res.status(400).json({ message: "This user is not a customer" });
                }

            }
            if (modelName === "EmployeeProfile") {
                // Fetch the user and their profile
                const user = await prisma.user.findUnique({
                    where: { id: parseInt(id) },
                    include: { employeeProfile: true }
                });

                if (!user) {
                    return res.status(404).json({ message: "User not found" });
                }

                // Check if the user has a customer profile
                if (!user.employeeProfile) {
                    return res.status(400).json({ message: "This user is not an employee" });
                }

            }
        } catch (err) {
            res.status(400).json({message: "Didn't Get Model/Table Name", error: err.message})
        }

        next()

        //Checks for a user in individual tables not from the user(general) table
        // // Try and catch block for the actual work
        // try {
        //     let record; // An empty variable to hold the id it would later obtain form Prisma(database)

        //     // The modelName it obtained earlier as an argument
        //     switch(modelName){
        //         case 'CustomerProfile': // If it is a customerProfile specified in the argument, find/make sure of the id
        //             record = await prisma.customerProfile.findUnique({ where: {id}})
        //             break;
        //         case 'EmployeeProfile': // If it is an employeeProfile specified in the argument, find/make sure of the id
        //             record = await prisma.employeeProfile.findUnique({where: {id}})
        //             break; // End here if found.
        //         default: // Else
        //             return res.status(500).json({message: "Unknown Model/Table specified in Validation"})
        //     }

        //     if(!record) { // If there is no record at all.
        //         return res.status(500).json({message: `No ${modelName === 'CustomerProfile' ? 'customer' : 'employee'} found with ID ${id}`})
        //     }

        //     //Attaching record to request in case needed in future
        //     req.record = record

        //     next();
        // } catch (err) {
        //     res.status(500).json({
        //         message: "Couldn't get the record(ID). Database Error during validation.", error: err.message
        //     })
        // }
    }
}

