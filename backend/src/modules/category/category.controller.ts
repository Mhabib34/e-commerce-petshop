import type { Request, Response, NextFunction } from "express";
import { z } from "zod";
import { categoryService } from "./category.service.ts";

// Skema validasi pembuatan kategori baru
const createSchema = z.object({
  name: z.string().min(1, "Nama kategori wajib diisi"),
});

// Skema validasi pembaruan kategori (sebagian opsional)
const updateSchema = createSchema.partial();

export const categoryController = {
  // Menangani permintaan mendapatkan seluruh list kategori
  async getAll(req: Request, res: Response, next: NextFunction) {
    try {
      const data = await categoryService.getAll();
      res.json({ success: true, data });
    } catch (err) {
      next(err);
    }
  },

  // Menangani pembuatan kategori produk baru
  async create(req: Request, res: Response, next: NextFunction) {
    try {
      // Validasi body request
      const body = createSchema.parse(req.body);
      // Membuat slug dari nama kategori untuk keindahan format URL
      const slug = body.name.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/(^-|-$)/g, '');
      const data = await categoryService.create({ ...body, slug });
      res.status(201).json({ success: true, data });
    } catch (err) {
      next(err);
    }
  },

  // Menangani pembaruan nama/slug kategori
  async update(req: Request, res: Response, next: NextFunction) {
    try {
      const body = updateSchema.parse(req.body);
      const id = req.params["id"] as string;
      
      const payload: any = { ...body };
      if (body.name) {
        // Regenerasi slug jika nama kategori diubah
        payload.slug = body.name.toLowerCase().replace(/[^a-z0-9]+/g, '-').replace(/(^-|-$)/g, '');
      }

      const data = await categoryService.update(id, payload);
      res.json({ success: true, data });
    } catch (err) {
      next(err);
    }
  },

  // Menangani penghapusan kategori produk
  async delete(req: Request, res: Response, next: NextFunction) {
    try {
      const id = req.params["id"] as string;
      await categoryService.delete(id);
      res.json({ success: true, message: "Category deleted" });
    } catch (err) {
      next(err);
    }
  },
};