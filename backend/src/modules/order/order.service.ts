import { orderRepository } from "./order.repository.ts";
import { cartRepository } from "../cart/cart.repository.ts";
import { prisma } from "../../config/prisma.ts";
import { NotFoundError } from "../../errors/NotFoundError.ts";
import { ValidationError } from "../../errors/ValidationError.ts";
import { ForbiddenError } from "../../errors/ForbiddenError.ts";
import type { CreateOrderBody, DirectCheckoutBody, OrderQuery, UpdateOrderStatusBody } from "./order.types.ts";

// Alur transisi status pesanan yang valid (Finite State Machine sederhana)
const STATUS_FLOW: Record<string, string> = {
  PENDING: "DIPROSES",
  DIPROSES: "SELESAI",
};

export const orderService = {
  // Mengambil daftar pesanan milik pembeli yang bersangkutan
  async getMyOrders(userId: string, query: OrderQuery) {
    const page = Number(query.page ?? 1);
    const limit = Number(query.limit ?? 10);
    const { items, total } = await orderRepository.findAllByUser(userId, {
      ...query,
      page,
      limit,
    });

    const processedItems = [];
    for (const order of items) {
      const processed = await this.checkAndExpireOrder(order);
      processedItems.push(processed);
    }

    return {
      items: processedItems,
      meta: {
        total,
        page,
        limit,
        totalPages: Math.ceil(total / limit),
      },
    };
  },

  // Mengambil detail pesanan tunggal milik user bersangkutan (mencegah akses pesanan user lain)
  async getMyOrderById(userId: string, orderId: string) {
    let order = await orderRepository.findById(orderId);
    if (!order) throw new NotFoundError("Pesanan tidak ditemukan");
    if (order.userId !== userId) throw new ForbiddenError();
    order = await this.checkAndExpireOrder(order);
    if (!order) throw new NotFoundError("Pesanan tidak ditemukan");
    return order;
  },

  /**
   * Checkout dari keranjang.
   * - Jika cartItemIds diberikan → hanya checkout item yang dipilih (selective checkout)
   * - Jika cartItemIds tidak diberikan → checkout semua item di cart (backward compatible)
   */
  async checkout(userId: string, body: CreateOrderBody) {
    const cart = await cartRepository.findCartByUserId(userId);
    if (!cart || cart.items.length === 0) {
      throw new ValidationError("Keranjang belanja kosong");
    }

    // Tentukan item mana yang akan di-checkout
    let selectedItems = cart.items;

    if (body.cartItemIds && body.cartItemIds.length > 0) {
      // Selective checkout: hanya item yang dipilih
      selectedItems = cart.items.filter((item) =>
        body.cartItemIds!.includes(item.id)
      );

      if (selectedItems.length === 0) {
        throw new ValidationError(
          "Item keranjang belanja tidak ditemukan"
        );
      }

      // Pastikan semua cartItemIds valid
      if (selectedItems.length !== body.cartItemIds.length) {
        const foundIds = selectedItems.map((item) => item.id);
        const invalidIds = body.cartItemIds.filter(
          (id) => !foundIds.includes(id)
        );
        throw new ValidationError(
          `Item keranjang tidak valid: ${invalidIds.join(", ")}`
        );
      }
    }

    // Validasi stok semua item yang dipilih
    for (const item of selectedItems) {
      if (item.variant.stock < item.quantity) {
        throw new ValidationError(
          `Stok produk tidak mencukupi untuk varian: ${item.variant.name}`
        );
      }
    }

    // Hitung total harga transaksi (harga produk dasar + harga tambahan varian)
    const totalPrice = selectedItems.reduce((sum, item) => {
      return sum + (Number(item.variant.product.price) + Number(item.variant.price)) * item.quantity;
    }, 0);

    const orderItems = selectedItems.map((item) => ({
      variantId: item.variantId,
      quantity: item.quantity,
      price: Number(item.variant.product.price) + Number(item.variant.price),
    }));

    // Transaksi Atomik (Database Transaction): buat order + kurangi stok + hapus item yang di-checkout dari cart
    // Menjamin integritas data; jika salah satu step gagal, maka seluruh operasi dibatalkan (rollback)
    const order = await prisma.$transaction(async (tx) => {
      // Kurangi stok setiap varian
      for (const item of selectedItems) {
        await tx.productVariant.update({
          where: { id: item.variantId },
          data: { stock: { decrement: item.quantity } },
        });
      }

      // Buat data order
      const newOrder = await tx.order.create({
        data: {
          userId,
          shippingAddress: body.shippingAddress,
          paymentMethod: body.paymentMethod,
          totalPrice,
          items: { create: orderItems },
        },
        include: {
          items: {
            include: { variant: { include: { product: true } } },
          },
        },
      });

      // Hapus item yang berhasil di-checkout dari keranjang belanja user
      const selectedItemIds = selectedItems.map((item) => item.id);
      await tx.cartItem.deleteMany({
        where: {
          id: { in: selectedItemIds },
        },
      });

      return newOrder;
    });

    return order;
  },

  /**
   * Direct checkout — beli langsung dari halaman detail produk tanpa masuk keranjang.
   */
  async directCheckout(userId: string, body: DirectCheckoutBody) {
    // Validasi keberadaan varian produk
    const variant = await prisma.productVariant.findUnique({
      where: { id: body.variantId },
      include: { product: true },
    });

    if (!variant) {
      throw new NotFoundError("Varian produk tidak ditemukan");
    }

    // Validasi kecukupan stok varian
    if (variant.stock < body.quantity) {
      throw new ValidationError(
        `Stok produk tidak mencukupi untuk varian: ${variant.name}`
      );
    }

    const totalPrice = (Number(variant.product.price) + Number(variant.price)) * body.quantity;

    // Transaksi database atomik untuk direct checkout
    const order = await prisma.$transaction(async (tx) => {
      // Kurangi stok varian produk bersangkutan
      await tx.productVariant.update({
        where: { id: body.variantId },
        data: { stock: { decrement: body.quantity } },
      });

      // Buat data pesanan baru
      const newOrder = await tx.order.create({
        data: {
          userId,
          shippingAddress: body.shippingAddress,
          paymentMethod: body.paymentMethod,
          totalPrice,
          items: {
            create: [
              {
                variantId: body.variantId,
                quantity: body.quantity,
                price: Number(variant.product.price) + Number(variant.price),
              },
            ],
          },
        },
        include: {
          items: {
            include: { variant: { include: { product: true } } },
          },
        },
      });

      return newOrder;
    });

    return order;
  },

  // Mengambil seluruh riwayat pesanan (untuk dashboard admin)
  async getAllOrders(query: OrderQuery) {
    const page = Number(query.page ?? 1);
    const limit = Number(query.limit ?? 10);
    const { items, total } = await orderRepository.findAll({
      ...query,
      page,
      limit,
    });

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

  // Memperbarui status pesanan dengan pengecekan transisi alur yang valid (State Flow Validation)
  async updateStatus(orderId: string, body: UpdateOrderStatusBody) {
    const order = await orderRepository.findById(orderId);
    if (!order) throw new NotFoundError("Pesanan tidak ditemukan");

    const expectedNext = STATUS_FLOW[order.status];
    // Pastikan transisi status berurutan (misal: PENDING -> DIPROSES) dan tidak bisa lompat atau mundur
    if (body.status !== expectedNext) {
      throw new ValidationError(
        `Perubahan status tidak valid: ${order.status} → ${body.status}. Seharusnya: ${expectedNext}`
      );
    }

    return orderRepository.updateStatus(orderId, body.status);
  },

  // Memproses pembayaran pesanan oleh customer
  async payOrder(userId: string, orderId: string) {
    let order = await orderRepository.findById(orderId);
    if (!order) throw new NotFoundError("Pesanan tidak ditemukan");
    if (order.userId !== userId) throw new ForbiddenError();
    
    order = await this.checkAndExpireOrder(order);
    if (!order) throw new NotFoundError("Pesanan tidak ditemukan");
    if (order.status !== "PENDING") {
      throw new ValidationError("Pesanan sudah dibayar atau selesai");
    }
    
    if (order.paymentMethod === "COD") {
      throw new ValidationError("Pesanan COD tidak dapat dibayar menggunakan e-wallet");
    }

    return orderRepository.updateStatus(orderId, "DIPROSES");
  },

  // Membatalkan pesanan oleh customer
  async cancelOrder(userId: string, orderId: string) {
    const order = await orderRepository.findById(orderId);
    if (!order) throw new NotFoundError("Pesanan tidak ditemukan");
    if (order.userId !== userId) throw new ForbiddenError();

    if (order.status !== "PENDING") {
      throw new ValidationError("Hanya pesanan PENDING yang dapat dibatalkan");
    }

    // Kembalikan stok untuk setiap item di order secara atomik
    await prisma.$transaction(async (tx) => {
      for (const item of order.items) {
        await tx.productVariant.update({
          where: { id: item.variantId },
          data: { stock: { increment: item.quantity } },
        });
      }

      await tx.order.update({
        where: { id: orderId },
        data: { status: "DIBATALKAN" },
      });
    });

    return orderRepository.findById(orderId);
  },

  // Helper internal untuk membatalkan pesanan secara otomatis (lazy cancellation) jika melebihi 15 menit
  async checkAndExpireOrder(order: any) {
    if (
      order.status === "PENDING" &&
      order.paymentMethod !== "COD" &&
      Date.now() - new Date(order.createdAt).getTime() > 15 * 60 * 1000
    ) {
      // Kembalikan stok untuk setiap item di order secara atomik
      await prisma.$transaction(async (tx) => {
        for (const item of order.items) {
          await tx.productVariant.update({
            where: { id: item.variantId },
            data: { stock: { increment: item.quantity } },
          });
        }

        await tx.order.update({
          where: { id: order.id },
          data: { status: "DIBATALKAN" },
        });
      });

      // Kembalikan objek order terupdate
      const updated = await orderRepository.findById(order.id);
      return updated || order;
    }
    return order;
  },

  // Memperbarui metode pembayaran pesanan oleh customer (jika status masih PENDING)
  async updatePaymentMethod(userId: string, orderId: string, paymentMethod: any) {
    let order = await orderRepository.findById(orderId);
    if (!order) throw new NotFoundError("Pesanan tidak ditemukan");
    if (order.userId !== userId) throw new ForbiddenError();

    order = await this.checkAndExpireOrder(order);
    if (!order) throw new NotFoundError("Pesanan tidak ditemukan");
    if (order.status !== "PENDING") {
      throw new ValidationError("Hanya pesanan PENDING yang dapat diubah metode pembayarannya");
    }

    // Update di database
    await prisma.order.update({
      where: { id: orderId },
      data: { paymentMethod },
    });

    return orderRepository.findById(orderId);
  },
};