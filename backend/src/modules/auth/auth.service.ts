import bcrypt from "bcryptjs";
import jwt from "jsonwebtoken";
import { env } from "../../config/env.ts";
import { authRepository } from "./auth.repository.ts";
import { ValidationError } from "../../errors/ValidationError.ts";
import { UnauthorizedError } from "../../errors/UnauthorizedError.ts";
import type { RegisterBody, LoginBody, AuthResponse } from "./auth.types.ts";

export const authService = {
  // Logika bisnis pendaftaran (register) user
  async register(body: RegisterBody): Promise<AuthResponse> {
    // Validasi apakah email yang didaftarkan sudah terpakai
    const existing = await authRepository.findByEmail(body.email);
    if (existing) {
      throw new ValidationError("Email sudah terdaftar");
    }

    // Mengamankan password user menggunakan salt hashing bcrypt
    const hashedPassword = await bcrypt.hash(body.password, 10);
    const user = await authRepository.create({
      ...body,
      password: hashedPassword,
    });

    // Menandatangani token JWT baru yang valid selama 7 hari
    const token = jwt.sign(
      { userId: user.id, role: user.role },
      env.JWT_SECRET,
      { expiresIn: "7d" }
    );

    return { token, user };
  },

  // Logika bisnis masuk sistem (login)
  async login(body: LoginBody): Promise<AuthResponse> {
    // Temukan user berdasarkan alamat email
    const user = await authRepository.findByEmail(body.email);
    if (!user) {
      throw new UnauthorizedError("Username atau password salah");
    }

    // Bandingkan password mentah dengan password terenkripsi di database
    const isMatch = await bcrypt.compare(body.password, user.password);
    if (!isMatch) {
      throw new UnauthorizedError("Username atau password salah");
    }

    // Buat token JWT baru setelah login berhasil
    const token = jwt.sign(
      { userId: user.id, role: user.role },
      env.JWT_SECRET,
      { expiresIn: "7d" }
    );

    return {
      token,
      user: {
        id: user.id,
        name: user.name,
        email: user.email,
        phone: user.phone,
        address: user.address,
        role: user.role,
      },
    };
  },

  // Logika bisnis mengambil profile detail user
  async me(userId: string) {
    const user = await authRepository.findById(userId);
    if (!user) {
      throw new UnauthorizedError("Pengguna tidak ditemukan");
    }
    return user;
  },

  // Logika bisnis memperbarui informasi profil user
  async updateProfile(userId: string, data: { name?: string; phone?: string; address?: string }) {
    const user = await authRepository.findById(userId);
    if (!user) {
      throw new UnauthorizedError("Pengguna tidak ditemukan");
    }
    return authRepository.updateProfile(userId, data);
  },
};