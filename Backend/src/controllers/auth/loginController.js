// Logging in the User (EMPLOYEE, CUSTOMER)

import prisma from "../../../config/prisma.js";
import { handleFailedLoginAttempt, isAccountLocked } from "../../utils/loginAttemptHandler.js";
import bcrypt from "bcryptjs";
import jwt from 'jsonwebtoken'

export const login = async (req, res) => {
    console.log('Login request received');
    try {
        const {email, password} = req.body;
        console.log('Email:', email);

        //Checking User using the email
        const user = await prisma.user.findUnique({ where: { email }});
        console.log('User found:', !!user);
        if (!user) 
            return res.status(404).json({ message: 'User not found'})

        // What is Displayed if the Account is locked
        if (isAccountLocked(user)) {
            return res.status(403).json({message: `Account locked. Try again later at ${new Date(user.lockUntil).toLocaleString()}`, tryAgainAt: user.lockUntil});
        }

        //Checking User using the password
        const isMatch = await bcrypt.compare(password, user.password);
        console.log('Password match:', isMatch);
        if(!isMatch){
            // Increment login attempts and possibly lock the user
            await handleFailedLoginAttempt(user);
            return res.status(401).json({ message: 'Invalid Credentials' });
        }
            
        // Updating the database if there was some number(s) of failed attempts
        await prisma.user.update({
            where: {email},
            data: {loginAttempts:0, lockUntil: null, lockoutCount: 0}
        })

        // Creation of the jwt token
        const token = jwt.sign(
            { userId: user.id, role: user.role }, // It encodes the who and what the person is/does
            process.env.JWT_SECRET, // Uses my JWT_SECRET as a form of a 'stamp' to generate the key
            {expiresIn: '5d'} // Expires in 5 days
        )
        
        res.status(200).json({ message: 'Logged In Successfully' ,token, user: user }) // Success

    } catch (err) {
        console.error(err);
        res.status(500).json({message: 'Server error'})
    }
}


