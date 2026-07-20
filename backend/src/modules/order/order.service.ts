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

  // Mengambil detail pesanan tunggal milik user bersangkutan (mencegah akses pesanan user lain)
  async getMyOrderById(userId: string, orderId: string) {
    const order = await orderRepository.findById(orderId);
    if (!order) throw new NotFoundError("Order not found");
    if (order.userId !== userId) throw new ForbiddenError();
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
      throw new ValidationError("Cart is empty");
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
          "No matching cart items found for the given cartItemIds"
        );
      }

      // Pastikan semua cartItemIds valid
      if (selectedItems.length !== body.cartItemIds.length) {
        const foundIds = selectedItems.map((item) => item.id);
        const invalidIds = body.cartItemIds.filter(
          (id) => !foundIds.includes(id)
        );
        throw new ValidationError(
          `Invalid cart item IDs: ${invalidIds.join(", ")}`
        );
      }
    }

    // Validasi stok semua item yang dipilih
    for (const item of selectedItems) {
      if (item.variant.stock < item.quantity) {
        throw new ValidationError(
          `Insufficient stock for variant: ${item.variant.name}`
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
      throw new NotFoundError("Product variant not found");
    }

    // Validasi kecukupan stok varian
    if (variant.stock < body.quantity) {
      throw new ValidationError(
        `Insufficient stock for variant: ${variant.name}`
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
    if (!order) throw new NotFoundError("Order not found");

    const expectedNext = STATUS_FLOW[order.status];
    // Pastikan transisi status berurutan (misal: PENDING -> DIPROSES) dan tidak bisa lompat atau mundur
    if (body.status !== expectedNext) {
      throw new ValidationError(
        `Invalid status transition: ${order.status} → ${body.status}. Expected: ${expectedNext}`
      );
    }

    return orderRepository.updateStatus(orderId, body.status);
  },
};