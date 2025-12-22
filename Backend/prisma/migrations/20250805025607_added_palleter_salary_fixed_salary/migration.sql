-- AlterTable
ALTER TABLE "public"."BaggingRecord" ADD COLUMN     "baggerRatePer100" DOUBLE PRECISION NOT NULL DEFAULT 50.0,
ADD COLUMN     "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP;

-- AlterTable
ALTER TABLE "public"."PriceSetting" ADD COLUMN     "palletRatePerUnit" DOUBLE PRECISION NOT NULL DEFAULT 50.0;

-- CreateTable
CREATE TABLE "public"."PalletingRecord" (
    "id" TEXT NOT NULL,
    "palleterId" INTEGER NOT NULL,
    "quantity" INTEGER NOT NULL,
    "date" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "palletRatePerUnit" DOUBLE PRECISION NOT NULL DEFAULT 50.0,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "PalletingRecord_pkey" PRIMARY KEY ("id")
);

-- CreateTable
CREATE TABLE "public"."fixedSalarySetting" (
    "id" TEXT NOT NULL,
    "department" TEXT NOT NULL,
    "amount" DOUBLE PRECISION NOT NULL,
    "createdById" INTEGER NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT "fixedSalarySetting_pkey" PRIMARY KEY ("id")
);

-- AddForeignKey
ALTER TABLE "public"."PalletingRecord" ADD CONSTRAINT "PalletingRecord_palleterId_fkey" FOREIGN KEY ("palleterId") REFERENCES "public"."EmployeeProfile"("id") ON DELETE RESTRICT ON UPDATE CASCADE;

-- AddForeignKey
ALTER TABLE "public"."fixedSalarySetting" ADD CONSTRAINT "fixedSalarySetting_createdById_fkey" FOREIGN KEY ("createdById") REFERENCES "public"."User"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
