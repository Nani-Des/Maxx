-- CreateTable
CREATE TABLE "public"."BaggingRecordAudit" (
    "id" TEXT NOT NULL,
    "recordId" TEXT NOT NULL,
    "action" TEXT NOT NULL,
    "performedById" INTEGER NOT NULL,
    "reason" TEXT,
    "meta" JSONB,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "BaggingRecordAudit_pkey" PRIMARY KEY ("id")
);

-- CreateIndex
CREATE INDEX "BaggingRecordAudit_recordId_idx" ON "public"."BaggingRecordAudit"("recordId");

-- AddForeignKey
ALTER TABLE "public"."BaggingRecordAudit" ADD CONSTRAINT "BaggingRecordAudit_recordId_fkey" FOREIGN KEY ("recordId") REFERENCES "public"."BaggingRecord"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "public"."BaggingRecordAudit" ADD CONSTRAINT "BaggingRecordAudit_performedById_fkey" FOREIGN KEY ("performedById") REFERENCES "public"."User"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
