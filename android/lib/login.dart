import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/constants/api_constants.dart';
import 'core/utils/app_toast.dart';
import 'register.dart';
import 'main_navigation.dart';

/// Halaman Login untuk autentikasi pengguna masuk ke aplikasi Paw Patrol.
/// File ini mencakup pengaturan skema warna, custom clipper, dan penanganan login ke API.

// ---- Palette warna khusus halaman Login sesuai desain mockup ----
class _LoginColors {
  static const background = Color(0xFFFDF0E6);
  static const shieldOuter = Color(0xFFF5C2B8);
  static const shieldInner = Color(0xFFFFFFFF);
  static const titleText = Color(0xFF201F1F);
  static const subtitleText = Color(0xFF6E6E6E);
  static const fieldFill = Color(0xFFFFFFFF);
  static const fieldHint = Color(0xFFB0AFAF);
  static const iconColor = Color(0xFF9A9A9A);
  static const primaryButton = Color(0xFFF16453);
  static const linkTeal = Color(0xFF17766A);
  static const labelText = Color(0xFF3B3B3B);
}

/// [ShieldClipper] adalah pemotong custom (CustomClipper) yang digunakan untuk membentuk
/// panel belakang gambar anjing/kucing agar menyerupai bentuk perisai (shield).
class ShieldClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    final radius = w * 0.35;
    
    // Menggambar kurva perisai menggunakan bezier path
    final path = Path()
      ..moveTo(0, radius)
      ..quadraticBezierTo(0, 0, radius, 0)
      ..lineTo(w - radius, 0)
      ..quadraticBezierTo(w, 0, w, radius)
      ..lineTo(w, h * 0.55)
      ..quadraticBezierTo(w, h * 0.85, w / 2, h)
      ..quadraticBezierTo(0, h * 0.85, 0, h * 0.55)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  // GlobalKey untuk mengidentifikasi dan memvalidasi Form secara unik
  final _formKey = GlobalKey<FormState>();

  // Controller untuk menangkap input teks dari pengguna
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  // Status visual untuk menyembunyikan/menampilkan password dan indikator loading
  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    // Membebaskan memori controller saat halaman dihancurkan
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  /// Memproses pengiriman data login ke API server.
  Future<void> _handleLogin() async {
    // Validasi input form sebelum memproses request API
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true; // Mengaktifkan indikator loading/loading spinner
      });

      try {
        // Melakukan request POST ke endpoint '/auth/login'
        final dio = ApiConstants.getDio();
        final response = await dio.post(
          '${ApiConstants.baseUrl}/auth/login',
          data: {
            'email': _emailController.text.trim(),
            'password': _passwordController.text,
          },
        );

        if (response.statusCode == 200) {
          final data = response.data['data'];
          final token = data['token'];

          // Menyimpan token JWT ke penyimpanan lokal SharedPreferences untuk persistensi sesi
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('jwt_token', token);

          if (mounted) {
            AppToast.success(context, 'Login berhasil');

            // Mengarahkan pengguna ke halaman navigasi utama dan menghapus riwayat navigasi sebelumnya
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(builder: (context) => const MainNavigation()),
            );
          }
        }
      } on DioException catch (e) {
        // Menangkap error dari pustaka Dio (terkait koneksi atau respons HTTP)
        String errorMessage = 'Gagal login';
        if (e.response != null && e.response?.data != null) {
          errorMessage = e.response?.data['message'] ?? errorMessage;
        }
        if (mounted) {
          AppToast.error(context, errorMessage);
        }
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false; // Mematikan indikator loading
          });
        }
      }
    }
  }

  /// Membuat dekorasi input kustom (InputDecoration) untuk form input agar tampil konsisten.
  InputDecoration _fieldDecoration({
    required String hint,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.poppins(
        color: _LoginColors.fieldHint,
        fontSize: 14,
      ),
      prefixIcon: Icon(icon, color: _LoginColors.iconColor, size: 20),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: _LoginColors.fieldFill,
      contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(
          color: _LoginColors.primaryButton,
          width: 1.4,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _LoginColors.background,
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(
              horizontal: 24.0,
              vertical: 16.0,
            ),
            child: Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 16),

                  // ---- Bagian Ilustrasi Puppy dengan Bentuk Perisai (Shield) ----
                  Center(
                    child: SizedBox(
                      width: 230,
                      height: 260,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          // Ring luar perisai (berwarna pink pastel)
                          ClipPath(
                            clipper: ShieldClipper(),
                            child: Container(
                              width: 230,
                              height: 260,
                              color: _LoginColors.shieldOuter,
                            ),
                          ),
                          // Panel putih bagian dalam dan gambar puppy
                          ClipPath(
                            clipper: ShieldClipper(),
                            child: Container(
                              width: 195,
                              height: 225,
                              color: _LoginColors.shieldInner,
                              padding: const EdgeInsets.all(6),
                              child: ClipPath(
                                clipper: ShieldClipper(),
                                child: Image.asset(
                                  'assets/images/puppy_login.png',
                                  fit: BoxFit.cover,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 28),

                  // ---- Teks Judul dan Subjudul ----
                  Text(
                    'Selamat Datang Kembali!',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 22,
                      fontWeight: FontWeight.w700,
                      color: _LoginColors.titleText,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Masuk untuk lanjut belanja',
                    textAlign: TextAlign.center,
                    style: GoogleFonts.poppins(
                      fontSize: 14,
                      color: _LoginColors.subtitleText,
                    ),
                  ),
                  const SizedBox(height: 28),

                  // ---- Form Input Email ----
                  Text(
                    'Email',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: _LoginColors.labelText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _emailController,
                    keyboardType: TextInputType.emailAddress,
                    style: GoogleFonts.poppins(fontSize: 14),
                    decoration: _fieldDecoration(
                      hint: 'nama@email.com',
                      icon: Icons.email_outlined,
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Silakan masukkan email Anda';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 18),

                  // ---- Form Input Password ----
                  Text(
                    'Password',
                    style: GoogleFonts.poppins(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: _LoginColors.labelText,
                    ),
                  ),
                  const SizedBox(height: 8),
                  TextFormField(
                    controller: _passwordController,
                    obscureText: _obscurePassword,
                    style: GoogleFonts.poppins(fontSize: 14),
                    decoration: _fieldDecoration(
                      hint: 'Masukkan kata sandi',
                      icon: Icons.lock_outline,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                          color: _LoginColors.iconColor,
                          size: 20,
                        ),
                        onPressed: () {
                          // Toggle status sembunyikan/tampilkan password
                          setState(() {
                            _obscurePassword = !_obscurePassword;
                          });
                        },
                      ),
                    ),
                    validator: (value) {
                      if (value == null || value.isEmpty) {
                        return 'Silakan masukkan password Anda';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 28),

                  // ---- Tombol Aksi Masuk (Login Button) ----
                  ElevatedButton(
                    onPressed: _isLoading ? null : _handleLogin,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _LoginColors.primaryButton,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                      elevation: 0,
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                'Masuk',
                                style: GoogleFonts.poppins(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Icon(Icons.arrow_forward, size: 18),
                            ],
                          ),
                  ),
                  const SizedBox(height: 20),

                  // ---- Navigasi ke Halaman Register (Daftar Akun Baru) ----
                  Center(
                    child: RichText(
                      text: TextSpan(
                        style: GoogleFonts.poppins(
                          fontSize: 13,
                          color: _LoginColors.subtitleText,
                        ),
                        children: [
                          const TextSpan(text: 'Belum punya akun? '),
                          WidgetSpan(
                            alignment: PlaceholderAlignment.middle,
                            child: GestureDetector(
                              onTap: () {
                                Navigator.push(
                                  context,
                                  MaterialPageRoute(
                                    builder: (context) => const RegisterPage(),
                                  ),
                                );
                              },
                              child: Text(
                                'Daftar di sini',
                                style: GoogleFonts.poppins(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: _LoginColors.linkTeal,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
