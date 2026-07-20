import { PrismaClient } from "@prisma/client";

// Menggunakan objek global untuk menyimpan instance PrismaClient di runtime Node.js
// Pola ini mencegah inisialisasi berlebih PrismaClient saat fitur Hot Reload aktif di mode development.
const globalForPrisma = globalThis as unknown as { prisma: PrismaClient };

// Membuat instance baru jika belum ada di global scope
export const prisma =
  globalForPrisma.prisma ?? new PrismaClient({ log: ["error"] });

// Simpan ke scope global jika berada di lingkungan non-produksi (development/test)
if (process.env["NODE_ENV"] !== "production") {
  globalForPrisma.prisma = prisma;
}