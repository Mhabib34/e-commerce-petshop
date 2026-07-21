import { productRepository } from "./product.repository.ts";
import { categoryRepository } from "../category/category.repository.ts";
import { NotFoundError } from "../../errors/NotFoundError.ts";
import type { CreateProductBody, UpdateProductBody, ProductQuery } from "./product.types.ts";
import { Prisma } from "@prisma/client";
import { ValidationError } from "../../errors/ValidationError.ts";
import fs from "fs";
import path from "path";

export const productService = {
  // Mengambil data produk ter-paginasi beserta metadata total halaman
  async getAll(query: ProductQuery) {
    const page = Number(query.page ?? 1);
    const limit = Number(query.limit ?? 10);
    const { items, total } = await productRepository.findAll({ ...query, page, limit });

    return {
      items,
      meta: {
        total,
        page,
        limit,
        totalPages: Math.ceil(total / limit),
      },
    };
  },

  // Mengambil satu data produk dan melempar NotFoundError jika tidak ada
  async getById(id: string) {
    const product = await productRepository.findById(id);
    if (!product) throw new NotFoundError("Produk tidak ditemukan");
    return product;
  },

  // Logika bisnis membuat produk baru dengan validasi kategori
  async create(body: CreateProductBody, imageUrl?: string) {
    const category = await categoryRepository.findById(body.categoryId);
    if (!category) throw new NotFoundError("Kategori tidak ditemukan");
    return productRepository.create(body, imageUrl);
  },

  // Logika bisnis memperbarui produk
  async update(id: string, body: UpdateProductBody, imageUrl?: string) {
    const product = await productRepository.findById(id);
    if (!product) throw new NotFoundError("Produk tidak ditemukan");

    if (body.categoryId) {
      const category = await categoryRepository.findById(body.categoryId);
      if (!category) throw new NotFoundError("Kategori tidak ditemukan");
    }

    // Jika mengunggah gambar baru, hapus gambar lama dari filesystem lokal server untuk menghemat ruang
    if (imageUrl && product.imageUrl) {
      const oldPath = path.resolve("uploads", path.basename(product.imageUrl));
      if (fs.existsSync(oldPath)) fs.unlinkSync(oldPath);
    }

    try {
      return await productRepository.update(id, body, imageUrl);
    } catch (error: any) {
      // Tangani error referensi database (Prisma Foreign Key constraint error P2003)
      if (error?.code === 'P2003') {
        throw new ValidationError("Gagal menyimpan: Varian produk yang sudah pernah dipesan tidak dapat dihapus. Solusi: Kembalikan varian yang dihapus, dan ubah stoknya menjadi 0.");
      }
      throw error;
    }
  },

  // Logika bisnis menghapus produk
  async delete(id: string) {
    const product = await productRepository.findById(id);
    if (!product) throw new NotFoundError("Produk tidak ditemukan");

    await productRepository.delete(id);
  },
};