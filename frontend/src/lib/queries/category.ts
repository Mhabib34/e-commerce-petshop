import { getCategories } from '$lib/service/category.service';
import { createQuery } from '@tanstack/svelte-query';

/**
 * Hook Query untuk memuat daftar kategori produk.
 * Hasilnya dicache dengan queryKey ["categories"].
 */
export const useCategories = () =>
	createQuery(() => ({
		queryKey: ['categories'],
		queryFn: getCategories
	}));
