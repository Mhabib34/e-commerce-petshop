<script lang="ts">
	import { goto } from '$app/navigation';
	import { onMount } from 'svelte';

	// Ketika halaman beranda diakses, lakukan redirect otomatis ke halaman admin dashboard
	onMount(() => {
		goto('/admin');
	});
</script>
