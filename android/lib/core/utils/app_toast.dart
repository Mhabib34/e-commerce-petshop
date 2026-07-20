import 'package:flutter/material.dart';
import 'package:toastification/toastification.dart';

/// [AppToast] adalah kelas utilitas terpusat untuk mempermudah pemanggilan
/// pemberitahuan (toast notifications) dengan gaya modern di seluruh aplikasi.
/// Kelas ini membungkus library `toastification` agar pemanggilan toast seragam.
///
/// Contoh Penggunaan:
/// ```dart
/// AppToast.success(context, 'Berhasil masuk keranjang');
/// AppToast.error(context, 'Gagal masuk akun, coba lagi');
/// ```
class AppToast {
  /// Menampilkan pesan sukses berwarna hijau di bagian atas tengah layar.
  /// Digunakan untuk aksi yang berhasil diselesaikan oleh pengguna (misal: tambah keranjang, login berhasil).
  static void success(
    BuildContext context,
    String message, {
    String title = 'Berhasil',
  }) {
    toastification.show(
      context: context,
      type: ToastificationType.success,
      style: ToastificationStyle.flatColored,
      title: Text(title),
      description: Text(message),
      alignment: Alignment.topCenter,
      autoCloseDuration: const Duration(seconds: 3),
      borderRadius: BorderRadius.circular(14),
      showProgressBar: false,
      closeOnClick: true,
      dragToClose: true,
    );
  }

  /// Menampilkan pesan kesalahan (error) berwarna merah di bagian atas tengah layar.
  /// Digunakan untuk memberi tahu kegagalan sistem atau input (misal: password salah, gagal kirim data).
  static void error(
    BuildContext context,
    String message, {
    String title = 'Gagal',
  }) {
    toastification.show(
      context: context,
      type: ToastificationType.error,
      style: ToastificationStyle.flatColored,
      title: Text(title),
      description: Text(message),
      alignment: Alignment.topCenter,
      autoCloseDuration: const Duration(seconds: 3),
      borderRadius: BorderRadius.circular(14),
      showProgressBar: false,
      closeOnClick: true,
      dragToClose: true,
    );
  }

  /// Menampilkan pesan informasi berwarna biru di bagian atas tengah layar.
  /// Digunakan untuk memberikan petunjuk atau informasi tambahan kepada pengguna.
  static void info(
    BuildContext context,
    String message, {
    String title = 'Info',
  }) {
    toastification.show(
      context: context,
      type: ToastificationType.info,
      style: ToastificationStyle.flatColored,
      title: Text(title),
      description: Text(message),
      alignment: Alignment.topCenter,
      autoCloseDuration: const Duration(seconds: 3),
      borderRadius: BorderRadius.circular(14),
      showProgressBar: false,
      closeOnClick: true,
      dragToClose: true,
    );
  }

  /// Menampilkan pesan peringatan (warning) berwarna kuning/oranye di bagian atas tengah layar.
  /// Digunakan untuk memperingatkan pengguna tentang konsekuensi tindakan tertentu.
  static void warning(
    BuildContext context,
    String message, {
    String title = 'Perhatian',
  }) {
    toastification.show(
      context: context,
      type: ToastificationType.warning,
      style: ToastificationStyle.flatColored,
      title: Text(title),
      description: Text(message),
      alignment: Alignment.topCenter,
      autoCloseDuration: const Duration(seconds: 3),
      borderRadius: BorderRadius.circular(14),
      showProgressBar: false,
      closeOnClick: true,
      dragToClose: true,
    );
  }
}
