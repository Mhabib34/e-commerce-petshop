import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:dio/dio.dart';
import 'core/constants/api_constants.dart';
import 'core/utils/app_toast.dart';

/// Halaman Registrasi untuk membuat akun pengguna baru di aplikasi Paw Patrol.
/// Halaman ini menyertakan validasi data input (nama, email, telepon, dan password)
/// serta mengirimkan data ke endpoint registrasi API.

// ---- Palette warna khusus halaman Registrasi sesuai tema desain ----
class _RegisterColors {
  static const background = Color(0xFFFDF0E6);
  static const card = Color(0xFFFFFFFF);
  static const fieldFill = Color(0xFFF9EEE1);
  static const brandTitle = Color(0xFFD9503D);
  static const titleText = Color(0xFF201F1F);
  static const subtitleText = Color(0xFF6E6E6E);
  static const fieldHint = Color(0xFFB0AFAF);
  static const iconColor = Color(0xFF3B3B3B);
  static const primaryButton = Color(0xFFF16453);
  static const linkTeal = Color(0xFF17766A);
  static const labelText = Color(0xFF3B3B3B);
  static const pawFaded = Color(0xFFF0D9CE);
}

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  // GlobalKey untuk mengidentifikasi dan memvalidasi Form secara unik
  final _formKey = GlobalKey<FormState>();

  // Controller untuk menangkap teks dari masing-masing field input
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  // Status visual untuk menyembunyikan/menampilkan password dan indikator loading
  bool _obscurePassword = true;
  bool _isLoading = false;

  @override
  void dispose() {
    // Membebaskan memori controller saat halaman dihancurkan
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  /// Memproses registrasi akun baru ke API server.
  Future<void> _handleRegister() async {
    // Memvalidasi seluruh TextFormField di dalam widget Form
    if (_formKey.currentState!.validate()) {
      setState(() {
        _isLoading = true; // Mengaktifkan indikator loading
      });

      try {
        final dio = ApiConstants.getDio();
        // Mengirim request POST berisi data nama, email, password, dan telepon ke endpoint register
        final response = await dio.post(
          '${ApiConstants.baseUrl}/auth/register',
          data: {
            'name': _nameController.text.trim(),
            'email': _emailController.text.trim(),
            'password': _passwordController.text,
            'phone': _phoneController.text.trim(),
          },
        );

        // Jika respons berstatus sukses (200 atau 201 Created)
        if (response.statusCode == 200 || response.statusCode == 201) {
          if (mounted) {
            AppToast.success(context, 'Registrasi berhasil! Silakan masuk.');
            Navigator.pop(context); // Kembali ke halaman Login setelah berhasil daftar
          }
        }
      } on DioException catch (e) {
        // Menangkap error dari backend API atau kendala jaringan
        String errorMessage = 'Gagal mendaftar';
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

  /// Membuat dekorasi input kustom (InputDecoration) untuk form input agar seragam.
  InputDecoration _fieldDecoration({
    required String hint,
    required IconData icon,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: GoogleFonts.poppins(
        color: _RegisterColors.fieldHint,
        fontSize: 13.5,
      ),
      prefixIcon: Icon(icon, color: _RegisterColors.iconColor, size: 20),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: _RegisterColors.fieldFill,
      contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(
          color: _RegisterColors.primaryButton,
          width: 1.4,
        ),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
    );
  }

  /// Membuat label di atas TextFormField.
  Widget _fieldLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text,
        style: GoogleFonts.poppins(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: _RegisterColors.labelText,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _RegisterColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 20.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 8),

                // ---- Bagian Header Brand ----
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.pets, size: 20, color: _RegisterColors.pawFaded),
                    const SizedBox(width: 8),
                    Text(
                      'Paw Patrol',
                      style: GoogleFonts.poppins(
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        color: _RegisterColors.brandTitle,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  'Buat Akun Baru',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: _RegisterColors.titleText,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Bergabunglah dengan komunitas pecinta hewan hari ini',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.poppins(
                    fontSize: 13,
                    color: _RegisterColors.subtitleText,
                  ),
                ),
                const SizedBox(height: 24),

                // ---- Panel Card Berisi Formulir Input ----
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: _RegisterColors.card,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.04),
                        blurRadius: 16,
                        offset: const Offset(0, 6),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Input Nama Lengkap
                      _fieldLabel('Nama Lengkap'),
                      TextFormField(
                        controller: _nameController,
                        style: GoogleFonts.poppins(fontSize: 13.5),
                        decoration: _fieldDecoration(
                          hint: 'Masukkan nama lengkap',
                          icon: Icons.person_outline,
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Silakan masukkan nama Anda';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Input Email dengan validasi format Regex email standar
                      _fieldLabel('Email'),
                      TextFormField(
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        style: GoogleFonts.poppins(fontSize: 13.5),
                        decoration: _fieldDecoration(
                          hint: 'contoh@email.com',
                          icon: Icons.email_outlined,
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Silakan masukkan email Anda';
                          }
                          if (!RegExp(
                            r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$',
                          ).hasMatch(value)) {
                            return 'Format email tidak valid (contoh: a@b.com)';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Input No. Telepon dengan validasi format nomor HP Indonesia
                      _fieldLabel('No. Telepon'),
                      TextFormField(
                        controller: _phoneController,
                        keyboardType: TextInputType.phone,
                        style: GoogleFonts.poppins(fontSize: 13.5),
                        decoration: _fieldDecoration(
                          hint: '0812xxxx',
                          icon: Icons.phone_outlined,
                        ),
                        validator: (value) {
                          if (value == null || value.isEmpty) {
                            return 'Silakan masukkan nomor telepon Anda';
                          }
                          // Validasi nomor HP berawalan '08' dengan panjang total 10-13 karakter
                          if (!RegExp(r'^08[0-9]{8,11}$').hasMatch(value)) {
                            return 'Nomor HP tidak valid (contoh: 08123456789)';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),

                      // Input Password dengan validasi panjang minimal
                      _fieldLabel('Password'),
                      TextFormField(
                        controller: _passwordController,
                        obscureText: _obscurePassword,
                        style: GoogleFonts.poppins(fontSize: 13.5),
                        decoration: _fieldDecoration(
                          hint: 'Min. 8 karakter',
                          icon: Icons.lock_outline,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword
                                  ? Icons.visibility_outlined
                                  : Icons.visibility_off_outlined,
                              color: _RegisterColors.iconColor,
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
                          if (value.length < 8) {
                            return 'Password minimal terdiri dari 8 karakter';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),

                      // ---- Tombol Aksi Daftar (Register Button) ----
                      ElevatedButton(
                        onPressed: _isLoading ? null : _handleRegister,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _RegisterColors.primaryButton,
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
                                    'Daftar',
                                    style: GoogleFonts.poppins(
                                      fontSize: 15,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  const SizedBox(width: 6),
                                  const Icon(Icons.chevron_right, size: 18),
                                ],
                              ),
                      ),
                      const SizedBox(height: 14),

                      // ---- Teks Persetujuan Syarat & Ketentuan ----
                      RichText(
                        textAlign: TextAlign.center,
                        text: TextSpan(
                          style: GoogleFonts.poppins(
                            fontSize: 11.5,
                            color: _RegisterColors.subtitleText,
                          ),
                          children: [
                            const TextSpan(
                              text: 'Dengan mendaftar, Anda menyetujui\n',
                            ),
                            TextSpan(
                              text: 'Syarat & Ketentuan',
                              style: GoogleFonts.poppins(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w600,
                                color: _RegisterColors.linkTeal,
                              ),
                            ),
                            const TextSpan(text: ' kami.'),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // ---- Teks Pilihan Kembali ke Halaman Login ----
                Center(
                  child: RichText(
                    text: TextSpan(
                      style: GoogleFonts.poppins(
                        fontSize: 13,
                        color: _RegisterColors.subtitleText,
                      ),
                      children: [
                        const TextSpan(text: 'Sudah punya akun? '),
                        WidgetSpan(
                          alignment: PlaceholderAlignment.middle,
                          child: GestureDetector(
                            onTap: () => Navigator.pop(context),
                            child: Text(
                              'Masuk',
                              style: GoogleFonts.poppins(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: _RegisterColors.linkTeal,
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
    );
  }
}
