import { getAdminOrders, type GetOrdersParams } from '$lib/service/order.service';
import { createQuery } from '@tanstack/svelte-query';

/**
 * Hook Query untuk memuat daftar pesanan di panel admin.
 * queryKey menyertakan parameter agar cache diperbarui secara otomatis ketika filter status/halaman berubah.
 */
export const useAdminOrders = (params: () => GetOrdersParams) =>
	createQuery(() => ({
		queryKey: ['admin-orders', params()],
		queryFn: () => getAdminOrders(params())
	}));
