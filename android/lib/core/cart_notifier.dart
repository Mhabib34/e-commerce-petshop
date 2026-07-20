import 'package:flutter/foundation.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'constants/api_constants.dart';

/// Singleton yang menyimpan jumlah item di keranjang (untuk badge nav).
///
/// PENTING: panggil `CartNotifier.instance.refresh()` setiap kali isi
/// keranjang berubah — setelah add to cart (di ProductDetailPage), setelah
/// update quantity atau hapus item (di CartPage) — supaya badge selalu akurat.
class CartNotifier extends ValueNotifier<int> {
  CartNotifier._() : super(0);
  static final CartNotifier instance = CartNotifier._();

  Future<void> refresh() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final token = prefs.getString('jwt_token');
      if (token == null) {
        value = 0;
        return;
      }

      final dio = ApiConstants.getDio();
      final response = await dio.get(
        '${ApiConstants.baseUrl}/cart',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      if (response.statusCode == 200) {
        final items = (response.data['data']['items'] as List?) ?? [];
        final total = items.fold<int>(
          0,
          (sum, item) => sum + ((item['quantity'] ?? 0) as int),
        );
        value = total;
      }
    } catch (e) {
      debugPrint('Gagal memuat jumlah cart: $e');
      // Biarkan value lama, jangan reset ke 0 kalau cuma gagal jaringan sesaat
    }
  }
}
