// prisma/seed.js
// A default manager account for the first login into the database
import { PrismaClient } from '@prisma/client';
import bcrypt from 'bcryptjs';

const prisma = new PrismaClient();

async function main() {
  console.log("🌱 Seeding database...");

  // Hash default manager password
  const hashedPassword = await bcrypt.hash("eahene", 10);

  // Create default manager user if not exists
  const manager = await prisma.user.upsert({
    where: { email: "eahene@gmail.com" },
    update: {}, // do nothing if it already exists
    create: {
        name: "Emmanuel Ahene",
        email: "eahene@gmail.com",
        password: hashedPassword,
        role: "MANAGER",
        employeeProfile: {
            create: {
                department: "Manager",
                phone: "0555555555",
            }
        }
    }
  });

  console.log(`✅ Default manager ready: ${manager.email}`);
}

main()
  .catch((e) => {
    console.error("❌ Seeding failed:", e);
    process.exit(1);
  })
  .finally(async () => {
    await prisma.$disconnect();
  });