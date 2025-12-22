-- AlterTable
ALTER TABLE "public"."SalaryAdvance" ADD COLUMN     "cleared" BOOLEAN NOT NULL DEFAULT false,
ADD COLUMN     "clearedAt" TIMESTAMP(3),
ADD COLUMN     "remainingAmount" DOUBLE PRECISION NOT NULL DEFAULT 0.0;
