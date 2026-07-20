import { api } from '$lib/api/client';

/**
 * Mengambil data statistik dashboard admin (misal: jumlah pendapatan, jumlah order)
 * dengan filter range periode waktu (7 hari atau 30 hari).
 */
export const getDashboardStats = async (range: '7d' | '30d' = '7d') => {
	const { data } = await api.get('/admin/dashboard', {
		params: { period: range }
	});
	return data;
};
