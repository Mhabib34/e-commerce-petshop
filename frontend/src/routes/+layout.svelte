<script lang="ts">
	// Impor style stylesheet global aplikasi
	import './layout.css';

	import { QueryClient, QueryClientProvider } from '@tanstack/svelte-query';
	import axios from 'axios';

	// Inisialisasi QueryClient untuk manajemen caching server state (TanStack Query)
	// staleTime mencegah refetch berlebihan saat navigasi cepat antar halaman,
	// sehingga data yang sudah ada di cache tetap ditampilkan tanpa harus menunggu fetch baru.
	const queryClient = new QueryClient({
		defaultOptions: {
			queries: {
				staleTime: 30 * 1000, // Data dianggap segar selama 30 detik
				refetchOnWindowFocus: false, // Jangan refetch saat window kembali fokus
				// Jangan retry jika request dibatalkan (navigasi cepat)
				retry: (failureCount, error) => {
					if (axios.isCancel(error)) return false;
					return failureCount < 1;
				}
			}
		}
	});

	// Mengambil children property (slot anak halaman) menggunakan runes Svelte 5
	const { children } = $props();
</script>

<!-- Bungkus seluruh halaman anak dengan QueryClientProvider -->
<QueryClientProvider client={queryClient}>
	{@render children()}
</QueryClientProvider>
