import type { Request, Response, NextFunction } from "express";
import { z } from "zod";
import { authService } from "./auth.service.ts";

// Skema validasi input untuk pendaftaran pengguna baru (Register)
const registerSchema = z.object({
  name: z.string().min(1, "Nama wajib diisi"),
  email: z.string().email("Format email tidak valid"),
  password: z.string().min(6, "Password minimal 6 karakter"),
  phone: z.string().optional(),
});

// Skema validasi input untuk masuk sistem (Login)
const loginSchema = z.object({
  email: z.string().email("Format email tidak valid"),
  password: z.string().min(1, "Password wajib diisi"),
});

// Skema validasi input untuk pembaruan profil pengguna
const updateProfileSchema = z.object({
  name: z.string().min(1).optional(),
  phone: z.string().optional(),
  address: z.string().optional(),
});

export const authController = {
  // Menangani proses pendaftaran (register) user
  async register(req: Request, res: Response, next: NextFunction) {
    try {
      // Validasi body request menggunakan skema Zod
      const body = registerSchema.parse(req.body);
      const data = await authService.register(body);
      res.status(201).json({ success: true, data });
    } catch (err) {
      next(err); // Teruskan error ke global error handler
    }
  },

  // Menangani proses autentikasi login user
  async login(req: Request, res: Response, next: NextFunction) {
    try {
      // Validasi input email dan password
      const body = loginSchema.parse(req.body);
      const data = await authService.login(body);
      res.json({ success: true, data });
    } catch (err) {
      next(err);
    }
  },

  // Mengambil informasi data diri pengguna saat ini
  async me(req: Request, res: Response, next: NextFunction) {
    try {
      // req.user dipastikan terisi karena rute ini dilindungi middleware 'authenticate'
      const user = await authService.me(req.user!.userId);
      res.json({ success: true, data: user });
    } catch (err) {
      next(err);
    }
  },

  // Memperbarui informasi data diri pengguna (profil)
  async updateProfile(req: Request, res: Response, next: NextFunction) {
    try {
      // Validasi data profil yang dikirim
      const body = updateProfileSchema.parse(req.body);
      const data = await authService.updateProfile(req.user!.userId, body);
      res.json({ success: true, message: "Profil berhasil diupdate", data });
    } catch (err) {
      next(err);
    }
  },
};