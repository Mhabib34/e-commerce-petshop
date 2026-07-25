import { api } from '$lib/api/client';

// Parameter query/filter pencarian dan pagination produk
export type GetProductsParams = {
	search?: string;
	categoryId?: string;
	page?: number;
	limit?: number;
};

/**
 * Mengambil daftar produk dari backend dengan parameter pencarian, kategori, dan pagination.
 * Menerima AbortSignal untuk membatalkan request saat navigasi cepat.
 */
export const getProducts = async (params: GetProductsParams = {}, signal?: AbortSignal) => {
	const { data } = await api.get('/products', { params, signal });
	return data;
};

/**
 * Mengambil detail informasi produk berdasarkan ID produk.
 */
export const getProduct = async (id: string) => {
	const { data } = await api.get(`/products/${id}`);
	return data;
};

/**
 * Membuat data produk baru. Menggunakan FormData karena mendukung unggah berkas gambar produk.
 */
export const createProduct = async (formData: FormData) => {
	const { data } = await api.post('/products', formData, {
		headers: { 'Content-Type': 'multipart/form-data' }
	});
	return data;
};

/**
 * Memperbarui data produk berdasarkan ID produk.
 */
export const updateProduct = async (id: string, formData: FormData) => {
	const { data } = await api.put(`/products/${id}`, formData, {
		headers: { 'Content-Type': 'multipart/form-data' }
	});
	return data;
};

/**
 * Menghapus produk dari database berdasarkan ID produk.
 */
export const deleteProduct = async (id: string) => {
	const { data } = await api.delete(`/products/${id}`);
	return data;
};
