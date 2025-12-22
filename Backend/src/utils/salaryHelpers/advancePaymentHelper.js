import prisma from '../../../config/prisma.js';

/**
 * Apply payment amount towards outstanding SalaryAdvance records for an employee.
 * Consumes advances in FIFO order (oldest first) by dateIssued.
 * Updates each SalaryAdvance.remainingAmount and cleared flag.
 * Returns the total amount applied.
 *
 * Accepts an optional `db` parameter (prisma client or transaction) to allow running inside a transaction.
 */
export const applyPaymentToAdvances = async (employeeId, amountToApply, db = prisma) => {
  if (!employeeId || !amountToApply || amountToApply <= 0) return 0;

  let remaining = amountToApply;

  // Fetch advances with remaining balance (oldest first)
  const advances = await db.salaryAdvance.findMany({
    where: {
      employeeId,
      remainingAmount: { gt: 0 }
    },
    orderBy: { dateIssued: 'asc' }
  });

  for (const adv of advances) {
    if (remaining <= 0) break;
    const toConsume = Math.min(adv.remainingAmount, remaining);

    // Update this advance
    const newRemaining = adv.remainingAmount - toConsume;
    await db.salaryAdvance.update({
      where: { id: adv.id },
      data: {
        remainingAmount: newRemaining,
        cleared: newRemaining <= 0,
        clearedAt: newRemaining <= 0 ? new Date() : adv.clearedAt
      }
    });

    remaining -= toConsume;
  }

  return amountToApply - remaining; // amount actually applied
};
