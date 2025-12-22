-- CreateTable
CREATE TABLE "public"."DriverReportAudit" (
    "id" TEXT NOT NULL,
    "reportId" TEXT NOT NULL,
    "action" TEXT NOT NULL,
    "performedById" INTEGER NOT NULL,
    "reason" TEXT,
    "meta" JSONB,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "DriverReportAudit_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "DriverReportAudit_reportId_idx" ON "public"."DriverReportAudit"("reportId");

-- AddForeignKey
ALTER TABLE "public"."DriverReportAudit" ADD CONSTRAINT "DriverReportAudit_reportId_fkey" FOREIGN KEY ("reportId") REFERENCES "public"."DriverReport"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "public"."DriverReportAudit" ADD CONSTRAINT "DriverReportAudit_performedById_fkey" FOREIGN KEY ("performedById") REFERENCES "public"."User"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
