// This file is used for employees only.
// This is to allow the MANAGER (superuser) to be able to generate a code to allow employees register.
// Default expiry would be 24 hours
/**
 * FIRST: Generate the code POST /api/auth/manager/codes
 * OPTIONAL: Manager can revoke/cancel a code (prevent it from being usable) PATCH /api/auth/manager/codes/:id/revoke
 * SECOND: Verify code (POST /api/auth/employee/codes/verify)
 */

import prisma from "../../../config/prisma.js";
import bcrypt from "bcryptjs";
import { checkManager } from "../../utils/bags_helpers/managerHelper.js"
import { errorChecking } from "../../utils/errorConsole.js"
// Utility Function: Generate random 6-digit code
function generateCode() {
    return Math.floor(100000 + Math.random() * 900000).toString();
}

// Manager: generating new screening code
export const generateCodeController = async (req, res) => {
    try {
        const { expiresInHours, targetRole } = req.body;
        const managerId = req.user.userId; // This is obtained from the authenticate middleware to get the user id

        // Check if the user is a manager
        checkManager(managerId)

        // Restrict allowed target roles
        if(!["EMPLOYEE", "SUPERVISOR", "MANAGER"].includes(targetRole)) {
            return res.status(400).json({ message: "Invalid target role for the code generation" });
        }

        const rawCode = generateCode();
        console.log("The code is: ", rawCode)
        const codeHash = await bcrypt.hash(rawCode, 10); // To encrypt the generated code

        const expiresAt = new Date();
        expiresAt.setHours(expiresAt.getHours() + (expiresInHours || 24)); // Take the hours from the user else default (24 hours)

        // Storing the code in the database
        const code = await prisma.screeningCode.create({
            data: {
                codeHash,
                expiresAt,
                createdBy: managerId,
                targetRole,
            }
        });

        // What is returned to the frontend
        return res.status(201).json({
            message: "Screening code generated",
            code: rawCode, // Return the raw code only once
            id: code.id,
            targetRole,
            expiresAt: code.expiresAt,
        });

    } catch (err) {
        errorChecking(res, err, "Error generating screening code.")
    }
}

// Manager: List screening codes created by this manager
export const getCodesController = async (req, res) => {
    try {
        const managerId = req.user.userId;

        const codes = await prisma.screeningCode.findMany({
            where: { createdBy: managerId },
            orderBy: { createdAt: 'desc' },
            select: {
                id: true,
                targetRole: true,
                expiresAt: true,
                revoked: true,
                createdAt: true,
            }
        });

        return res.json({ codes });
    } catch (err) {
        errorChecking(res, err, 'Error fetching screening codes');
    }
}

// Manager: Revoking a code
export const revokeCodeController = async (req, res) => {
    try {
        const { id } = req.params;

        if (req.user.role !== "MANAGER") {
            return res.status(403).json({ message: "Only managers can revoke codes." });
        }

        const updated = await prisma.screeningCode.update({
            where: { id: parseInt(id) },
            data: { revoked: true, revokedAt: new Date() },
        });

        return res.json({ message: "Code revoked successfully", updated });
    } catch (err) {
        errorChecking(res, err, "Error roving screening code" );
    }
}

// Manager: delete a code permanently
export const deleteCodeController = async (req, res) => {
    try {
        const { id } = req.params;
        if (req.user.role !== 'MANAGER') return res.status(403).json({ message: 'Only managers can delete codes.' });

        await prisma.screeningCode.delete({ where: { id: parseInt(id) } });
        return res.json({ message: 'Code deleted successfully' });
    } catch (err) {
        errorChecking(res, err, 'Error deleting screening code');
    }
}

// Cleanup job: delete codes that are expired >24h OR revoked >24h
export const cleanupOldCodes = async () => {
    try {
        const cutoff = new Date();
        cutoff.setHours(cutoff.getHours() - 24);

        const deleted = await prisma.screeningCode.deleteMany({
            where: {
                OR: [
                    { revoked: true, revokedAt: { lt: cutoff } },
                    { expiresAt: { lt: cutoff } },
                ],
            },
        });

        console.log('Screening code cleanup removed', deleted.count, 'records');
    } catch (err) {
        console.error('Error cleaning up screening codes', err);
    }
}

// Employee: Verify a code
export const verifyCodeController = async (req, res) => {
    try {
        const { code, role } = req.body;

        const activeCodes = await prisma.screeningCode.findMany({ 
            where: { 
                revoked: false,
                expiresAt: { gt: new Date() },
                targetRole: role,
            },
        });

        for (let entry of activeCodes) {
            const isMatch = await bcrypt.compare(code, entry.codeHash);
            if (isMatch) {
                return res.json({ valid: true, message: "Code verified" });
            }
        }

        return res.status(400).json({ valid: false, message: "Invalid or expired code" });
    } catch (err) {
        errorChecking(res, err, "Error verifying code" )
    }
}

