-- CreateEnum
CREATE TYPE "public"."Audience" AS ENUM ('CUSTOMER', 'EMPLOYEE');

-- CreateTable
CREATE TABLE "public"."AudienceOnAnnouncement" (
    "id" SERIAL NOT NULL,
    "announcementId" INTEGER NOT NULL,
    "audience" "public"."Audience" NOT NULL,

    CONSTRAINT "AudienceOnAnnouncement_pkey" PRIMARY KEY ("id")
);

-- AddForeignKey
ALTER TABLE "public"."AudienceOnAnnouncement" ADD CONSTRAINT "AudienceOnAnnouncement_announcementId_fkey" FOREIGN KEY ("announcementId") REFERENCES "public"."Announcement"("id") ON DELETE RESTRICT ON UPDATE CASCADE;
