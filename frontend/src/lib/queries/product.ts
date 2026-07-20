import { getProducts, type GetProductsParams } from '$lib/service/product.service';
import { createQuery } from '@tanstack/svelte-query';

/**
 * Hook Query untuk memuat daftar produk.
 * queryKey menyertakan parameter query (pencarian, pagination, kategori) agar memicu pemuatan data ulang secara dinamis.
 */
export const useProducts = (params: () => GetProductsParams) =>
	createQuery(() => ({
		queryKey: ['products', params()],
		queryFn: () => getProducts(params())
	}));
