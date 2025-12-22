/*
  Warnings:

  - You are about to drop the column `OutstandingAdvances` on the `SalaryRecord` table. All the data in the column will be lost.

*/
-- AlterTable
ALTER TABLE "public"."SalaryRecord" DROP COLUMN "OutstandingAdvances",
ADD COLUMN     "outstandingAdvances" DOUBLE PRECISION NOT NULL DEFAULT 0.0;
