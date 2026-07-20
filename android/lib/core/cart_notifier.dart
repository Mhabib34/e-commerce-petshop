import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'constants/api_constants.dart';

/// [CartNotifier] adalah kelas Singleton yang menggunakan [ValueNotifier] untuk
/// melacak dan mengumumkan jumlah total item yang ada di keranjang belanja pengguna.
/// Kelas ini digunakan untuk memperbarui lencana (badge) angka pada menu navigasi keranjang secara real-time.
///
/// PENTING: Panggil `CartNotifier.instance.refresh()` setiap kali ada perubahan pada isi keranjang,
/// seperti setelah menambahkan produk (di ProductDetailPage), memperbarui kuantitas, atau menghapus item (di CartPage).
class CartNotifier extends ValueNotifier<int> {
  // Constructor privat untuk mencegah pembuatan instance baru dari luar kelas (pola Singleton)
  CartNotifier._() : super(0);
  
  // Instance tunggal dari CartNotifier yang dapat diakses di seluruh aplikasi
  static final CartNotifier instance = CartNotifier._();

  /// Metode untuk memperbarui jumlah item di keranjang dengan mengambil data terbaru dari server API.
  /// Fungsi ini berjalan secara asinkron.
  Future<void> refresh() async {
    try {
      // 1. Mengambil token autentikasi (JWT) yang tersimpan di penyimpanan lokal SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token');
      
      // Jika token tidak ditemukan (belum login), set nilai jumlah keranjang menjadi 0
      if (token == null) {
        value = 0;
        return;
      }

      // 2. Mengambil instance Dio dan melakukan request GET ke endpoint '/cart'
      final dio = ApiConstants.getDio();
      final response = await dio.get(
        '${ApiConstants.baseUrl}/cart',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      // Jika server berhasil merespons dengan status 200 OK
      if (response.statusCode == 200) {
        // Ekstrak daftar item dari data respons API
        final items = (response.data['data']['items'] as List?) ?? [];
        
        // Hitung total kuantitas seluruh item yang ada di keranjang menggunakan fold
        final total = items.fold<int>(
          0,
          (sum, item) => sum + ((item['quantity'] ?? 0) as int),
        );
        
        // Perbarui value notifier dengan total kuantitas baru
        // Ini akan memicu pembaruan widget pendengar seperti ValueListenableBuilder
        value = total;
      }
    } catch (e) {
      // Cetak pesan error ke konsol debug jika proses gagal
      debugPrint('Gagal memuat jumlah cart: $e');
      // Nilai lama tetap dipertahankan agar UI tidak berkedip menjadi 0 saat terjadi gangguan koneksi sesaat
    }
  }
}
