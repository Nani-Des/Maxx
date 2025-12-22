-- DropForeignKey
ALTER TABLE "public"."BaggingRecord" DROP CONSTRAINT "BaggingRecord_baggerId_fkey";

-- AddForeignKey
ALTER TABLE "public"."BaggingRecord" ADD CONSTRAINT "BaggingRecord_baggerId_fkey" FOREIGN KEY ("baggerId") REFERENCES "public"."User"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
