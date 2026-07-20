import { Router } from "express";
import { authController } from "./auth.controller.ts";
import { authenticate } from "../../middlewares/authenticate.ts";

export const authRoutes = Router();

// Endpoint pendaftaran akun baru
authRoutes.post("/register", authController.register);
// Endpoint masuk aplikasi (login) untuk mendapatkan token JWT
authRoutes.post("/login", authController.login);
// Endpoint mengambil data profile pengguna yang sedang login saat ini (butuh verifikasi token)
authRoutes.get("/me", authenticate, authController.me);
// Endpoint memperbarui informasi profile pengguna saat ini (butuh verifikasi token)
authRoutes.put("/profile", authenticate, authController.updateProfile);