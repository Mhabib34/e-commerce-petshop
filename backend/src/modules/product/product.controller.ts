import type { Request, Response, NextFunction } from "express";
import { z } from "zod";
import { productService } from "./product.service.ts";

// Skema validasi untuk varian produk (ukuran, rasa, kemasan dll)
const variantSchema = z.object({
  id: z.string().uuid().optional(),
  name: z.string().min(1),
  price: z.coerce.number().min(0),
  stock: z.coerce.number().int().min(0),
});

// Skema validasi untuk membuat produk baru
const createSchema = z.object({
  name: z.string().min(1, "Nama produk wajib diisi"),
  description: z.string().optional(),
  price: z.coerce.number().positive("Harga harus lebih besar dari 0"),
  stock: z.coerce.number().int().min(0),
  categoryId: z.string().uuid(),
  // Preprocess: Karena data varian dikirim via FormData, ubah string JSON menjadi array object
  variants: z
    .preprocess(
      (val) => (typeof val === "string" ? JSON.parse(val) : val),
      z.array(variantSchema).optional()
    )
    .optional(),
});

// Skema validasi untuk memperbarui produk
const updateSchema = z.object({
  name: z.string().min(1).optional(),
  description: z.string().optional(),
  price: z.coerce.number().positive().optional(),
  stock: z.coerce.number().int().min(0).optional(),
  categoryId: z.string().uuid().optional(),
  variants: z
    .preprocess(
      (val) => (typeof val === "string" ? JSON.parse(val) : val),
      z.array(variantSchema).optional()
    )
    .optional(),
});

export const productController = {
  // Menampilkan list produk dengan filter pencarian, kategori, dan paginasi
  async getAll(req: Request, res: Response, next: NextFunction) {
    try {
      const { search, categoryId, page, limit } = req.query as Record<string, string>;
      const { items, meta } = await productService.getAll({
        search,
        categoryId,
        page: page ? Number(page) : undefined,
        limit: limit ? Number(limit) : undefined,
      });
      res.json({ success: true, data: items, meta });
    } catch (err) {
      next(err);
    }
  },

  // Mengambil detail produk tunggal berdasarkan ID
  async getById(req: Request, res: Response, next: NextFunction) {
    try {
      const id = req.params["id"] as string;
      const data = await productService.getById(id);
      res.json({ success: true, data });
    } catch (err) {
      next(err);
    }
  },

  // Menangani pembuatan produk baru beserta variannya
  async create(req: Request, res: Response, next: NextFunction) {
    try {
      const body = createSchema.parse(req.body);
      // Simpan path relatif file gambar yang diunggah jika ada
      const imageUrl = req.file
        ? `/uploads/${req.file.filename}`
        : undefined;
      const data = await productService.create(body, imageUrl);
      res.status(201).json({ success: true, data });
    } catch (err) {
      next(err);
    }
  },

  // Menangani pembaruan data produk beserta variannya
  async update(req: Request, res: Response, next: NextFunction) {
    try {
      const id = req.params["id"] as string;
      const body = updateSchema.parse(req.body);
      const imageUrl = req.file
        ? `/uploads/${req.file.filename}`
        : undefined;
      const data = await productService.update(id, body, imageUrl);
      res.json({ success: true, data });
    } catch (err) {
      next(err);
    }
  },

  // Menangani penghapusan produk
  async delete(req: Request, res: Response, next: NextFunction) {
    try {
      const id = req.params["id"] as string;
      await productService.delete(id);
      res.json({ success: true, message: "Product deleted" });
    } catch (err) {
      next(err);
    }
  },
};