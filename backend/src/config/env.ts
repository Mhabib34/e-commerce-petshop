// Daftar variabel lingkungan wajib (environment variables) yang harus diatur dalam berkas .env
const requiredEnvVars = ["DATABASE_URL", "JWT_SECRET", "PORT"] as const;

// Memvalidasi setiap variabel lingkungan wajib sebelum server berjalan
for (const key of requiredEnvVars) {
  if (!process.env[key]) {
    throw new Error(`Missing required environment variable: ${key}`);
  }
}

// Mengekspor objek konfigurasi env yang aman dan bertipe statik
export const env = {
  DATABASE_URL: process.env["DATABASE_URL"]!,
  JWT_SECRET: process.env["JWT_SECRET"]!,
  PORT: parseInt(process.env["PORT"]!, 10),
  NODE_ENV: process.env["NODE_ENV"] ?? "development",
};