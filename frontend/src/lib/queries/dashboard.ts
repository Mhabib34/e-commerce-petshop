import { getDashboardStats } from '$lib/service/dashboard.service';
import { createQuery, keepPreviousData } from '@tanstack/svelte-query';

/**
 * Hook Query untuk mengambil data dashboard admin.
 * queryKey menyertakan parameter `range` agar cache tersegregasi berdasarkan filter periode (7d atau 30d).
 */
export const useDashboardStats = (range: () => '7d' | '30d') =>
	createQuery(() => ({
		queryKey: ['dashboard', range()],
		queryFn: () => getDashboardStats(range()),
		placeholderData: keepPreviousData
	}));
