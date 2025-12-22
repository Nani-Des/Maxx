// Controller for assistant-specific endpoints
import prisma from '../../../config/prisma.js'
import { errorChecking } from '../../utils/errorConsole.js'

// @desc    Get reports assigned to the currently authenticated assistant
// @route   GET /api/assistant/reports
// @access  Assistant (EMPLOYEE) and managers/supervisors for admin views
export const getAssignedReports = async (req, res) => {
  try {
    const user = req.user;

    // Only employees (assistants) or managers/supervisors should call this for their assistant view
    if (!user) return res.status(401).json({ message: 'Unauthorized' });

    // For employees, map token userId -> employeeProfile
    if (user.role === 'EMPLOYEE') {
      if (!user.userId) return res.status(400).json({ message: 'User ID not found in token' });

      const employee = await prisma.employeeProfile.findUnique({ where: { userId: user.userId } });
      if (!employee) return res.status(404).json({ message: 'Employee profile not found' });

      // Find all driver report assignments for this assistant
      const assignments = await prisma.driverReportAssistant.findMany({
        where: { assistantId: employee.id },
        include: {
          driverReport: {
            include: {
              // `driver` is a relation to the User model. Select the fields we need directly on driver.
              driver: { select: { id: true, name: true, email: true } },
              loads: { select: { id: true, quantity: true, loadTime: true } }
            }
          }
        },
        orderBy: { id: 'desc' }
      });

      // Map to a simpler response shape for the UI
      const reports = assignments.map(a => {
        const r = a.driverReport;
        return {
          assignmentId: a.id,
          reportId: r.id,
          reportDate: r.reportDate,
          quantitySold: r.quantitySold,
          amountSold: r.amountSold,
          pricePerBag: r.pricePerBag,
          receivedAmount: r.receivedAmount,
          // additional fields
          giftQty: r.giftQty,
          returnedQty: r.returnedQty,
          wasteQty: r.wasteQty,
          debtAmount: r.debtAmount,
          oldDebtPaid: r.oldDebtPaid,

          approved: r.approved,
          approvalReason: r.approvalReason,
          approvedAt: r.approvedAt,
          driver: r.driver ? { id: r.driver.id, name: r.driver.name, email: r.driver.email } : null,
          loads: r.loads ? r.loads.map(l => ({ id: l.id, quantity: l.quantity, loadTime: l.loadTime })) : [],
        };
      });

      return res.status(200).json({ message: 'Assigned reports fetched', reports });
    }

    // Managers and supervisors may request assignments for their administrative view
    if (user.role === 'MANAGER' || user.role === 'SUPERVISOR') {
      const assignments = await prisma.driverReportAssistant.findMany({
        include: {
          assistant: { include: { user: { select: { id: true, name: true, email: true } } } },
          driverReport: { include: { driver: { include: { user: { select: { id: true, name: true, email: true } } } } } }
        },
        orderBy: { id: 'desc' }
      });

      const reports = assignments.map(a => ({
        assignmentId: a.id,
        reportId: a.driverReport?.id,
        reportDate: a.driverReport?.reportDate,
        approved: a.driverReport?.approved,
        assistant: a.assistant?.user ? { id: a.assistant.user.id, name: a.assistant.user.name, email: a.assistant.user.email } : null,
        driver: a.driverReport?.driver?.user ? { id: a.driverReport.driver.user.id, name: a.driverReport.driver.user.name, email: a.driverReport.driver.user.email } : null
      }));

      return res.status(200).json({ message: 'Assigned reports (admin) fetched', reports });
    }

    return res.status(403).json({ message: 'Access denied' });
  } catch (err) {
    errorChecking(res, err);
  }
}
