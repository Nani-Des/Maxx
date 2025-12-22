//Employee Registration Controller
// This controller handles the registration of employees in the system.
// It checks for existing users, hashes passwords, creates new user records, and generates JWT tokens.

import prisma from '../../../config/prisma.js'
import bcrypt from 'bcryptjs'
import jwt from 'jsonwebtoken'

export const registerEmployee = async (req, res) => {
    try{
        // What the frontend takes
        const { name, email, password, phone, department, salary, code } = req.body;

        // Checking if there is already an exist user
        const existingUser = await prisma.user.findUnique({ where: { email } });
        if (existingUser) 
            return res.status(400).json({ message: 'User already exists'})

        // Verify screening code (must be valid, not expired/revoked)
        const activeCodes = await prisma.screeningCode.findMany({
            where: {
                revoked: false,
                expiresAt: { gt: new Date() },
            },
        });

        // Ensure the provided code is treated as a string (bcrypt expects strings)
        const providedCode = code == null ? '' : String(code);

        let validCode = false;
        for (let entry of activeCodes) {
            // Skip entries without a hash
            if (!entry || !entry.codeHash) continue;
            try {
                const isMatch = await bcrypt.compare(providedCode, entry.codeHash);
                if (isMatch) {
                    validCode = true;
                    break;
                }
            } catch (bcryptErr) {
                // If bcrypt throws, skip this entry and continue
                // (avoid crashing the whole request because of one bad DB row)
                // eslint-disable-next-line no-console
                console.warn('bcrypt compare failed for screening code entry:', bcryptErr?.message ?? bcryptErr);
                continue;
            }
        }

        if (!validCode) {
            return res.status(400).json({ message: "Invalid or expired screening code" });
        }

        // Hashing the Password
        const hashedPassword = await bcrypt.hash(password, 10);

        const newUser = await prisma.user.create({
            // What data is needed from the frontend
            data:{
                name,
                email,
                password: hashedPassword,
                role: 'EMPLOYEE',
                employeeProfile: {
                    create: {
                        phone,
                        department,
                        salary
                    }
                }
            },
            include: {
                // Allows so that you can see the employee profile too when called upon
                employeeProfile: true
            }
        });

        // Create JWT token. Which is a special generated set of alphanumeric values given to the user when a successful login occurs. Allows for successful login
        const token = jwt.sign(
            { userId: newUser.id, role: newUser.role}, // Creates the token for the user id and the role
            process.env.JWT_SECRET,
            {expiresIn: '5d'} // Expires in 5 days
        );

        res.status(201).json({
            token,
            user: newUser
        });

    } catch(err){
        console.error(err);
        res.status(500).json({ message: 'Something went wrong'})
    }
}
