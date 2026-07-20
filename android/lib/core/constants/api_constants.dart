import 'package:dio/dio.dart';

/// Kelas [ApiConstants] menyediakan konfigurasi global untuk komunikasi jaringan,
/// termasuk alamat basis URL server API (baseUrl) dan penyediaan instance [Dio] yang terkonfigurasi.
class ApiConstants {
  /// Alamat base URL server API backend yang digunakan untuk pertukaran data.
  /// - Gunakan IP laptop/lokal (contoh: 192.168.1.x) jika melakukan testing pada HP fisik yang satu jaringan.
  /// - Gunakan 'http://10.0.2.2:xxxx' jika menggunakan Android Emulator bawaan untuk mengakses localhost laptop.
  /// - Di bawah ini menggunakan URL tunneling ngrok untuk kemudahan koneksi.
  static const String baseUrl = 'https://oversolicitous-liliana-unseraphically.ngrok-free.dev/api';

  /// Membuat dan mengembalikan instance [Dio] yang dikonfigurasi secara khusus.
  /// Menambahkan interceptor untuk menyertakan header 'ngrok-skip-browser-warning'
  /// agar permintaan API tidak terblokir oleh halaman warning browser ngrok.
  static Dio getDio() {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          // Menambahkan header khusus ngrok agar request langsung diarahkan ke backend tanpa menampilkan halaman peringatan
          options.headers['ngrok-skip-browser-warning'] = 'true';
          return handler.next(options);
        },
      ),
    );
    return dio;
  }
}
