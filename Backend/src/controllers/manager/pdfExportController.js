// This controller is used to export driver reports to pdf format

import prisma from '../../../config/prisma.js';
import PDFDocument from 'pdfkit';

export const exportDriverReportsToPdf = async (req, res) => {
    try {
        // Filter by date range using query params
        const { startDate, endDate, filter }= req.query; 

        let where = {};

        if (filter){
            const now = new Date(); // To get the current date and time
            let start, end; // The date range for filtering

            //Choosing start and end dates based on the filter type
            switch (filter) {
                case 'daily':
                    // Filter for today's reports only
                    start = new Date(now.setHours(0,0,0,0)); //Today at 00:00:00:00. Hour, minute, second, millisecond
                    end = new Date(now.setHours(23,59,59,999)); // Today at 23:59
                    break;
                case 'weekly':
                    // Filter reports from the start of this week (Sunday) to end (Saturday)
                    const day = now.getDay(); // 0 = Sunday, 6 = Saturday
                    start = new Date(now);
                    start.setDate(now.getDate() - day);
                    start.setHours(0,0,0,0);
                    end = new Date(start);
                    end.setDate(start.getDate() + 6);
                    end.setHours(23,59,59,999);
                    break;
                case 'monthly':
                    // Filter all reports in the current month
                    start = new Date(now.getFullYear(), now.getMonth(), 1); // 1st of the month
                    end = new Date(now.getFullYear(), now.getMonth() + 1, 0); // Last day of month
                    end.setHours(23, 59, 59, 999);
                    break;
                case 'yearly':
                    // Filter all reports in the current year
                    start = new Date(now.getFullYear(), 0, 1);
                    end = new Date(now.getFullYear(), 11, 31, 23, 59,59, 999); // Dec 31
                    break;
            }
                // Apply the date range filter to the query
                where.reportDate = { gte: start, lte: end};
        }

        if (startDate && endDate){
            where.reportDate = {
                gte: new Date(startDate),
                lte: new Date(endDate),
            };
        }

        // Exclude reports explicitly rejected by drivers (approved === false)
        where.approved = { not: false };

        const reports = await prisma.driverReport.findMany({
            where,
            include: {
                driver: {
                    select: {
                        id: true,
                        name: true,
                        email: true,
                        role: true,
                        createdAt: true,
                        employeeProfile: {
                            select: {
                                department: true,
                            }
                        }
                    }
                },
                loads: true
            },
            orderBy: { reportDate: 'desc'}
        });

        // Initialize PDF document with better margins
        const doc = new PDFDocument({ 
            margin: 50, 
            size: 'A4',
            layout: 'portrait'
        });

        //‼️=============================
        // === Report date generated ===
        //‼️=============================
        const currentDate = new Date().toLocaleDateString();
        const filename = `driver_reports_${currentDate}.pdf`;

        //‼️=============================
        // === Set headers ===
        //‼️=============================
        res.setHeader('Content-Type', 'application/pdf');
        res.setHeader('Content-Disposition', `attachment; filename="${filename}"`);

        //‼️========================================
        // === Pipe the PDF stream to response ===
        //‼️=============================
        doc.pipe(res); 

        //‼️=============================
        // === Header with company info ===
        //‼️=============================
        doc.fontSize(24)
           .font('Helvetica-Bold')
           .fillColor('#0066CC')
           .text('MAXX Natural Mineral Water', { align: 'center' });
        
        doc.moveDown(0.5);
        
        doc.fontSize(18)
           .font('Helvetica-Bold')
           .fillColor('#333333')
           .text('Driver Reports Summary', { align: 'center' });
        
        doc.moveDown(0.5);
        
        doc.fontSize(10)
           .font('Helvetica')
           .fillColor('#666666')
           .text(`Generated on: ${currentDate}`, { align: 'center' });
        
        doc.moveDown(1);

        // Filter info (if filter is applied)
        if (filter) {
            doc.fontSize(12)
               .font('Helvetica-Bold')
               .fillColor('#333333')
               .text(`Filter: ${filter.charAt(0).toUpperCase() + filter.slice(1)} Reports`, { align: 'left' });
            doc.moveDown(0.5);
        }

        // Calculate totals
        let totalSold = 0, totalGifted = 0, totalReturned = 0, totalWaste = 0, totalDebt = 0, totalOldDebt = 0;
        reports.forEach(report => {
            totalSold += report.quantitySold;
            totalGifted += report.giftQty;
            totalReturned += report.returnedQty;
            totalWaste += report.wasteQty;
            totalDebt += report.debtAmount;
            totalOldDebt += report.oldDebtPaid;
        });

        //‼️=============================
        // === Summary section ===
        //‼️=============================

        doc.fontSize(14)
           .font('Helvetica-Bold')
           .fillColor('#333333')
           .text('Summary', { align: 'left' });
        
        doc.moveDown(0.5);
        
        // Summary table
        const summaryData = [
            ['Total Reports', reports.length.toString()],
            ['Total Bags Sold', totalSold.toString()],
            ['Total Gifted', totalGifted.toString()],
            ['Total Returned', totalReturned.toString()],
            ['Total Waste', totalWaste.toString()],
            ['Total Debt', `GHS ${totalDebt.toFixed(2)}`],
            ['Total Old Debt Paid', `GHS ${totalOldDebt.toFixed(2)}`]
        ];

        drawSummaryTable(doc, summaryData);
        doc.moveDown(1);

        //‼️=============================
        // === Detailed reports table ===
        //‼️=============================
        if (reports.length > 0) { // if there are reports, show the detailed reports table
            doc.fontSize(14)
               .font('Helvetica-Bold')
               .fillColor('#333333')
               .text('Detailed Reports', { align: 'left' });
            
            doc.moveDown(0.5);
            
            drawReportsTable(doc, reports);
        } else { // if there are no reports, show a message
            doc.fontSize(12)
               .font('Helvetica')
               .fillColor('#666666')
               .text('No reports found for the selected criteria.', { align: 'center' });
        }

        doc.end();

    } catch (err) {
        console.error(err);
        res.status(500).json({
            success: false,
            message: 'Failed to generate PDF export',
            error: err.message
        })
    }
}

// Helper function to draw summary table
function drawSummaryTable(doc, data) {
    const startX = 50;
    const startY = doc.y;
    const colWidth = 200;
    const rowHeight = 25;
    
    data.forEach((row, index) => {
        const y = startY + (index * rowHeight); 
        
        // Background for alternating rows
        if (index % 2 === 0) {
            doc.rect(startX, y, colWidth * 2, rowHeight)
               .fill('#F8F9FA');
        }
        
        // Labels
        doc.fontSize(11)
           .font('Helvetica-Bold')
           .fillColor('#333333')
           .text(row[0], startX + 10, y + 8);
        
        // Values
        doc.fontSize(11)
           .font('Helvetica')
           .fillColor('#0066CC')
           .text(row[1], startX + colWidth + 10, y + 8);
    });
    
    doc.y = startY + (data.length * rowHeight) + 10;
}

// Helper function to draw detailed reports table
function drawReportsTable(doc, reports) {
    const startX = 50;
    const startY = doc.y;
    const colWidths = [100, 75, 55, 55, 55, 55, 55, 55]; // Increased widths for better visibility
    const rowHeight = 30;
    const headerHeight = 35;
    
    // Table header
    doc.rect(startX, startY, colWidths.reduce((a, b) => a + b, 0), headerHeight)
       .fill('#0066CC');
    
    const headers = ['Driver Name', 'Date', 'Sold', 'Gifted', 'Returned', 'Waste', 'Debt', 'Old Debt'];
    let currentX = startX;
    
    headers.forEach((header, index) => {
        doc.fontSize(10)
           .font('Helvetica-Bold')
           .fillColor('white')
           .text(header, currentX + 5, startY + 10, { width: colWidths[index] - 10 });
        currentX += colWidths[index];
    });
    
    // Table rows
    reports.forEach((report, rowIndex) => {
        const y = startY + headerHeight + (rowIndex * rowHeight);
        
        // Row background
        if (rowIndex % 2 === 0) {
            doc.rect(startX, y, colWidths.reduce((a, b) => a + b, 0), rowHeight)
               .fill('#F8F9FA');
        }
        
        const driverName = report.driver?.name || 'Unknown';
        const date = new Date(report.reportDate).toISOString().split('T')[0];
        
        const rowData = [
            driverName,
            date,
            report.quantitySold.toString(),
            report.giftQty.toString(),
            report.returnedQty.toString(),
            report.wasteQty.toString(),
            `GHS ${report.debtAmount.toFixed(2)}`,
            `GHS ${report.oldDebtPaid.toFixed(2)}`
        ];
        
        currentX = startX;
        rowData.forEach((cell, colIndex) => {
            doc.fontSize(9)
               .font('Helvetica')
               .fillColor('#333333')
               .text(cell, currentX + 5, y + 10, { width: colWidths[colIndex] - 10 });
            currentX += colWidths[colIndex];
        });
    });
    
    // Update document position
    doc.y = startY + headerHeight + (reports.length * rowHeight) + 20;
}


