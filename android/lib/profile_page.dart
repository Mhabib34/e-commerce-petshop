import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/constants/api_constants.dart';
import 'core/utils/app_toast.dart';
import 'orders_page.dart';
import 'login.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  static const _primaryColor = Color(0xFFF16453);
  static const _bgColor = Color(0xFFFDF1E7);

  final Dio _dio = Dio();
  Map<String, dynamic>? _user;
  bool _isLoading = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _fetchProfile();
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('jwt_token');
  }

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

  void _showComingSoon(String feature) {
    AppToast.info(context, '$feature segera hadir');
  }

  Future<void> _updateAddress(String newAddress) async {
    try {
      final token = await _getToken();
      final response = await _dio.put(
        '${ApiConstants.baseUrl}/auth/profile',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
        data: {'address': newAddress},
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        setState(() {
          _user = response.data['data'];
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

    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('jwt_token');

    if (!mounted) return;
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

  Widget _buildContent() {
    final name = _user?['name']?.toString() ?? '-';
    final email = _user?['email']?.toString() ?? '-';
    final address = _user?['address']?.toString();

    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _buildTopBar(),
        const SizedBox(height: 8),

        // Avatar besar (placeholder, tanpa icon kamera)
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

        // Menu card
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
                  icon: Icons.settings_outlined,
                  iconBg: const Color(0xFFF1EBC9),
                  iconColor: const Color(0xFF8A6D1D),
                  label: 'Pengaturan',
                  onTap: () => _showComingSoon('Pengaturan'),
                ),
                _buildMenuItem(
                  icon: Icons.help_outline,
                  iconBg: const Color(0xFFE7E2DD),
                  iconColor: Colors.grey.shade700,
                  label: 'Bantuan',
                  onTap: () => _showComingSoon('Bantuan'),
                  showDivider: false,
                ),
              ],
            ),
          ),
        ),

        const SizedBox(height: 20),

        // Tombol Keluar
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
