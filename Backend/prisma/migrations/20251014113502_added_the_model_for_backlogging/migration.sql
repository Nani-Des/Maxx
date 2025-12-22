-- CreateEnum
CREATE TYPE "public"."BacklogStatus" AS ENUM ('PENDING', 'GRANTED', 'REJECTED', 'EXPIRED');

-- CreateEnum
CREATE TYPE "public"."BacklogReportType" AS ENUM ('DRIVER', 'BAGGER');

-- AlterTable
ALTER TABLE "public"."BaggingRecord" ADD COLUMN     "backlogRequestId" INTEGER,
ADD COLUMN     "backloggedAt" TIMESTAMP(3),
ADD COLUMN     "isBacklogged" BOOLEAN NOT NULL DEFAULT false;

-- AlterTable
ALTER TABLE "public"."DriverReport" ADD COLUMN     "backlogRequestId" INTEGER,
ADD COLUMN     "backloggedAt" TIMESTAMP(3),
ADD COLUMN     "isBacklogged" BOOLEAN NOT NULL DEFAULT false;

-- CreateTable
CREATE TABLE "public"."BacklogRequest" (
    "id" SERIAL NOT NULL,
    "supervisorId" INTEGER NOT NULL,
    "reportType" "public"."BacklogReportType" NOT NULL,
    "startDate" TIMESTAMP(3) NOT NULL,
    "endDate" TIMESTAMP(3) NOT NULL,
    "requestedAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "status" "public"."BacklogStatus" NOT NULL DEFAULT 'PENDING',
    "managerId" INTEGER,
    "grantedAt" TIMESTAMP(3),
    "durationHours" INTEGER,
    "expiresAt" TIMESTAMP(3),
    "maxReports" INTEGER,
    "note" TEXT,
    "reason" TEXT,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "BacklogRequest_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "BacklogRequest_supervisorId_idx" ON "public"."BacklogRequest"("supervisorId");

-- CreateIndex
CREATE INDEX "BacklogRequest_managerId_idx" ON "public"."BacklogRequest"("managerId");

-- AddForeignKey
ALTER TABLE "public"."DriverReport" ADD CONSTRAINT "DriverReport_backlogRequestId_fkey" FOREIGN KEY ("backlogRequestId") REFERENCES "public"."BacklogRequest"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "public"."BaggingRecord" ADD CONSTRAINT "BaggingRecord_backlogRequestId_fkey" FOREIGN KEY ("backlogRequestId") REFERENCES "public"."BacklogRequest"("id") ON DELETE SET NULL ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "public"."BacklogRequest" ADD CONSTRAINT "BacklogRequest_supervisorId_fkey" FOREIGN KEY ("supervisorId") REFERENCES "public"."User"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "public"."BacklogRequest" ADD CONSTRAINT "BacklogRequest_managerId_fkey" FOREIGN KEY ("managerId") REFERENCES "public"."User"("id") ON DELETE SET NULL ON UPDATE CASCADE;
