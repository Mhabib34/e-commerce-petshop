import { createProduct, updateProduct, deleteProduct } from '$lib/service/product.service';
import { createMutation, useQueryClient } from '@tanstack/svelte-query';

/**
 * Hook Mutasi untuk membuat produk baru.
 * Setelah sukses, query ["products"] di-invalidate agar list produk terbaru dimuat ulang.
 */
export const useCreateProduct = () => {
	const queryClient = useQueryClient();
	return createMutation(() => ({
		mutationFn: (formData: FormData) => createProduct(formData),
		onSuccess: () => {
			queryClient.invalidateQueries({ queryKey: ['products'] });
		}
	}));
};

/**
 * Hook Mutasi untuk mengubah data produk.
 * Setelah sukses, cache ["products"] dibersihkan untuk memperbarui UI.
 */
export const useUpdateProduct = () => {
	const queryClient = useQueryClient();
	return createMutation(() => ({
		mutationFn: ({ id, formData }: { id: string; formData: FormData }) =>
			updateProduct(id, formData),
		onSuccess: () => {
			queryClient.invalidateQueries({ queryKey: ['products'] });
		}
	}));
};

/**
 * Hook Mutasi untuk menghapus produk.
 * Setelah sukses, query ["products"] di-invalidate agar list produk ter-refresh.
 */
export const useDeleteProduct = () => {
	const queryClient = useQueryClient();
	return createMutation(() => ({
		mutationFn: (id: string) => deleteProduct(id),
		onSuccess: () => {
			queryClient.invalidateQueries({ queryKey: ['products'] });
		}
	}));
};
