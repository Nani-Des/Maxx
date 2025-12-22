// Customer Registration Controller
// This controller handles the registration of customers in the system.
// It checks for existing users, hashes passwords, creates new user records, and generates JWT tokens.

import prisma from '../../../config/prisma.js'
import bcrypt from 'bcryptjs'
import jwt from 'jsonwebtoken'

export const registerCustomer = async (req, res) => {
    try{
        const { name, email, password, phone, address } = req.body; // What the User(Customer needs to input)

        // Checking if user already exists
        const existingUser = await prisma.user.findUnique({where: {email}})
        if (existingUser)
            return res.status(400).json({message: 'User already exists'})

        // Hash Password
        const hashedPassword = await bcrypt.hash(password, 10)

        //Create user which relates with customerProfile in the database (schema.prisma)
        const newUser = await prisma.user.create({
            // Getting the data from the frontend/user. The data is the name, email, password and phone number
            data: {
                name,
                email,
                password: hashedPassword,
                role: 'CUSTOMER', 
                customerProfile: {
                    create: {
                        phone,
                        address
                    }
                }
            },
            include: {
                // Allows so that you can see the customer profile too when called upon
                customerProfile: true
            }
        });

        // Create JWT token. Which is a special generated set of alphanumeric values given to the user when a successful login occurs. Allows for successful login
        const token = jwt.sign(
            {userId: newUser.id, role: newUser.role}, // It encodes the who and what the person is/does
            process.env.JWT_SECRET, //Uses my JWT_SECRET as a form of a 'stamp' to generate the key
            {expiresIn: '5d'} // Expires in 5 days
        )

        console.log(newUser);
        res.status(201).json({message: 'User Created successfully',token, user: newUser})

    }catch (err){
        console.error(err);
        res.status(500).json({message: 'Something went wrong'})
    }
}
