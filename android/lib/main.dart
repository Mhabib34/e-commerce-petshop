import 'package:flutter/material.dart';
import 'package:toastification/toastification.dart';
import 'splash_page.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    // ToastificationWrapper wajib di paling luar supaya AppToast
    // (lihat core/utils/app_toast.dart) bisa dipanggil dari halaman mana pun.
    return ToastificationWrapper(
      child: MaterialApp(
        title: 'Paw Patrol',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFFF16453)),
        ),
        home: const SplashPage(),
      ),
    );
  }
}
