// This file creates a log file just to keep track of the the number of failed attempts to log in
import fs from 'fs' // For the file system operations (like writing to files)
import path from 'path' // For handling the paths

// Creating an absolute path to the 'authEvent.log' file in the project directory
const logFilePath = path.resolve(process.cwd(), 'authEvent.log');
console.log('')

export function logAuthEvent(event){
    const timestamp = new Date().toISOString(); // Getting the current date and time in ISO string format for timestamping log entries
    const logEntry = `[${timestamp}] ${event} \n`; // Format the log entry with the timestamp and event message
    // Appends the log entry to the 'authEvent.log'. It creates one if not available
    fs.appendFile(logFilePath, logEntry, (err) => {
        if (err) {
            console.error('Failed to write authentication event log: ', err)
        }
    });
}
