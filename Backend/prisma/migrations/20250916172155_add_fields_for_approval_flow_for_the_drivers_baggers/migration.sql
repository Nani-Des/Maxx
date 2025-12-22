/*
  Warnings:

  - Added the required column `approvalReason` to the `BaggingRecord` table without a default value. This is not possible if the table is not empty.
  - Added the required column `createdById` to the `BaggingRecord` table without a default value. This is not possible if the table is not empty.
  - Added the required column `approvalReason` to the `DriverReport` table without a default value. This is not possible if the table is not empty.
  - Added the required column `createdById` to the `DriverReport` table without a default value. This is not possible if the table is not empty.

*/
-- AlterTable
ALTER TABLE "public"."BaggingRecord" ADD COLUMN     "approvalReason" TEXT NOT NULL,
ADD COLUMN     "approved" BOOLEAN,
ADD COLUMN     "approvedAt" TIMESTAMP(3),
ADD COLUMN     "createdById" INTEGER NOT NULL;

-- AlterTable
ALTER TABLE "public"."DriverReport" ADD COLUMN     "approvalReason" TEXT NOT NULL,
ADD COLUMN     "approved" BOOLEAN,
ADD COLUMN     "approvedAt" TIMESTAMP(3),
ADD COLUMN     "createdById" INTEGER NOT NULL;

-- AddForeignKey
ALTER TABLE "public"."DriverReport" ADD CONSTRAINT "DriverReport_createdById_fkey" FOREIGN KEY ("createdById") REFERENCES "public"."User"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "public"."BaggingRecord" ADD CONSTRAINT "BaggingRecord_createdById_fkey" FOREIGN KEY ("createdById") REFERENCES "public"."User"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
