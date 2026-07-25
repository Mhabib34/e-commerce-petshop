import { getProducts, type GetProductsParams } from '$lib/service/product.service';
import { createQuery, keepPreviousData } from '@tanstack/svelte-query';

/**
 * Hook Query untuk memuat daftar produk.
 * queryKey menyertakan parameter query (pencarian, pagination, kategori) agar memicu pemuatan data ulang secara dinamis.
 * Signal dari TanStack Query diteruskan ke Axios agar request otomatis dibatalkan saat navigasi cepat.
 */
export const useProducts = (params: () => GetProductsParams) =>
	createQuery(() => ({
		queryKey: ['products', params()],
		queryFn: ({ signal }) => getProducts(params(), signal),
		placeholderData: keepPreviousData
	}));

