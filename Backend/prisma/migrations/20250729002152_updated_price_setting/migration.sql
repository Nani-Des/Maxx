/*
  Warnings:

  - You are about to drop the column `commissionAssistant` on the `PriceSetting` table. All the data in the column will be lost.
  - You are about to drop the column `commissionDriver` on the `PriceSetting` table. All the data in the column will be lost.
  - Added the required column `commissionPerBag` to the `PriceSetting` table without a default value. This is not possible if the table is not empty.

*/
-- AlterTable
ALTER TABLE "PriceSetting" DROP COLUMN "commissionAssistant",
DROP COLUMN "commissionDriver",
ADD COLUMN     "assistantShare" DOUBLE PRECISION NOT NULL DEFAULT 0.25,
ADD COLUMN     "baggerRatePer100" DOUBLE PRECISION NOT NULL DEFAULT 50,
ADD COLUMN     "commissionPerBag" DOUBLE PRECISION NOT NULL,
ADD COLUMN     "driverShare" DOUBLE PRECISION NOT NULL DEFAULT 0.5;
