import type { Request, Response, NextFunction } from "express";
import { z } from "zod";
import { cartService } from "./cart.service.ts";

// Skema validasi penambahan item produk/varian ke keranjang belanja
const addSchema = z.object({
  variantId: z.string().uuid(),
  quantity: z.number().int().positive(),
});

// Skema validasi pembaruan kuantitas item produk/varian di keranjang
const updateSchema = z.object({
  quantity: z.number().int().positive(),
});

export const cartController = {
  // Mengambil daftar isi keranjang belanja user
  async getCart(req: Request, res: Response, next: NextFunction) {
    try {
      const data = await cartService.getCart(req.user!.userId);
      res.json({ success: true, data });
    } catch (err) {
      next(err);
    }
  },

  // Menambahkan item baru (atau menambahkan kuantitas jika varian sudah terdaftar) ke keranjang
  async addItem(req: Request, res: Response, next: NextFunction) {
    try {
      const body = addSchema.parse(req.body);
      const data = await cartService.addItem(req.user!.userId, body);
      res.status(201).json({ success: true, data });
    } catch (err) {
      next(err);
    }
  },

  // Mengubah kuantitas item tertentu di keranjang belanja
  async updateItem(req: Request, res: Response, next: NextFunction) {
    try {
      const itemId = req.params["itemId"] as string;
      const body = updateSchema.parse(req.body);
      const data = await cartService.updateItem(req.user!.userId, itemId, body);
      res.json({ success: true, data });
    } catch (err) {
      next(err);
    }
  },

  // Menghapus item tertentu dari keranjang belanja
  async deleteItem(req: Request, res: Response, next: NextFunction) {
    try {
      const itemId = req.params["itemId"] as string;
      await cartService.deleteItem(req.user!.userId, itemId);
      res.json({ success: true, message: "Item removed from cart" });
    } catch (err) {
      next(err);
    }
  },
};