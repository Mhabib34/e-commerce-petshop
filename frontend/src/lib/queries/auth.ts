import { me } from '$lib/service/auth.service';
import { createQuery } from '@tanstack/svelte-query';

/**
 * Hook Query untuk mengambil data profile user saat ini (session check).
 * Data disimpan dalam cache dengan queryKey ["me"] selama 5 menit.
 */
export const useMe = () =>
	createQuery(() => ({
		queryKey: ['me'],
		queryFn: me,
		retry: false, // Jangan coba ulang jika request gagal (misal: token tidak valid)
		staleTime: 5 * 60 * 1000 // Durasi data dianggap segar (5 menit)
	}));
