import { api } from '$lib/api/client';
import type { LoginUser, RegisterUser } from '$lib/types/user.type';

/**
 * Melakukan registrasi pengguna baru ke backend.
 */
export const register = async (data: RegisterUser) => {
	const response = await api.post('/auth/register', data);
	return response.data;
};

/**
 * Mengirimkan data kredensial login (email & password) ke backend.
 */
export const login = async (data: LoginUser) => {
	const response = await api.post('/auth/login', data);
	return response.data;
};

/**
 * Mengambil detail informasi profil pengguna yang sedang login berdasarkan JWT token.
 */
export const me = async () => {
	// Hanya lakukan request jika token JWT tersimpan di browser
	if (typeof window !== 'undefined' && !localStorage.getItem('token')) {
		throw new Error('No token');
	}
	const { data } = await api.get('/auth/me');
	return data;
};
