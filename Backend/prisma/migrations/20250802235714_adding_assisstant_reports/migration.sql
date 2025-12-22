-- CreateTable
CREATE TABLE "public"."DriverReportAssistant" (
    "id" TEXT NOT NULL,
    "driverReportId" TEXT NOT NULL,
    "assistantId" INTEGER NOT NULL,

    CONSTRAINT "DriverReportAssistant_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE UNIQUE INDEX "DriverReportAssistant_driverReportId_assistantId_key" ON "public"."DriverReportAssistant"("driverReportId", "assistantId");

-- AddForeignKey
ALTER TABLE "public"."DriverReportAssistant" ADD CONSTRAINT "DriverReportAssistant_driverReportId_fkey" FOREIGN KEY ("driverReportId") REFERENCES "public"."DriverReport"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "public"."DriverReportAssistant" ADD CONSTRAINT "DriverReportAssistant_assistantId_fkey" FOREIGN KEY ("assistantId") REFERENCES "public"."EmployeeProfile"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
