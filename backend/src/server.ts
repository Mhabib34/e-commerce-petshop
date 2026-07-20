import { app } from "./app.ts";
import { env } from "./config/env.ts";
import { prisma } from "./config/prisma.ts";

// Fungsi untuk menginisialisasi server dan koneksi database (bootstrapping)
async function bootstrap(): Promise<void> {
  try {
    // Membuka koneksi ke database SQL via Prisma Client
    await prisma.$connect();
    console.log("✅ Database connected");

    // Menjalankan server Express untuk mendengarkan request masuk
    app.listen(env.PORT, "0.0.0.0", () => {
      console.log(`🚀 Server running on port ${env.PORT}`);
    });
  } catch (err) {
    // Tangani jika terjadi error fatal saat start up dan keluar dari proses Node
    console.error("❌ Failed to start server:", err);
    process.exit(1);
  }
}

bootstrap();