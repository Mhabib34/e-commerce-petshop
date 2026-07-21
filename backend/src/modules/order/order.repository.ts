import { prisma } from "../../config/prisma.ts";
import type { CreateOrderBody, OrderQuery } from "./order.types.ts";

export const orderRepository = {
  // Mengambil daftar pesanan khusus milik satu user (CUSTOMER)
  async findAllByUser(userId: string, query: OrderQuery) {
    const { status, page = 1, limit = 10 } = query;
    const skip = (page - 1) * limit;

    const where = {
      userId,
      ...(status && { status }),
    };

    const [items, total] = await Promise.all([
      prisma.order.findMany({
        where,
        include: {
          items: {
            include: { variant: { include: { product: true } } },
          },
        },
        orderBy: { createdAt: "desc" },
        skip,
        take: limit,
      }),
      prisma.order.count({ where }),
    ]);

    return { items, total, page, limit };
  },

  // Mengambil data pesanan seluruh pengguna dengan filter opsional status & tanggal (ADMIN)
  async findAll(query: OrderQuery) {
    const { status, date, page = 1, limit = 10 } = query;
    const skip = (page - 1) * limit;

    // Memetakan tanggal (date format YYYY-MM-DD) menjadi range UTC awal hingga akhir hari
    let createdAtFilter = undefined;
    if (date) {
      const start = new Date(date);
      start.setUTCHours(0, 0, 0, 0);
      const end = new Date(date);
      end.setUTCHours(23, 59, 59, 999);
      createdAtFilter = { gte: start, lte: end };
    }

    const where = {
      ...(status && { status }),
      ...(createdAtFilter && { createdAt: createdAtFilter }),
    };

    const [items, total] = await Promise.all([
      prisma.order.findMany({
        where,
        include: {
          user: { select: { id: true, name: true, email: true } },
          items: {
            include: { variant: { include: { product: true } } },
          },
        },
        orderBy: { createdAt: "desc" },
        skip,
        take: limit,
      }),
      prisma.order.count({ where }),
    ]);

    return { items, total, page, limit };
  },

  // Mencari satu transaksi pesanan berdasarkan ID beserta informasi pembeli & item produknya
  async findById(id: string) {
    return prisma.order.findUnique({
      where: { id },
      include: {
        user: { select: { id: true, name: true, email: true } },
        items: {
          include: { variant: { include: { product: true } } },
        },
      },
    });
  },

  // Membuat transaksi pesanan baru
  async create(
    userId: string,
    body: CreateOrderBody,
    totalPrice: number,
    orderItems: { variantId: string; quantity: number; price: number }[]
  ) {
    return prisma.order.create({
      data: {
        userId,
        shippingAddress: body.shippingAddress,
        paymentMethod: body.paymentMethod,
        totalPrice,
        items: {
          create: orderItems,
        },
      },
      include: {
        items: {
          include: { variant: { include: { product: true } } },
        },
      },
    });
  },

  // Memperbarui status pesanan di database
  async updateStatus(id: string, status: "PENDING" | "DIPROSES" | "SELESAI" | "DIBATALKAN") {
    return prisma.order.update({
      where: { id },
      data: { status },
    });
  },
};