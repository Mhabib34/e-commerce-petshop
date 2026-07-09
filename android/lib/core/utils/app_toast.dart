import 'package:flutter/material.dart';
import 'package:toastification/toastification.dart';

/// Helper terpusat untuk menampilkan toast di seluruh app.
/// Pakai ini menggantikan ScaffoldMessenger.showSnackBar biasa.
///
/// Contoh pakai:
///   AppToast.success(context, 'Berhasil masuk keranjang');
///   AppToast.error(context, 'Gagal mengubah kuantitas');
class AppToast {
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
