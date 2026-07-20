import { prisma } from "../../config/prisma.ts";
import type { CreateCategoryBody, UpdateCategoryBody } from "./category.types.ts";

export const categoryRepository = {
  // Mengambil seluruh list kategori diurutkan dari yang terbaru beserta hitungan total produk
  async findAll() {
    return prisma.category.findMany({
      include: {
        _count: {
          select: { products: true },
        },
      },
      orderBy: { createdAt: "desc" },
    });
  },

  // Mencari kategori berdasarkan ID
  async findById(id: string) {
    return prisma.category.findUnique({ where: { id } });
  },

  // Mencari kategori berdasarkan Slug (pembentuk URL cantik)
  async findBySlug(slug: string) {
    return prisma.category.findUnique({ where: { slug } });
  },

  // Membuat data kategori baru di database
  async create(data: CreateCategoryBody) {
    return prisma.category.create({ data });
  },

  // Memperbarui informasi kategori di database
  async update(id: string, data: UpdateCategoryBody) {
    return prisma.category.update({ where: { id }, data });
  },

  // Menghapus data kategori dari database
  async delete(id: string) {
    return prisma.category.delete({ where: { id } });
  },
};