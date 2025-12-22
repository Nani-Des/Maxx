/*
  Warnings:

  - Added the required column `targetRole` to the `ScreeningCode` table without a default value. This is not possible if the table is not empty.

*/
-- AlterTable
ALTER TABLE "public"."ScreeningCode" ADD COLUMN     "targetRole" "public"."Role" NOT NULL;
