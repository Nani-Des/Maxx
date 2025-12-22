import prisma from '../../../config/prisma.js';

// GET /api/auth/manager/outstanding-advances
// Returns aggregated outstanding advances per employee
export const getOutstandingAdvances = async (req, res) => {
  try {
    if (req.user?.role !== 'MANAGER') {
      return res.status(403).json({ message: 'Only managers can view outstanding advances' });
    }

    const rows = await prisma.salaryAdvance.groupBy({
      by: ['employeeId'],
      where: { remainingAmount: { gt: 0 } },
      _sum: { remainingAmount: true },
      orderBy: { _sum: { remainingAmount: 'desc' } }
    });

    // Attach employee info
    const results = [];
    for (const r of rows) {
      const emp = await prisma.employeeProfile.findUnique({ where: { id: r.employeeId }, include: { user: true } });
      results.push({
        employeeId: r.employeeId,
        remainingAmount: r._sum.remainingAmount || 0,
        employee: emp ? { id: emp.id, userId: emp.userId, name: emp.user?.name, email: emp.user?.email, department: emp.department } : null
      });
    }

    return res.status(200).json({ data: results });
  } catch (err) {
    console.error('Failed to fetch outstanding advances', err);
    return res.status(500).json({ message: 'Server error', error: err.message });
  }
};
