-- AlterTable
ALTER TABLE "public"."BaggingRecord" ALTER COLUMN "approvalReason" DROP NOT NULL;

-- AlterTable
ALTER TABLE "public"."DriverReport" ALTER COLUMN "approvalReason" DROP NOT NULL;
