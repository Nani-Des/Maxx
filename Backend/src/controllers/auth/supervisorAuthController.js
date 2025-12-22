// Register A supervisor
// If the email is already registered as an employee just upgrade the role to a SUPERVISOR

import prisma from "../../../config/prisma.js";
import { errorChecking } from "../../utils/errorConsole.js";
import bcrypt from 'bcryptjs'
import jwt from 'jsonwebtoken'

export const registerSupervisor = async (req, res) => {
      try {
        // What the frontend takes
        const { name, email, password, phone, department, salary, code } = req.body;

        const existingUser = await prisma.user.findUnique({
            where: { email }
        });

        if (existingUser) {
            if (existingUser.role === 'SUPERVISOR') {
                return res.status(400).json({ error: 'User is already a supervisor' });
            }
            if (existingUser.role === 'EMPLOYEE') {
                // Promote to supervisor
                const updatedUser = await prisma.user.update({
                    where: { email },
                    data: { role: 'SUPERVISOR' },
                });

                return res.status(200).json({
                    message: 'Employee promoted to Supervisor',
                    user: { 
                        id: updatedUser.id,
                        email: updatedUser.email,
                        role: updatedUser.role
                    },
                });
            }
            return res.status(400).json({ error: 'User exists with a different role' });
        }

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

        // Create a new supervisor
        const hashedPassword = await bcrypt.hash(password, 10);

        const supervisor = await prisma.user.create({
            data: {
                name,
                email,
                password: hashedPassword,
                role: 'SUPERVISOR',
                employeeProfile: {
                    create: {
                        phone,
                        department,
                        salary
                    }
                }
            },
            include: {
                // Allows to display the employee profile too as well
                employeeProfile: true
            }
        })

        const token = jwt.sign(
            { userId: supervisor.id, role: supervisor.role}, // Create the token for the userId and role
            process.env.JWT_SECRET,
            {expiresIn: '5d'} // Expire in 5 days
        )

        res.status(201).json({
            token,
            user: supervisor
        });
      } catch (err) {
        errorChecking(res, err);
      } 
}
