// This controller is used to export driver reports to excel format

import ExcelJs from 'exceljs';
import prisma from '../../../config/prisma.js';

//Export driver reports to excel
export const exportDriverReportsToExcel = async (req, res) => {
    try {
        const {filter, startDate, endDate} = req.query;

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
        
        if (startDate && endDate) {
            where.reportDate = {
                gte: new Date(startDate), // start date
                lte: new Date(endDate), // end date
            };
        }

        // Exclude reports that were rejected by drivers (approved === false)
        where.approved = { not: false };

        // Fetch filtered data
        const reports = await prisma.driverReport.findMany({
            where,
            include: {
                driver: {
                    select: {
                        id: true, // show id
                        name: true, // show name
                        email: true, // show email
                        role: true, // show role
                        createdAt: true, // show createdAt
                        employeeProfile: {
                            select: {
                                department: true, // show department
                            }
                        }
                    }
                },
                loads: true, // show loads
            },
            orderBy: { reportDate: 'desc'}
        });

        //‼️==========================================
        // === Create Excel workbook and worksheet ===
        //‼️=============================
        const currentDate = new Date().toLocaleDateString();
        const safeDate = new Date().toISOString().split('T')[0].replace(/-/g, '_'); // Format: YYYY_MM_DD
        const workbook = new ExcelJs.Workbook();
        const worksheet = workbook.addWorksheet(`Driver Reports ${safeDate}`);

        //‼️=============================
        // === Header Section ===
        //‼️=============================
        
        // Company header
        const headerRow = worksheet.addRow(['MAXX Natural Mineral Water']);
        headerRow.font = { size: 20, bold: true, color: { argb: 'FF0066CC' } };
        headerRow.alignment = { horizontal: 'center' };
        worksheet.mergeCells('A1:H1');
        
        // Report title
        const titleRow = worksheet.addRow(['Driver Reports Summary']);
        titleRow.font = { size: 16, bold: true, color: { argb: 'FF333333' } };
        titleRow.alignment = { horizontal: 'center' };
        worksheet.mergeCells('A2:H2');
        
        // Generation date
        const dateRow = worksheet.addRow([`Generated on: ${currentDate}`]);
        dateRow.font = { size: 10, color: { argb: 'FF666666' } };
        dateRow.alignment = { horizontal: 'center' };
        worksheet.mergeCells('A3:H3');
        
        // Filter info
        if (filter) {
            const filterRow = worksheet.addRow([`Filter: ${filter.charAt(0).toUpperCase() + filter.slice(1)} Reports`]);
            filterRow.font = { size: 12, bold: true, color: { argb: 'FF333333' } };
            worksheet.mergeCells('A4:H4');
        }
        
        // Empty row for spacing
        worksheet.addRow([]);
        
        //‼️=============================
        // === Summary Section ===
        //‼️=============================
        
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
        
        // Summary title
        const summaryTitleRow = worksheet.addRow(['Summary']);
        summaryTitleRow.font = { size: 14, bold: true, color: { argb: 'FF333333' } };
        worksheet.mergeCells(`A${worksheet.rowCount}:H${worksheet.rowCount}`);
        
        // Summary data
        const summaryData = [
            ['Total Reports', reports.length],
            ['Total Bags Sold', totalSold],
            ['Total Gifted', totalGifted],
            ['Total Returned', totalReturned],
            ['Total Waste', totalWaste],
            ['Total Debt', `GHS ${totalDebt.toFixed(2)}`],
            ['Total Old Debt Paid', `GHS ${totalOldDebt.toFixed(2)}`]
        ];
        
        summaryData.forEach((row, index) => {
            const summaryRow = worksheet.addRow(row);
            
            // Alternating row colors
            if (index % 2 === 0) {
                summaryRow.fill = {
                    type: 'pattern',
                    pattern: 'solid',
                    fgColor: { argb: 'FFF8F9FA' }
                };
            }
            
            // Style the labels
            summaryRow.getCell(1).font = { bold: true, color: { argb: 'FF333333' } };
            summaryRow.getCell(2).font = { color: { argb: 'FF0066CC' } };
        });
        
        // Empty row for spacing
        worksheet.addRow([]);
        
        //‼️=============================
        // === Detailed Reports Section ===
        //‼️=============================
        
        if (reports.length > 0) {
            // Detailed reports title
            const detailsTitleRow = worksheet.addRow(['Detailed Reports']);
            detailsTitleRow.font = { size: 14, bold: true, color: { argb: 'FF333333' } };
            worksheet.mergeCells(`A${worksheet.rowCount}:H${worksheet.rowCount}`);
            
            // Table headers
            const headerData = ['Driver Name', 'Date', 'Sold', 'Gifted', 'Returned', 'Waste', 'Debt', 'Old Debt'];
            const headerRow2 = worksheet.addRow(headerData);
            headerRow2.font = { bold: true, color: { argb: 'FFFFFFFF' } };
            headerRow2.fill = {
                type: 'pattern',
                pattern: 'solid',
                fgColor: { argb: 'FF0066CC' }
            };
            
            // Add data rows
            reports.forEach((report, index) => {
                const dataRow = worksheet.addRow([
                    report.driver?.name || 'Unknown',
                    report.reportDate ? report.reportDate.toISOString().split('T')[0] : '',
                    report.quantitySold ?? 0,
                    report.giftQty ?? 0,
                    report.returnedQty ?? 0,
                    report.wasteQty ?? 0,
                    report.debtAmount ?? 0,
                    report.oldDebtPaid ?? 0
                ]);
                
                // Alternating row colors
                if (index % 2 === 0) {
                    dataRow.fill = {
                        type: 'pattern',
                        pattern: 'solid',
                        fgColor: { argb: 'FFF8F9FA' }
                    };
                }
                
                // Format currency columns
                dataRow.getCell(7).numFmt = '"GHS"#,##0.00';
                dataRow.getCell(8).numFmt = '"GHS"#,##0.00';
            });
        } else {
            // No reports message
            const noDataRow = worksheet.addRow(['No reports found for the selected criteria.']);
            noDataRow.font = { size: 12, color: { argb: 'FF666666' } };
            noDataRow.alignment = { horizontal: 'center' };
            worksheet.mergeCells(`A${worksheet.rowCount}:H${worksheet.rowCount}`);
        }

        // Set column widths
        worksheet.columns = [
            { header: 'Driver Name', key: 'driver', width: 20 },
            { header: 'Date', key: 'date', width: 15 },
            { header: 'Sold', key: 'sold', width: 12 },
            { header: 'Gifted', key: 'gifted', width: 10 },
            { header: 'Returned', key: 'returned', width: 12 },
            { header: 'Waste', key: 'waste', width: 10 },
            { header: 'Debt', key: 'debt', width: 12 },
            { header: 'Old Debt', key: 'oldDebt', width: 15 },
        ];

        // Set Headers to download the file
        res.setHeader(
            'Content-Type',
            'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'
        )
        res.setHeader('Content-Disposition', `attachment; filename="driver_reports_${safeDate}.xlsx"`);

    // Some environments (or older exceljs versions) may have issues
    // when writing directly to a Node stream/response. Use writeBuffer
    // to get a Buffer and send that as the response body. This avoids
    // "Namespace" or stream-related errors clients might encounter.
    const buffer = await workbook.xlsx.writeBuffer();
    res.setHeader('Content-Length', buffer.length);
    res.write(Buffer.from(buffer));
    res.end();


    } catch (err) {
        console.error(err);
        res.status(500).json({
            success: false,
            message: 'Excel export failed',
            error: err.message
        })
    }
}


