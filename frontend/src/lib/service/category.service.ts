import { api } from '$lib/api/client';
import type { CategoryRequest } from '$lib/types/category.type';

/**
 * Mengambil seluruh daftar kategori produk dari backend.
 */
export const getCategories = async () => {
	const { data } = await api.get('/categories');
	return data;
};

/**
 * Membuat kategori produk baru.
 */
export const createCategory = async (payload: CategoryRequest) => {
	const { data } = await api.post('/categories', payload);
	return data;
};

/**
 * Memperbarui nama/detail kategori berdasarkan ID kategori.
 */
export const updateCategory = async (id: string, payload: CategoryRequest) => {
	const { data } = await api.put(`/categories/${id}`, payload);
	return data;
};

/**
 * Menghapus kategori produk berdasarkan ID kategori.
 */
export const deleteCategory = async (id: string) => {
	const { data } = await api.delete(`/categories/${id}`);
	return data;
};
