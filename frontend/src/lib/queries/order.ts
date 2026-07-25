import { getAdminOrders, type GetOrdersParams } from '$lib/service/order.service';
import { createQuery, keepPreviousData } from '@tanstack/svelte-query';

/**
 * Hook Query untuk memuat daftar pesanan di panel admin.
 * queryKey menyertakan parameter agar cache diperbarui secara otomatis ketika filter status/halaman berubah.
 * Signal dari TanStack Query diteruskan ke Axios agar request otomatis dibatalkan saat navigasi cepat.
 */
export const useAdminOrders = (params: () => GetOrdersParams) =>
	createQuery(() => ({
		queryKey: ['admin-orders', params()],
		queryFn: ({ signal }) => getAdminOrders(params(), signal),
		placeholderData: keepPreviousData
	}));

