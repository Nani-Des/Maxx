// Controller/logic to get the Manager Salary

import { getManagerSummary } from "../../services/summaryServices.js";

/**
 * Controller: Get manager summary
 * - By default: Show today's summary
 * - It can (optional) accept startDate & endDate as query parameters
 */
export const getSummary = async (req, res) => {
    try {
        // Parse dates from query
        let { startDate, endDate } = req.query;
        
        // If no dates provided default to today
        if (!startDate || !endDate) {
            const today = new Date();
            startDate = new Date(today.setHours(0, 0, 0, 0));
            endDate = new Date(today.setHours(23, 59, 59, 999));
        } else {
            startDate = new Date(startDate);
            endDate = new Date(endDate);
        }

        // Call service function
        const summary = await getManagerSummary(startDate, endDate);

        res.status(200).json({
            status: "Success",
            dateRange: { startDate, endDate },
            totals: summary,
        });
    } catch (error) {
        console.error("Error Fetching manager summary: ", error);
        res.status(500).json({
            status: "error",
            message: "Failed to fetch summary",
        })
    }
}
