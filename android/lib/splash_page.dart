import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'login.dart';
import 'main_navigation.dart';

/// [SplashPage] adalah halaman sambutan (splash screen) pertama yang muncul
/// saat pengguna membuka aplikasi. Halaman ini berfungsi untuk menampilkan branding
/// sekaligus melakukan pengecekan sesi login pengguna di latar belakang.
class SplashPage extends StatefulWidget {
  const SplashPage({super.key});

  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    // Memulai pengecekan sesi login sesaat setelah widget masuk ke dalam tree
    _checkSession();
  }

  /// Memeriksa apakah pengguna sudah login sebelumnya dengan mendeteksi keberadaan
  /// token JWT di penyimpanan lokal (SharedPreferences).
  Future<void> _checkSession() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('jwt_token');

    // Menahan tampilan splash screen minimal selama 2 detik agar transisi tidak terlalu cepat/berkedip
    await Future.delayed(const Duration(seconds: 2));

    // Memastikan widget masih terpasang di pohon widget (mounted) sebelum melakukan navigasi
    if (!mounted) return;

    if (token != null && token.isNotEmpty) {
      // Jika token JWT ditemukan dan tidak kosong, pengguna langsung diarahkan ke halaman navigasi utama (Dashboard)
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const MainNavigation()),
      );
    } else {
      // Jika token tidak ditemukan, arahkan pengguna ke halaman login untuk autentikasi
      Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginPage()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Background gradasi putih dengan bias samar warna brand yang sangat lembut
          Container(
            width: double.infinity,
            height: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFFFFFFFF), // Putih murni
                  Color(0xFFFFF6F5), // Putih dengan bias tipis oranye brand
                  Color(0xFFFFFBF0), // Putih dengan bias tipis kuning brand
                ],
              ),
            ),
          ),
          // Background pattern watermark tapak kaki hewan yang kreatif
          _buildBackgroundWatermarks(),
          SafeArea(
            child: Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Spacer(flex: 4),
                  // Logo aplikasi utama (App Icon) dengan animasi scale & fade-in
                  _buildAnimatedLogo(),
                  const SizedBox(height: 24),
                  // Nama brand aplikasi Paw Patrol berwarna oranye brand sesuai konsistensi brand
                  _buildAppName(),
                  const SizedBox(height: 16),
                  // Tagline modern dengan wadah lembut
                  _buildTagline(),
                  const Spacer(flex: 3),
                  // Indikator loading oranye melingkar di bawah
                  _buildLoader(),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Membuat pola watermark tapak kaki hewan di latar belakang untuk menambah nilai estetik.
  Widget _buildBackgroundWatermarks() {
    return Stack(
      children: [
        Positioned(
          top: -40,
          left: -40,
          child: Icon(
            Icons.pets,
            size: 200,
            color: const Color(0xFFFF6A55).withValues(alpha: 0.03),
          ),
        ),
        Positioned(
          bottom: -50,
          right: -30,
          child: Icon(
            Icons.pets,
            size: 250,
            color: const Color(0xFFFFB648).withValues(alpha: 0.035),
          ),
        ),
        Positioned(
          top: 220,
          right: -50,
          child: Icon(
            Icons.pets,
            size: 130,
            color: const Color(0xFFFF6A55).withValues(alpha: 0.02),
          ),
        ),
        Positioned(
          bottom: 180,
          left: -40,
          child: Icon(
            Icons.pets,
            size: 160,
            color: const Color(0xFFFFB648).withValues(alpha: 0.02),
          ),
        ),
      ],
    );
  }

  /// Membuat logo utama aplikasi dengan animasi Entrance Scale & Fade-in yang premium.
  Widget _buildAnimatedLogo() {
    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0.0, end: 1.0),
      duration: const Duration(milliseconds: 1200),
      curve: Curves.elasticOut,
      builder: (context, value, child) {
        return Transform.scale(
          scale: value,
          child: Opacity(
            opacity: value.clamp(0.0, 1.0),
            child: Container(
              width: 140,
              height: 140,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(36),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFFFF6A55).withValues(alpha: 0.12),
                    blurRadius: 28,
                    offset: const Offset(0, 14),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(22),
              child: child,
            ),
          ),
        );
      },
      child: Image.asset(
        'assets/images/app_logo.png',
        fit: BoxFit.contain,
        errorBuilder: (context, error, stackTrace) =>
            const Icon(Icons.pets, color: Color(0xFFFF6A55), size: 64),
      ),
    );
  }

  /// Membuat teks nama brand aplikasi "Paw Patrol" berwarna oranye brand.
  Widget _buildAppName() {
    return Text(
      'Paw Patrol',
      style: GoogleFonts.poppins(
        fontSize: 34,
        fontWeight: FontWeight.w800,
        color: const Color(0xFFFF6A55),
        letterSpacing: 0.8,
      ),
    );
  }

  /// Membuat kontainer tagline belanja dengan kontras yang baik di atas putih bias.
  Widget _buildTagline() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 40),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
      decoration: BoxDecoration(
        color: const Color(0xFFFF6A55).withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: const Color(0xFFFF6A55).withValues(alpha: 0.12),
          width: 1,
        ),
      ),
      child: Text(
        'BELANJA KEBUTUHAN HEWAN\nKESAYANGANMU',
        textAlign: TextAlign.center,
        style: GoogleFonts.poppins(
          color: const Color(0xFF4A5568),
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.2,
          height: 1.5,
        ),
      ),
    );
  }

  /// Membuat indikator loading melingkar berwarna oranye brand.
  Widget _buildLoader() {
    return const SizedBox(
      width: 24,
      height: 24,
      child: CircularProgressIndicator(
        strokeWidth: 2.5,
        valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFFF6A55)),
      ),
    );
  }
}
