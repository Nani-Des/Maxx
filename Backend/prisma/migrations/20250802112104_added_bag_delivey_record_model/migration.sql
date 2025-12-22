-- CreateTable
CREATE TABLE "public"."BagDeliveryRecord" (
    "id" TEXT NOT NULL,
    "managerId" INTEGER NOT NULL,
    "quantity" INTEGER NOT NULL,
    "deliveryDate" TIMESTAMP(3) NOT NULL DEFAULT CURRENT_TIMESTAMP,
    "supplier" TEXT,
    "notes" TEXT,

    CONSTRAINT "BagDeliveryRecord_pkey" PRIMARY KEY ("id")
);

-- AddForeignKey
ALTER TABLE "public"."BagDeliveryRecord" ADD CONSTRAINT "BagDeliveryRecord_managerId_fkey" FOREIGN KEY ("managerId") REFERENCES "public"."EmployeeProfile"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
