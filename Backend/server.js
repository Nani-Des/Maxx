import 'dotenv/config';
import express from 'express';
import { EventEmitter } from 'events';
import customerRoutes from './src/routes/customer/customerRoutes.js'
import employeeRoutes from './src/routes/employee/employeeRoutes.js'
import screeningCodeRoutes from './src/routes/auth/screeningCodeRoutes.js'
import { cleanupOldCodes } from './src/controllers/auth/screeningCodeController.js'
import loginRoutes from './src/routes/auth/loginRoutes.js';
import customerProfileRoutes from './src/routes/auth/customerProfileRoutes.js'
import notFound from './src/middlewares/notFoundRoute.js'
import employeeProfileRoutes from './src/routes/auth/employeeProfileRoutes.js'
import managerRoutes from './src/routes/managers/managerRoutes.js'
import cors from 'cors'
import driverReportRoutes from './src/routes/employee/driverReportRoutes.js'
import priceSettingRoutes from './src/routes/pricing/priceSettingRoutes.js'
import bagRoutes from './src/routes/accounts/bagRoutes.js'
import salaryRoutes from './src/routes/salary/salaryRoutes.js'
import forgotPasswordRoutes from './src/routes/auth/forgotPasswordRoutes.js'
import summaryRoutes from './src/routes/summary/summaryRoutes.js'
import managerDelete from './src/routes/managers/managerDeleteRoutes.js';
import expensesRoutes from './src/routes/managers/expenseRoutes.js'
import announcementRoutes from './src/routes/managers/announcementRoutes.js';
import assistantRoutes from './src/routes/assistant/assistantRoutes.js'
// .env is loaded via the side-effect import at the top of this file

// Increase the default max listeners to avoid MaxListenersExceededWarning when
// multiple listeners are attached in dev tooling or middleware.
EventEmitter.defaultMaxListeners = Math.max(EventEmitter.defaultMaxListeners, 20);

const app = express();

// CORS configuration: allow specific origins and handle preflight requests.
// Note: when credentials: true is set, Access-Control-Allow-Origin cannot be '*'.
const allowedOrigins = [
    'http://localhost:50100', // local dev frontend
    'https://mod.myadmo.com', // production frontend 
    'https://max.myadmo.com',
    'http://31.97.75.239',
];

const corsOptions = {
    origin: function (origin, callback) {
        // allow requests with no origin (like mobile apps, curl, or same-origin)
        if (!origin) return callback(null, true);
        if (allowedOrigins.indexOf(origin) !== -1) {
            return callback(null, true);
        }
        return callback(new Error('CORS policy: This origin is not allowed'), false);
    },
    methods: ['GET', 'HEAD', 'PUT', 'PATCH', 'POST', 'DELETE', 'OPTIONS'],
    allowedHeaders: ['Content-Type', 'Authorization', 'Accept'],
    credentials: true,
    optionsSuccessStatus: 204,
};

app.use(cors(corsOptions));
app.use(express.json()); // For parsing application/json
app.use(express.urlencoded({ extended: true})) // For parsing application/x-www-form-urlencoded

// Routes
app.use('/auth/customer', customerRoutes); // Customer Register Route
app.use('/auth/employee', employeeRoutes); // Employee Register Route
app.use('/auth', screeningCodeRoutes); // Screening code routes
app.use('/auth/login', loginRoutes); // Login Routes
app.use('/auth/customer', customerProfileRoutes) // Customer Dashboard
app.use('/auth/employee', employeeProfileRoutes) // Employee Dashboard
app.use('/auth/manager', managerRoutes) // Manager Dashboard
app.use('/auth/manager', managerDelete) // Manager Account Deletion Routes
app.use('/driver-report', driverReportRoutes) // Driver daily report route
app.use('/price-setting', priceSettingRoutes); // Manager Price Setting Route
app.use('/manager', managerRoutes); // Manager Routes
app.use('/manager', expensesRoutes); // Manager Expense Routes
app.use('/bag', bagRoutes) // bags Routes for Manager and the Bagger
app.use('/salary', salaryRoutes) // Salary Routes of employees
app.use('/assistant', assistantRoutes) // Assistant-specific routes (assigned reports)
app.use('/auth', forgotPasswordRoutes) // The route that sends the otp code
app.use("/manager", summaryRoutes); // This routes is for querying for summary of the driver report
app.use("/announcement", announcementRoutes) // This is the routes for announcements



app.use(notFound) //In case a route doesn't exist

const port = process.env.PORT || 8000;

// Create server instance
const server = app.listen(port, () => {
    console.log(`Server is running on port ${port}`);
});

// Handle server errors
server.on('error', (error) => {
    console.error('Server error:', error);
});

// Handle unhandled promise rejections
process.on('unhandledRejection', (reason, promise) => {
    console.error('Unhandled Rejection at:', promise, 'reason:', reason);
});

// Handle uncaught exceptions
process.on('uncaughtException', (error) => {
    console.error('Uncaught Exception:', error);
});

// Schedule cleanup job every hour to remove old/expired/revoked codes (>24h)
setInterval(() => {
    try {
        cleanupOldCodes();
    } catch (e) {
        console.error('Cleanup failed', e);
    }
}, 1000 * 60 * 60); // every hour



export default app;
