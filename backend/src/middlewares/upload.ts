import multer from "multer";
import path from "path";
import fs from "fs";
import type { Request } from "express";
import { ValidationError } from "../errors/ValidationError.ts";

// Tentukan lokasi absolut folder penyimpanan gambar produk yang diunggah
const UPLOAD_DIR = path.resolve("uploads");

// Buat direktori penyimpanan secara otomatis jika belum dibuat sebelumnya
if (!fs.existsSync(UPLOAD_DIR)) {
  fs.mkdirSync(UPLOAD_DIR, { recursive: true });
}

// Konfigurasi media penyimpanan lokal (DiskStorage) Multer
const storage = multer.diskStorage({
  // Tentukan direktori tujuan unggahan
  destination: (_req, _file, cb) => {
    cb(null, UPLOAD_DIR);
  },
  // Buat nama file unik (timestamp + angka acak) untuk mencegah tumpang tindih file bernama sama
  filename: (_req, file, cb) => {
    const ext = path.extname(file.originalname);
    const uniqueName = `${Date.now()}-${Math.round(Math.random() * 1e9)}${ext}`;
    cb(null, uniqueName);
  },
});

// Memfilter jenis tipe file (mimetype) berkas yang diunggah
function fileFilter(
  _req: Request,
  file: Express.Multer.File,
  cb: multer.FileFilterCallback
): void {
  const allowedMimes = ["image/jpeg", "image/png", "image/webp"];
  if (allowedMimes.includes(file.mimetype)) {
    cb(null, true);
  } else {
    // Tolak berkas jika tipenya bukan gambar yang didukung
    cb(new ValidationError("Only JPEG, PNG, and WebP images are allowed"));
  }
}

// Mengonfigurasi middleware Multer untuk diintegrasikan pada router Express
export const upload = multer({
  storage,
  fileFilter,
  limits: { fileSize: 5 * 1024 * 1024 }, // Batasi ukuran berkas maksimal 5 Megabytes (5MB)
});