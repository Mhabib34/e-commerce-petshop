import { prisma } from "../../config/prisma.ts";

export const dashboardRepository = {
  // Mengambil total pesanan, total produk, total customer, dan total revenue (pendapatan sukses)
  async getStats() {
    const [totalOrders, totalProducts, totalCustomers, revenueResult] =
      await Promise.all([
        prisma.order.count(),
        prisma.product.count(),
        prisma.user.count({ where: { role: "CUSTOMER" } }),
        prisma.order.aggregate({
          _sum: { totalPrice: true },
          where: { status: "SELESAI" }, // Hanya hitung pesanan dengan status SELESAI
        }),
      ]);

    return {
      totalOrders,
      totalProducts,
      totalCustomers,
      totalRevenue: Number(revenueResult._sum.totalPrice ?? 0),
    };
  },

  // Menghitung data chart pendapatan per hari dalam periode N hari terakhir
  async getRevenueChart(days: number) {
    const since = new Date();
    since.setDate(since.getDate() - days);
    since.setHours(0, 0, 0, 0);

    const orders = await prisma.order.findMany({
      where: {
        status: "SELESAI",
        createdAt: { gte: since },
      },
      select: { totalPrice: true, createdAt: true },
      orderBy: { createdAt: "asc" },
    });

    // Petakan ke map dengan format YYYY-MM-DD
    const map: Record<string, number> = {};

    // Inisialisasi peta hari dengan nilai 0 agar tanggal kosong tetap tampil di chart
    for (let i = 0; i < days; i++) {
      const d = new Date();
      d.setDate(d.getDate() - (days - 1 - i));
      const key = d.toISOString().slice(0, 10);
      map[key] = 0;
    }

    // Akumulasikan pendapatan pesanan ke tanggal masing-masing
    for (const order of orders) {
      const key = order.createdAt.toISOString().slice(0, 10);
      if (key in map) {
        map[key] = (map[key] ?? 0) + Number(order.totalPrice);
      }
    }

    // Kembalikan format array [{ date, revenue }] untuk grafik frontend
    return Object.entries(map).map(([date, revenue]) => ({ date, revenue }));
  },

  // Mengambil 5 data pesanan terbaru untuk ditampilkan di feed dashboard
  async getRecentOrders() {
    return prisma.order.findMany({
      take: 5,
      orderBy: { createdAt: "desc" },
      include: {
        user: { select: { id: true, name: true, email: true } },
        items: {
          include: { variant: { include: { product: true } } },
        },
      },
    });
  },
};