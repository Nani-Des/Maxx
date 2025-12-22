-- CreateEnum
CREATE TYPE "ExpenseCategory" AS ENUM (
  'Fuel', 
  'Maintenance', 
  'Electricity', 
  'Equipment', 
  'Miscellaneous', 
  'MachineOil', 
  'Others'
);

-- AlterTable
ALTER TABLE "Expense" ALTER COLUMN "category" TYPE "ExpenseCategory" USING (
  CASE "category"
    WHEN 'Fuel' THEN 'Fuel'::"ExpenseCategory"
    WHEN 'Maintenance' THEN 'Maintenance'::"ExpenseCategory"
    WHEN 'Electricity' THEN 'Electricity'::"ExpenseCategory"
    WHEN 'Equipment' THEN 'Equipment'::"ExpenseCategory"
    WHEN 'Miscellaneous' THEN 'Miscellaneous'::"ExpenseCategory"
    WHEN 'Machine Oil' THEN 'MachineOil'::"ExpenseCategory"
    ELSE 'Others'::"ExpenseCategory"
  END
);
