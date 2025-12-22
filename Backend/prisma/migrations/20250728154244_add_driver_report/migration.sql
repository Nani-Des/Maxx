-- CreateTable
CREATE TABLE "DriverReport" (
    "id" TEXT NOT NULL,
    "driverId" INTEGER NOT NULL,
    "reportDate" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "firstLoadQty" INTEGER NOT NULL,
    "additionalLoads" INTEGER NOT NULL DEFAULT 0,
    "quantitySold" INTEGER NOT NULL,
    "giftQty" INTEGER NOT NULL DEFAULT 0,
    "returnedQty" INTEGER NOT NULL DEFAULT 0,
    "wasteQty" INTEGER NOT NULL DEFAULT 0,
    "debtAmount" DOUBLE PRECISION NOT NULL DEFAULT 0.0,
    "oldDebtPaid" DOUBLE PRECISION NOT NULL DEFAULT 0.0,
    "pricePerBag" DOUBLE PRECISION NOT NULL,
    "amountSold" DOUBLE PRECISION NOT NULL,
    "receivedAmount" DOUBLE PRECISION NOT NULL,
    "createdAt" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "updatedAt" TIMESTAMP(3) NOT NULL,

    CONSTRAINT "DriverReport_pkey" PRIMARY KEY ("id")
);

-- AddForeignKey
ALTER TABLE "DriverReport" ADD CONSTRAINT "DriverReport_driverId_fkey" FOREIGN KEY ("driverId") REFERENCES "User"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
