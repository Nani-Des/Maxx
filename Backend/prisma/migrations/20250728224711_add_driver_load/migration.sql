/*
  Warnings:

  - You are about to drop the column `additionalLoads` on the `DriverReport` table. All the data in the column will be lost.
  - You are about to drop the column `firstLoadQty` on the `DriverReport` table. All the data in the column will be lost.

*/
-- AlterTable
ALTER TABLE "DriverReport" DROP COLUMN "additionalLoads",
DROP COLUMN "firstLoadQty";

-- CreateTable
CREATE TABLE "DriverLoad" (
    "id" TEXT NOT NULL,
    "driverId" INTEGER NOT NULL,
    "reportId" TEXT NOT NULL,
    "loadTime" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "quantity" INTEGER NOT NULL,
    "isFirstLoad" BOOLEAN NOT NULL DEFAULT false,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "DriverLoad_pkey" PRIMARY KEY ("id")
);

-- AddForeignKey
ALTER TABLE "DriverLoad" ADD CONSTRAINT "DriverLoad_driverId_fkey" FOREIGN KEY ("driverId") REFERENCES "User"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "DriverLoad" ADD CONSTRAINT "DriverLoad_reportId_fkey" FOREIGN KEY ("reportId") REFERENCES "DriverReport"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
