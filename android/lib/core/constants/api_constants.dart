import 'package:dio/dio.dart';

class ApiConstants {
  // Gunakan IP laptop Anda jika menggunakan HP fisik (contoh: 192.168.1.x)
  // Gunakan 10.0.2.2 jika menggunakan Android Emulator (localhost emulator)
  static const String baseUrl = 'https://oversolicitous-liliana-unseraphically.ngrok-free.dev/api';

  static Dio getDio() {
    final dio = Dio();
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) {
          options.headers['ngrok-skip-browser-warning'] = 'true';
          return handler.next(options);
        },
      ),
    );
    return dio;
  }
}
