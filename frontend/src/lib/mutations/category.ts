import { createCategory, updateCategory, deleteCategory } from '$lib/service/category.service';
import { createMutation, useQueryClient } from '@tanstack/svelte-query';

/**
 * Hook Mutasi untuk membuat kategori baru.
 * Setelah sukses, query ["categories"] di-invalidate agar list kategori ter-refresh otomatis.
 */
export const useCreateCategory = () => {
	const queryClient = useQueryClient();
	return createMutation(() => ({
		mutationFn: createCategory,
		onSuccess: () => {
			queryClient.invalidateQueries({ queryKey: ['categories'] });
		}
	}));
};

/**
 * Hook Mutasi untuk memperbarui data kategori.
 * Setelah sukses, cache ["categories"] dibersihkan untuk memicu reload.
 */
export const useUpdateCategory = () => {
	const queryClient = useQueryClient();
	return createMutation(() => ({
		mutationFn: ({ id, name }: { id: string; name: string }) => updateCategory(id, { name }),
		onSuccess: () => {
			queryClient.invalidateQueries({ queryKey: ['categories'] });
		}
	}));
};

/**
 * Hook Mutasi untuk menghapus kategori.
 * Setelah sukses, query ["categories"] di-invalidate agar UI diperbarui.
 */
export const useDeleteCategory = () => {
	const queryClient = useQueryClient();
	return createMutation(() => ({
		mutationFn: (id: string) => deleteCategory(id),
		onSuccess: () => {
			queryClient.invalidateQueries({ queryKey: ['categories'] });
		}
	}));
};
