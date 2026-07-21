import type { Request, Response, NextFunction } from "express";
import { z } from "zod";
import { orderService } from "./order.service.ts";

// Skema validasi pembuatan pesanan baru (dari keranjang belanja)
const createSchema = z.object({
  shippingAddress: z.string().min(1, "Alamat pengiriman wajib diisi"),
  paymentMethod: z.enum(["COD", "DUMMY", "GOPAY", "OVO", "DANA", "SHOPEEPAY"]),
  cartItemIds: z.array(z.string().uuid()).optional(),
});

// Skema validasi beli langsung (direct checkout satu produk)
const directCheckoutSchema = z.object({
  variantId: z.string().uuid(),
  quantity: z.number().int().positive(),
  shippingAddress: z.string().min(1, "Alamat pengiriman wajib diisi"),
  paymentMethod: z.enum(["COD", "DUMMY", "GOPAY", "OVO", "DANA", "SHOPEEPAY"]),
});

// Skema validasi pembaruan status pesanan (oleh admin)
const updateStatusSchema = z.object({
  status: z.enum(["PENDING", "DIPROSES", "SELESAI", "DIBATALKAN"]),
});

export const orderController = {
  // Mengambil daftar pesanan pelanggan yang sedang aktif login
  async getMyOrders(req: Request, res: Response, next: NextFunction) {
    try {
      const { status, page, limit } = req.query as Record<string, string>;
      const { items, meta } = await orderService.getMyOrders(
        req.user!.userId,
        {
          status: status as "PENDING" | "DIPROSES" | "SELESAI" | undefined,
          page: page ? Number(page) : undefined,
          limit: limit ? Number(limit) : undefined,
        }
      );
      res.json({ success: true, data: items, meta });
    } catch (err) {
      next(err);
    }
  },

  // Mengambil informasi satu pesanan berdasarkan ID milik pelanggan bersangkutan
  async getMyOrderById(req: Request, res: Response, next: NextFunction) {
    try {
      const id = req.params["id"] as string;
      const data = await orderService.getMyOrderById(req.user!.userId, id);
      res.json({ success: true, data });
    } catch (err) {
      next(err);
    }
  },

  // Melakukan checkout item yang ada di keranjang belanja
  async checkout(req: Request, res: Response, next: NextFunction) {
    try {
      const body = createSchema.parse(req.body);
      const data = await orderService.checkout(req.user!.userId, body);
      res.status(201).json({ success: true, message: "Pesanan berhasil dibuat", data });
    } catch (err) {
      next(err);
    }
  },

  // Melakukan beli langsung produk tanpa harus melalui keranjang belanja
  async directCheckout(req: Request, res: Response, next: NextFunction) {
    try {
      const body = directCheckoutSchema.parse(req.body);
      const data = await orderService.directCheckout(req.user!.userId, body);
      res.status(201).json({ success: true, message: "Pesanan berhasil dibuat", data });
    } catch (err) {
      next(err);
    }
  },

  // Mengambil data seluruh pesanan (untuk kebutuhan admin/dashboard)
  async getAllOrders(req: Request, res: Response, next: NextFunction) {
    try {
      const { status, page, limit } = req.query as Record<string, string>;
      const { items, meta } = await orderService.getAllOrders({
        status: status as "PENDING" | "DIPROSES" | "SELESAI" | undefined,
        page: page ? Number(page) : undefined,
        limit: limit ? Number(limit) : undefined,
      });
      res.json({ success: true, data: items, meta });
    } catch (err) {
      next(err);
    }
  },

  // Memperbarui status pesanan (misal dari PENDING ke DIPROSES)
  async updateStatus(req: Request, res: Response, next: NextFunction) {
    try {
      const id = req.params["id"] as string;
      const body = updateStatusSchema.parse(req.body);
      const data = await orderService.updateStatus(id, body);
      res.json({ success: true, data });
    } catch (err) {
      next(err);
    }
  },

  // Menangani pembayaran pesanan oleh customer
  async payOrder(req: Request, res: Response, next: NextFunction) {
    try {
      const id = req.params["id"] as string;
      const data = await orderService.payOrder(req.user!.userId, id);
      res.json({ success: true, message: "Pembayaran berhasil", data });
    } catch (err) {
      next(err);
    }
  },

  // Menangani pembatalan pesanan oleh customer
  async cancelOrder(req: Request, res: Response, next: NextFunction) {
    try {
      const id = req.params["id"] as string;
      const data = await orderService.cancelOrder(req.user!.userId, id);
      res.json({ success: true, message: "Pesanan berhasil dibatalkan", data });
    } catch (err) {
      next(err);
    }
  },

  // Menangani perubahan metode pembayaran pesanan oleh customer
  async updatePaymentMethod(req: Request, res: Response, next: NextFunction) {
    try {
      const id = req.params["id"] as string;
      const { paymentMethod } = req.body;
      const data = await orderService.updatePaymentMethod(req.user!.userId, id, paymentMethod);
      res.json({ success: true, message: "Metode pembayaran berhasil diubah", data });
    } catch (err) {
      next(err);
    }
  },
};