// This file checks how many failed attempts a user has made, lock the account if necessary, and prevent login if the account is locked.

import prisma from "../../config/prisma.js";
import { logAuthEvent } from "./authLogger.js";

// Handles failed login attempts
export const handleFailedLoginAttempt = async (user) => {
    const updates = {loginAttempts: user.loginAttempts +1} // Counter to increment the number of failed attempts to update the value in the database
    
    // Lock account if failed attempts reach 4
    if (updates.loginAttempts >=4) {
        const baseDuration = 1000 * 60 * 60 * 2 // 2 hours in milliseconds
        const lockDuration = baseDuration * Math.pow(2, user.lockoutCount || 0) // 2 to the power the number of login tries
        updates.lockUntil = new Date(Date.now() + lockDuration) // Lock until the date now + lockDuration
        updates.loginAttempts = 0 // reset the no of attempts after locking
        updates.lockoutCount = (user.lockoutCount || 0) + 1 // Counter for the number of number of times user has been locked out
        logAuthEvent(`Account locked for user: ${user.email} until ${updates.lockUntil}`) // Logs when it locks the user
    }
    logAuthEvent(`Failed login attempt for user: ${user.email} (attempts ${updates.loginAttempts})`) //Logs the log in number onto the 'authLogger' file
    
    // Update the user in DB
    await prisma.user.update({
        where: { email: user.email},
        data: updates, 
    }) 


}

//Checks if the user is locked out
export const isAccountLocked = (user) => {
    // Check if the user object has a lockUntil property and returns 'false' if it doesn't
    if (!user.lockUntil) {
        return false;
    }
        
    const now = new Date(); // Constant representing the current date and time
    // Comparing the current time (const: 'now') to the lockUntil time. If the current time is before the lockUntil, the function returns true (account is locked), otherwise, it returns false (account is not locked)
    return now < new Date(user.lockUntil); 
}

