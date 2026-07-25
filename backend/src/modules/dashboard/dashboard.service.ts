import { dashboardRepository } from "./dashboard.repository.ts";
import { orderRepository } from "../order/order.repository.ts";
import { ValidationError } from "../../errors/ValidationError.ts";
import type { OrderQuery } from "../order/order.types.ts";

export const dashboardService = {
  // Mengambil ringkasan statistik dashboard
  async getDashboard(period: string) {
    // Tentukan jumlah hari berdasarkan pilihan filter periode ('30d' atau default '7d')
    const days = period === "30d" ? 30 : 7;

    // Tarik data statistik, chart pendapatan, dan daftar pesanan terbaru secara paralel
    const [stats, revenueChart, recentOrders] = await Promise.all([
      dashboardRepository.getStats(days),
      dashboardRepository.getRevenueChart(days),
      dashboardRepository.getRecentOrders(),
    ]);

    return { stats, revenueChart, recentOrders };
  },

  // Mengambil semua daftar transaksi pesanan (untuk tabel pesanan di panel admin)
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

  // Memperbarui status pesanan dari panel admin dashboard
  async updateOrderStatus(
    orderId: string,
    status: "PENDING" | "DIPROSES" | "SELESAI" | "DIBATALKAN"
  ) {
    // Menggunakan impor dinamis (dynamic import) untuk memanggil orderService.
    // Pola ini krusial untuk mencegah terjadinya dependensi sirkular (circular dependency) di Node.js/TypeScript.
    const { orderService } = await import("../order/order.service.ts");
    return orderService.updateStatus(orderId, { status });
  },
};