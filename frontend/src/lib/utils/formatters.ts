/**
 * Memformat nominal angka ke dalam format Rupiah (IDR).
 * Contoh: 15000 -> Rp 15.000
 */
export function formatRupiah(num: number): string {
	return new Intl.NumberFormat('id-ID', {
		style: 'currency',
		currency: 'IDR',
		minimumFractionDigits: 0
	}).format(num);
}

/**
 * Memformat waktu ISO string ke format tanggal Bahasa Indonesia.
 * Opsi includeTime digunakan jika jam & menit juga ingin ditampilkan.
 */
export function formatDate(dateStr: string, includeTime: boolean = false): string {
	const options: Intl.DateTimeFormatOptions = {
		day: '2-digit',
		month: 'short',
		year: 'numeric',
		...(includeTime && { hour: '2-digit', minute: '2-digit' })
	};
	return new Date(dateStr).toLocaleDateString('id-ID', options);
}

/**
 * Memformat waktu ISO string hanya menampilkan jam dan menit.
 */
export function formatTime(dateStr: string): string {
	return new Date(dateStr).toLocaleTimeString('id-ID', {
		hour: '2-digit',
		minute: '2-digit'
	});
}

/**
 * Mengambil inisial huruf pertama dari nama pengguna (maksimal 2 huruf).
 * Contoh: "Muhammad Habib" -> "MH"
 */
export function getInitials(name: string): string {
	if (!name) return '??';
	return name
		.split(' ')
		.map((n) => n[0])
		.join('')
		.substring(0, 2)
		.toUpperCase();
}
