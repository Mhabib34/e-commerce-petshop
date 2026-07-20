import axios from 'axios';

// Alamat URL backend API
export const BACKEND_URL = 'http://localhost:3000';

// Membuat instance Axios dengan konfigurasi dasar
export const api = axios.create({
	baseURL: `${BACKEND_URL}/api`,
	withCredentials: true // Izinkan pengiriman cookie lintas origin
});

// Interceptor request untuk menyisipkan JWT token ke header Authorization di setiap request
api.interceptors.request.use((config) => {
	if (typeof window !== 'undefined') {
		// Ambil token dari localStorage di sisi browser/klien
		const token = localStorage.getItem('token');
		if (token) {
			config.headers.Authorization = `Bearer ${token}`;
		}
	}
	return config;
});
