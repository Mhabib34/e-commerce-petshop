import 'package:flutter/material.dart';
import 'package:toastification/toastification.dart';
import 'splash_page.dart';

/// Titik masuk (entry point) utama untuk menjalankan aplikasi Flutter Paw Patrol.
void main() {
  runApp(const MyApp());
}

/// [MyApp] adalah akar widget (root widget) dari seluruh aplikasi.
/// Widget ini bersifat Stateless karena tidak menyimpan state internal di tingkat root.
class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // [ToastificationWrapper] wajib diletakkan di bagian paling luar pohon widget (above MaterialApp)
    // agar utilitas toast notification (AppToast) dapat dipanggil dan ditampilkan di halaman mana pun.
    return ToastificationWrapper(
      child: MaterialApp(
        title: 'Paw Patrol',
        debugShowCheckedModeBanner: false, // Menghilangkan banner debug di pojok kanan atas UI
        theme: ThemeData(
          // Menentukan tema warna dasar aplikasi menggunakan skema warna dari warna benih (seedColor) orange-coral
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFF16453)),
        ),
        // Halaman awal yang pertama kali dimuat saat aplikasi dibuka adalah SplashPage
        home: const SplashPage(),
      ),
    );
  }
}
