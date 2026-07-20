import 'package:flutter/material.dart';

/// [SuccessCheckoutPage] adalah halaman konfirmasi yang ditampilkan setelah pengguna
/// berhasil memproses pesanan belanjaannya. Halaman ini menggunakan animasi transisi skala (ScaleTransition)
/// dengan kurva membal (Curves.elasticOut) untuk memunculkan ikon sukses.
class SuccessCheckoutPage extends StatefulWidget {
  const SuccessCheckoutPage({Key? key}) : super(key: key);

  @override
  State<SuccessCheckoutPage> createState() => _SuccessCheckoutPageState();
}

class _SuccessCheckoutPageState extends State<SuccessCheckoutPage>
    with SingleTickerProviderStateMixin {
  // Controller animasi untuk mengatur durasi dan siklus transisi ikon
  late AnimationController _controller;
  // Animasi skala untuk efek melenting (bounce) ikon jejak hewan
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    // 1. Inisialisasi AnimationController dengan durasi 600 milidetik
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    // 2. Terapkan kurva membal (elasticOut) agar muncul efek pop up melenting pada ikon
    _scaleAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.elasticOut,
    );
    // 3. Mulai jalankan animasi maju ke depan
    _controller.forward();
  }

  @override
  void dispose() {
    // Membebaskan controller animasi dari memori agar tidak terjadi memory leak
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF16453), // Background solid oranye khas Paw Patrol
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                // Ikon Jejak Hewan dengan Animasi Skala elasticOut
                ScaleTransition(
                  scale: _scaleAnimation,
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: const BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(
                        Icons.pets,
                        size: 60,
                        color: Color(0xFFF16453),
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 32),
                
                // Teks Ucapan Sukses
                const Text(
                  'Pesanan Berhasil!',
                  style: TextStyle(
                    fontSize: 28,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 16),
                const Text(
                  'Terima kasih telah berbelanja di Paw Patrol.\nPesanan Anda sedang diproses oleh Paw-tner kami.',
                  style: TextStyle(
                    fontSize: 16,
                    color: Colors.white70,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 48),
                
                // Tombol untuk kembali ke beranda utama
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      // Hapus tumpukan navigasi di atasnya dan kembali ke rute paling pertama (MainNavigation)
                      Navigator.popUntil(context, (route) => route.isFirst);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: const Color(0xFFF16453),
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      elevation: 0,
                    ),
                    child: const Text(
                      'Kembali ke Beranda',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
