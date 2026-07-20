<script lang="ts">
	// Impor style stylesheet global aplikasi
	import './layout.css';

	import { QueryClient, QueryClientProvider } from '@tanstack/svelte-query';

	// Inisialisasi QueryClient untuk manajemen caching server state (TanStack Query)
	const queryClient = new QueryClient();

	// Mengambil children property (slot anak halaman) menggunakan runes Svelte 5
	const { children } = $props();
</script>

<!-- Bungkus seluruh halaman anak dengan QueryClientProvider -->
<QueryClientProvider client={queryClient}>
	{@render children()}
</QueryClientProvider>
