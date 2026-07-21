import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/constants/api_constants.dart';
import 'core/utils/app_toast.dart';
import 'orders_page.dart';
import 'login.dart';
import 'wishlist_page.dart';

/// Halaman Profil (ProfilePage) untuk menampilkan informasi pengguna saat ini.
/// Halaman ini mendukung:
/// - Memuat informasi detail profil (Nama, Email, dan Alamat) dari backend.
/// - Melakukan perubahan/pembaruan alamat secara langsung (Edit Alamat).
/// - Riwayat navigasi menu pesanan.
/// - Fitur Keluar (Logout) yang membersihkan sesi penyimpanan token JWT.
class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  // Palet warna khusus halaman Profil
  static const _primaryColor = Color(0xFFF16453);
  static const _bgColor = Color(0xFFFDF1E7);

  final Dio _dio = ApiConstants.getDio();
  Map<String, dynamic>? _user; // Menyimpan data user dari API
  bool _isLoading = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _fetchProfile(); // Ambil detail profil saat halaman dibuka
  }

  /// Mengambil token JWT dari SharedPreferences.
  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('jwt_token');
  }

  /// Memuat data profil pengguna saat ini dari API endpoint '/auth/me'.
  Future<void> _fetchProfile() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final token = await _getToken();
      final response = await _dio.get(
        '${ApiConstants.baseUrl}/auth/me',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        setState(() {
          _user = response.data['data'];
          _isLoading = false;
        });
      } else {
        throw Exception(response.data['message'] ?? 'Gagal memuat profil');
      }
    } catch (e) {
      debugPrint("Error fetching profile: $e");
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat profil. Silakan coba lagi.';
      });
    }
  }

  /// Helper dekoratif untuk menampilkan info fitur masa depan.
  void _showComingSoon(String feature) {
    AppToast.info(context, '$feature segera hadir');
  }

  /// Mengirim request pembaruan data alamat pengiriman ke server backend.
  Future<void> _updateAddress(String newAddress) async {
    try {
      final token = await _getToken();
      // Mengirim request PUT ke endpoint '/auth/profile'
      final response = await _dio.put(
        '${ApiConstants.baseUrl}/auth/profile',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
        data: {'address': newAddress},
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        setState(() {
          _user = response.data['data']; // Perbarui profil data lokal dengan respons baru
        });
        if (mounted) {
          AppToast.success(context, 'Alamat berhasil disimpan');
        }
      } else {
        throw Exception(response.data['message'] ?? 'Gagal menyimpan alamat');
      }
    } catch (e) {
      if (mounted) {
        AppToast.error(context, 'Gagal menyimpan alamat: $e');
      }
    }
  }

  /// Menampilkan dialog popup form pengisian/pengeditan alamat lengkap.
  void _showAddressDialog() {
    final TextEditingController addressController = TextEditingController(
      text: _user?['address']?.toString() ?? '',
    );

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Edit Alamat'),
          content: TextField(
            controller: addressController,
            maxLines: 3,
            decoration: const InputDecoration(
              hintText: 'Masukkan alamat lengkap...',
              border: OutlineInputBorder(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Batal'),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _updateAddress(addressController.text.trim());
              },
              style: ElevatedButton.styleFrom(backgroundColor: _primaryColor, foregroundColor: Colors.white),
              child: const Text('Simpan'),
            ),
          ],
        );
      },
    );
  }

  /// Memproses aksi keluar (logout) pengguna.
  /// Menampilkan konfirmasi, menghapus JWT token dari penyimpanan lokal,
  /// dan mengarahkan kembali ke halaman login.
  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Keluar'),
        content: const Text('Apakah kamu yakin ingin keluar?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Keluar', style: TextStyle(color: _primaryColor)),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    // Hapus JWT token dari penyimpanan SharedPreferences
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt_token');

    if (!mounted) return;
    
    // Arahkan kembali ke halaman login dan hapus seluruh tumpukan navigasi dashboard
    Navigator.of(context).pushAndRemoveUntil(
      MaterialPageRoute(builder: (context) => const LoginPage()),
      (route) => false,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      body: SafeArea(
        bottom: false,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _errorMessage.isNotEmpty
            ? Center(child: Text(_errorMessage))
            : _buildContent(),
      ),
    );
  }

  /// Membuat header bar atas halaman profil.
  Widget _buildTopBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
      child: Row(
        children: [
          const Text(
            'Paw Patrol',
            style: TextStyle(
              fontWeight: FontWeight.bold,
              fontSize: 20,
              color: _primaryColor,
            ),
          ),
          const Spacer(),
          IconButton(
            icon: const Icon(Icons.notifications_none, color: Colors.black87),
            onPressed: () => _showComingSoon('Notifikasi'),
          ),
          const SizedBox(width: 4),
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.grey.shade300,
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: const Icon(Icons.person, size: 18, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  /// Membuat item menu baris dengan ikon khusus dan aksi tap navigasi.
  Widget _buildMenuItem({
    required IconData icon,
    required Color iconBg,
    required Color iconColor,
    required String label,
    required VoidCallback onTap,
    bool showDivider = true,
  }) {
    return Column(
      children: [
        InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: iconBg,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, size: 20, color: iconColor),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Text(
                    label,
                    style: const TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
                Icon(Icons.chevron_right, color: Colors.grey.shade400),
              ],
            ),
          ),
        ),
        if (showDivider) Divider(height: 1, color: Colors.grey.shade200),
      ],
    );
  }

  /// Membuat visual utama layout profil (Avatar, informasi info user, card menu list, tombol logout).
  Widget _buildContent() {
    final name = _user?['name']?.toString() ?? '-';
    final email = _user?['email']?.toString() ?? '-';
    final address = _user?['address']?.toString();

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _buildTopBar(),
        const SizedBox(height: 8),

        // Avatar foto profil besar
        Center(
          child: Container(
            width: 110,
            height: 110,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFF3E4D2),
              border: Border.all(color: Colors.white, width: 4),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: const Icon(Icons.person, size: 56, color: Colors.grey),
          ),
        ),
        const SizedBox(height: 16),
        Text(
          name,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
        ),
        const SizedBox(height: 4),
        Text(
          email,
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.grey.shade600, fontSize: 13.5),
        ),
        if (address != null && address.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(
            address,
            textAlign: TextAlign.center,
            style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
          ),
        ],
        const SizedBox(height: 24),

        // Menu card rute navigasi riwayat pesanan dan edit alamat tersimpan
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.03),
                  blurRadius: 10,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              children: [
                _buildMenuItem(
                  icon: Icons.receipt_long_outlined,
                  iconBg: const Color(0xFFFBDCDC),
                  iconColor: const Color(0xFFD9534F),
                  label: 'Riwayat Pesanan',
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const OrdersPage(),
                      ),
                    );
                  },
                ),
                _buildMenuItem(
                  icon: Icons.location_on_outlined,
                  iconBg: const Color(0xFFD3F0E8),
                  iconColor: const Color(0xFF15746A),
                  label: 'Alamat Tersimpan',
                  onTap: _showAddressDialog,
                ),
                _buildMenuItem(
                  icon: Icons.favorite_border_rounded,
                  iconBg: const Color(0xFFFDE8E8),
                  iconColor: const Color(0xFFD9534F),
                  label: 'Wishlist Saya',
                  showDivider: false,
                  onTap: () {
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => const WishlistPage(),
                      ),
                    );
                  },
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 20),

        // Tombol Keluar (Logout)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: OutlinedButton.icon(
            onPressed: _logout,
            icon: const Icon(Icons.logout, color: _primaryColor, size: 18),
            label: const Text(
              'Keluar',
              style: TextStyle(
                color: _primaryColor,
                fontWeight: FontWeight.bold,
              ),
            ),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: _primaryColor),
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),

        const SizedBox(height: 40),
        Center(child: Icon(Icons.pets, color: Colors.grey.shade300, size: 40)),
        const SizedBox(height: 8),
        Center(
          child: Text(
            'HAPPY PETS, HAPPY LIFE',
            style: TextStyle(
              color: Colors.grey.shade400,
              fontSize: 11,
              letterSpacing: 1.2,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 24),
      ],
    );
  }
}
