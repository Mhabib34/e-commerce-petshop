import { api } from '$lib/api/client';
import type { OrderStatus } from '$lib/types/order.type';

// Parameter filter untuk mengambil daftar pesanan admin
export type GetOrdersParams = {
	status?: OrderStatus;
	date?: string;
	page?: number;
	limit?: number;
};

/**
 * Mengambil daftar seluruh pesanan pelanggan (khusus halaman admin) dengan dukungan pagination dan filter.
 * Menerima AbortSignal untuk membatalkan request saat navigasi cepat.
 */
export const getAdminOrders = async (params: GetOrdersParams = {}, signal?: AbortSignal) => {
	const { data } = await api.get('/admin/orders', { params, signal });
	return data;
};

/**
 * Memperbarui status pesanan (misal: PENDING -> DIPROSES -> SELESAI) berdasarkan ID pesanan.
 */
export const updateOrderStatus = async (id: string, status: OrderStatus) => {
	const { data } = await api.patch(`/admin/orders/${id}/status`, { status });
	return data;
};
