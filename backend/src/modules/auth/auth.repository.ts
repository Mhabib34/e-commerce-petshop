import { prisma } from "../../config/prisma.ts";
import type { RegisterBody } from "./auth.types.ts";

export const authRepository = {
  // Mencari satu data pengguna berdasarkan email uniknya
  async findByEmail(email: string) {
    return prisma.user.findUnique({ where: { email } });
  },

  // Mencari pengguna berdasarkan ID dengan proyeksi field terpilih (tanpa menyertakan password)
  async findById(id: string) {
    return prisma.user.findUnique({
      where: { id },
      select: { id: true, name: true, email: true, phone: true, address: true, role: true },
    });
  },

  // Menyimpan record data user baru ke tabel database
  async create(data: RegisterBody & { password: string }) {
    return prisma.user.create({
      data: {
        name: data.name,
        email: data.email,
        password: data.password,
        phone: data.phone ?? null,
      },
      // Kembalikan data user terpilih tanpa password
      select: { id: true, name: true, email: true, phone: true, address: true, role: true },
    });
  },

  // Memperbarui field profil pengguna terpilih di database
  async updateProfile(id: string, data: { name?: string; phone?: string; address?: string }) {
    return prisma.user.update({
      where: { id },
      data,
      select: { id: true, name: true, email: true, phone: true, address: true, role: true },
    });
  },
};