import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'core/constants/api_constants.dart';
import 'order_detail_page.dart';
import 'payment_page.dart';

/// Halaman Daftar Pesanan (OrdersPage) untuk menampilkan riwayat transaksi belanja milik pengguna.
/// Halaman ini mendukung:
/// - Filter pesanan berdasarkan status transaksi (Semua, Pending, Diproses, Selesai) menggunakan bilah tab.
/// - Pull-to-refresh untuk memuat ulang riwayat pesanan terbaru.
/// - Aksi kontekstual dinamis berdasarkan status order (misal: "Bayar Sekarang" untuk status PENDING).
class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  // Palet warna khusus halaman Daftar Pesanan
  static const _primaryColor = Color(0xFFF16453);
  static const _bgColor = Color(0xFFFDF1E7);

  final Dio _dio = ApiConstants.getDio();
  List<dynamic> _orders = []; // Menyimpan riwayat daftar pesanan dari server
  bool _isLoading = true;
  String _errorMessage = '';

  // Status pesanan yang dipilih untuk filter (null = "Semua" status)
  String? _selectedStatus;

  // Metadata tab penyeleksi status transaksi
  final List<Map<String, String?>> _tabs = const [
    {'label': 'Semua', 'value': null},
    {'label': 'Pending', 'value': 'PENDING'},
    {'label': 'Diproses', 'value': 'DIPROSES'},
    {'label': 'Selesai', 'value': 'SELESAI'},
    {'label': 'Batal', 'value': 'DIBATALKAN'},
  ];

  @override
  void initState() {
    super.initState();
    _fetchOrders(); // Ambil riwayat pesanan saat halaman diinisialisasi
  }

  /// Mengambil token JWT dari SharedPreferences.
  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('jwt_token');
  }

  /// Memuat daftar pesanan dari API dengan parameter query filter status transaksi.
  Future<void> _fetchOrders() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final token = await _getToken();
      final response = await _dio.get(
        '${ApiConstants.baseUrl}/orders',
        queryParameters: {
          if (_selectedStatus != null) 'status': _selectedStatus,
          'page': 1,
          'limit': 50,
        },
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        setState(() {
          _orders = response.data['data'] ?? [];
          _isLoading = false;
        });
      } else {
        throw Exception(response.data['message'] ?? 'Gagal memuat pesanan');
      }
    } catch (e) {
      debugPrint("Error fetching orders: $e");
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat pesanan. Silakan coba lagi.';
      });
    }
  }

  /// Dipanggil saat salah satu tab filter status ditekan.
  void _onTabSelected(String? status) {
    if (_selectedStatus == status) return;
    setState(() {
      _selectedStatus = status; // Update status filter aktif
    });
    _fetchOrders(); // Muat ulang data pesanan berdasarkan filter baru
  }

  /// Membuka halaman Detail Pesanan berdasarkan ID transaksi.
  void _openDetail(String orderId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OrderDetailPage(orderId: orderId),
      ),
    ).then((value) {
      if (value == true) {
        _fetchOrders();
      }
    });
  }

  void _openPayment(dynamic order) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PaymentPage(order: order),
      ),
    ).then((value) {
      if (value == true) {
        _fetchOrders();
      }
    });
  }

  /// Mendapatkan URL gambar produk dari backend.
  String _getImageUrl(String? rawPath) {
    if (rawPath == null || rawPath.isEmpty) return '';
    if (rawPath.startsWith('http://') || rawPath.startsWith('https://')) {
      return rawPath;
    }
    final serverUrl = ApiConstants.baseUrl.replaceAll('/api', '');
    final path = rawPath.startsWith('/') ? rawPath : '/uploads/$rawPath';
    return '$serverUrl$path';
  }

  /// Memformat angka harga ke format Rupiah.
  String _formatRupiah(dynamic value) {
    final parsed = double.tryParse(value.toString()) ?? 0;
    final intValue = parsed.round();
    final str = intValue.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      final remaining = str.length - i;
      if (i > 0 && remaining % 3 == 0) buffer.write('.');
      buffer.write(str[i]);
    }
    return 'Rp ${buffer.toString()}';
  }

  // Nama-nama bulan terjemahan Bahasa Indonesia untuk format tanggal
  static const List<String> _monthsId = [
    'Jan', 'Feb', 'Mar', 'Apr', 'Mei', 'Jun',
    'Jul', 'Agu', 'Sep', 'Okt', 'Nov', 'Des',
  ];

  /// Memformat waktu ISO string dari backend menjadi format waktu Indonesia.
  /// Contoh: "2026-07-20T12:00:00.000Z" menjadi "20 Jul 2026, 19:00"
  String _formatDate(String? isoString) {
    if (isoString == null) return '-';
    try {
      final dt = DateTime.parse(isoString).toLocal();
      final day = dt.day.toString().padLeft(2, '0');
      final month = _monthsId[dt.month - 1];
      final hour = dt.hour.toString().padLeft(2, '0');
      final minute = dt.minute.toString().padLeft(2, '0');
      return '$day $month ${dt.year}, $hour:$minute';
    } catch (e) {
      return '-';
    }
  }

  /// Menentukan warna latar belakang dan teks lencana (badge) status transaksi.
  Map<String, Color> _statusColors(String status) {
    switch (status) {
      case 'PENDING':
        return {'bg': const Color(0xFFF7E4A8), 'fg': const Color(0xFF8A6D1D)};
      case 'DIPROSES':
        return {'bg': const Color(0xFFBCEAE2), 'fg': const Color(0xFF15746A)};
      case 'SELESAI':
        return {'bg': const Color(0xFFC7EAC9), 'fg': const Color(0xFF1F7A32)};
      case 'DIBATALKAN':
        return {'bg': const Color(0xFFFDD8D8), 'fg': const Color(0xFFB71C1C)};
      default:
        return {'bg': Colors.grey.shade300, 'fg': Colors.grey.shade800};
    }
  }

  /// Membuat tombol aksi kontekstual berdasarkan status transaksi saat ini.
  Widget _buildActionButton(dynamic order) {
    final status = order['status']?.toString() ?? '';
    final orderId = order['id']?.toString() ?? '';
    final paymentMethod = order['paymentMethod']?.toString() ?? '';
    final isEWallet = paymentMethod != 'COD';

    switch (status) {
      case 'PENDING':
        if (isEWallet) {
          // Jika pembayaran tertunda dan e-wallet, tampilkan tombol primer untuk membayar
          return ElevatedButton(
            onPressed: () => _openPayment(order),
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryColor,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
            ),
            child: const Text(
              'Bayar Sekarang',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
            ),
          );
        } else {
          // Jika COD, tampilkan tombol detail
          return OutlinedButton(
            onPressed: () => _openDetail(orderId),
            style: OutlinedButton.styleFrom(
              foregroundColor: Colors.black87,
              side: BorderSide(color: Colors.grey.shade400),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(24),
              ),
            ),
            child: const Text(
              'Lihat Detail',
              style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
            ),
          );
        }
      case 'DIPROSES':
        // Jika sedang diproses, tampilkan tombol melacak pesanan
        return OutlinedButton(
          onPressed: () => _openDetail(orderId),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.black87,
            side: BorderSide(color: Colors.grey.shade400),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
          ),
          child: const Text(
            'Lacak Paket',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
          ),
        );
      default:
        // Default tombol lihat detail rincian belanja
        return OutlinedButton(
          onPressed: () => _openDetail(orderId),
          style: OutlinedButton.styleFrom(
            foregroundColor: Colors.black87,
            side: BorderSide(color: Colors.grey.shade400),
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
          ),
          child: const Text(
            'Lihat Detail',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
          ),
        );
    }
  }

  /// Membuat kartu widget baris pesanan tunggal.
  Widget _buildOrderCard(dynamic order) {
    final status = order['status']?.toString() ?? '';
    final colors = _statusColors(status);
    final items = (order['items'] as List?) ?? [];
    final firstItem = items.isNotEmpty ? items.first : null;
    final variant = firstItem?['variant'] ?? {};
    final product = variant['product'] ?? {};
    final imageUrl = _getImageUrl(product['imageUrl']?.toString());
    final orderId = order['id']?.toString() ?? '';

    return GestureDetector(
      onTap: () => _openDetail(orderId),
      child: Container(
        margin: const EdgeInsets.only(bottom: 14),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Gambar produk pertama dari pesanan
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 56,
                    height: 56,
                    color: Colors.grey[200],
                    child: imageUrl.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: imageUrl,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => const Center(
                              child: SizedBox(
                                width: 16,
                                height: 16,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                            errorWidget: (context, url, error) {
                              debugPrint(
                                'Gagal load gambar order: $url ($error)',
                              );
                              return const Icon(
                                Icons.image_not_supported,
                                color: Colors.grey,
                              );
                            },
                          )
                        : const Icon(Icons.image_outlined, color: Colors.grey),
                  ),
                ),
                const SizedBox(width: 12),
                
                // Ringkasan Teks Detail Pesanan
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Waktu pembuatan transaksi terformat
                      Text(
                        _formatDate(order['createdAt']?.toString()),
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 2),
                      // Nama produk pertama
                      Text(
                        product['name']?.toString() ?? 'No Name',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      // Jumlah jenis item belanjaan
                      Text(
                        '${items.length} item${items.length > 1 ? 's' : ''}',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12.5,
                        ),
                      ),
                    ],
                  ),
                ),
                // Lencana/Badge Status Pemesanan
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colors['bg'],
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    status,
                    style: TextStyle(
                      color: colors['fg'],
                      fontWeight: FontWeight.bold,
                      fontSize: 10.5,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1),
            const SizedBox(height: 12),
            
            // Info Total Biaya dan Tombol Aksi di bagian bawah kartu
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'TOTAL PEMBAYARAN',
                      style: TextStyle(
                        color: Colors.grey.shade500,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      _formatRupiah(order['totalPrice']),
                      style: const TextStyle(
                        color: _primaryColor,
                        fontWeight: FontWeight.bold,
                        fontSize: 16,
                      ),
                    ),
                  ],
                ),
                _buildActionButton(order),
              ],
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        backgroundColor: _bgColor,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: _primaryColor),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text(
          'Pesanan Saya',
          style: TextStyle(fontWeight: FontWeight.bold, color: _primaryColor),
        ),
        centerTitle: false,
      ),
      body: Column(
        children: [
          // Horisontal filter tab list bar
          SizedBox(
            height: 44,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _tabs.length,
              separatorBuilder: (context, index) => const SizedBox(width: 8),
              itemBuilder: (context, index) {
                final tab = _tabs[index];
                final isSelected = _selectedStatus == tab['value'];
                return GestureDetector(
                  onTap: () => _onTabSelected(tab['value']),
                  child: Container(
                    alignment: Alignment.center,
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    decoration: BoxDecoration(
                      color: isSelected ? _primaryColor : Colors.white,
                      borderRadius: BorderRadius.circular(24),
                      border: Border.all(
                        color: isSelected
                            ? _primaryColor
                            : Colors.grey.shade300,
                      ),
                    ),
                    child: Text(
                      tab['label']!,
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.grey.shade700,
                        fontWeight: FontWeight.w600,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 12),
          // List item pesanan atau loader
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _errorMessage.isNotEmpty
                ? Center(child: Text(_errorMessage))
                : _orders.isEmpty
                ? const Center(child: Text('Belum ada pesanan'))
                : RefreshIndicator(
                    onRefresh: _fetchOrders,
                    child: ListView.builder(
                      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                      itemCount: _orders.length,
                      itemBuilder: (context, index) =>
                          _buildOrderCard(_orders[index]),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
