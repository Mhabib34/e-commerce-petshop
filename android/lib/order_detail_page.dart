import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'core/constants/api_constants.dart';
import 'core/utils/app_toast.dart';
import 'payment_page.dart';

/// Halaman Detail Pesanan (OrderDetailPage) untuk menampilkan rincian dari suatu transaksi belanja tertentu.
/// Halaman ini menampilkan:
/// - Status transaksi saat ini (Pending, Diproses, Selesai) secara visual menonjol.
/// - Rincian daftar item produk beserta varian, kuantitas, dan harga masing-masing.
/// - Informasi alamat pengiriman dan metode pembayaran yang dipilih.
/// - Ringkasan biaya lengkap (Subtotal produk, Biaya Pengiriman, Diskon Voucher, dan Total Bayar).
class OrderDetailPage extends StatefulWidget {
  final String orderId;

  const OrderDetailPage({super.key, required this.orderId});

  @override
  State<OrderDetailPage> createState() => _OrderDetailPageState();
}

class _OrderDetailPageState extends State<OrderDetailPage> {
  // Palet warna khusus halaman Detail Pesanan
  static const _primaryColor = Color(0xFFF16453);
  static const _bgColor = Color(0xFFFDF1E7);
  static const _discountColor = Color(0xFF1F8A5E);

  final Dio _dio = ApiConstants.getDio();
  Map<String, dynamic>? _order; // Menyimpan objek data detail transaksi dari server
  bool _isLoading = true;
  String _errorMessage = '';
  bool _isPaymentSuccess = false;

  @override
  void initState() {
    super.initState();
    _fetchOrderDetail(); // Muat data detail pesanan saat halaman diinisialisasi
  }

  /// Mengambil token JWT dari SharedPreferences.
  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('jwt_token');
  }

  /// Memuat detail rincian transaksi berdasarkan ID pesanan dari API.
  Future<void> _fetchOrderDetail() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final token = await _getToken();
      final response = await _dio.get(
        '${ApiConstants.baseUrl}/orders/${widget.orderId}',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        setState(() {
          _order = response.data['data'];
          _isLoading = false;
        });
      } else {
        throw Exception(
          response.data['message'] ?? 'Gagal memuat detail pesanan',
        );
      }
    } catch (e) {
      debugPrint("Error fetching order detail: $e");
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat detail pesanan. Silakan coba lagi.';
      });
    }
  }

  /// Mendapatkan URL lengkap gambar produk dari backend.
  String _getImageUrl(String? rawPath) {
    if (rawPath == null || rawPath.isEmpty) return '';
    if (rawPath.startsWith('http://') || rawPath.startsWith('https://')) {
      return rawPath;
    }
    final serverUrl = ApiConstants.baseUrl.replaceAll('/api', '');
    final path = rawPath.startsWith('/') ? rawPath : '/uploads/$rawPath';
    return '$serverUrl$path';
  }

  /// Memformat nominal angka ke format Rupiah.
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

  /// Menentukan warna visual untuk lencana status pemesanan.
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

  /// Menghitung akumulasi subtotal harga produk (Harga Produk * Kuantitas) secara lokal.
  double _subtotal(List items) {
    double total = 0;
    for (final item in items) {
      final price = double.tryParse(item['price'].toString()) ?? 0;
      final qty = item['quantity'] as int? ?? 1;
      total += price * qty;
    }
    return total;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        Navigator.pop(context, _isPaymentSuccess);
      },
      child: Scaffold(
        backgroundColor: _bgColor,
        appBar: AppBar(
          backgroundColor: _bgColor,
          elevation: 0,
          leading: IconButton(
            icon: const Icon(Icons.arrow_back, color: Colors.black87),
            onPressed: () => Navigator.pop(context, _isPaymentSuccess),
          ),
          title: const Text(
            'Detail Pesanan',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black87),
          ),
          centerTitle: false,
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator())
            : _errorMessage.isNotEmpty
            ? Center(child: Text(_errorMessage))
            : _order == null
            ? const Center(child: Text('Pesanan tidak ditemukan'))
            : _buildContent(),
        bottomNavigationBar: _buildBottomAction(),
      ),
    );
  }

  /// Membuka halaman pembayaran e-wallet (PaymentPage)
  void _openPaymentPage() async {
    if (_order == null) return;
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => PaymentPage(order: _order!),
      ),
    );
    if (result == true) {
      // Pembayaran sukses, muat ulang detail order agar status berubah
      _fetchOrderDetail();
      setState(() {
        _isPaymentSuccess = true;
      });
    }
  }

  /// Menampilkan dialog konfirmasi pembatalan pesanan
  void _confirmCancelOrder() {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Batalkan Pesanan?', style: TextStyle(fontWeight: FontWeight.bold)),
          content: const Text(
            'Apakah Anda yakin ingin membatalkan pesanan ini? Tindakan ini tidak dapat dibatalkan dan stok produk akan dikembalikan.',
            style: TextStyle(fontSize: 14, height: 1.4),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Kembali', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
                _processCancelOrderApi();
              },
              child: const Text('Ya, Batalkan', style: TextStyle(color: Color(0xFFB71C1C), fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  /// Memproses pembatalan pesanan ke API
  Future<void> _processCancelOrderApi() async {
    setState(() {
      _isLoading = true;
    });

    try {
      final token = await _getToken();
      final response = await _dio.post(
        '${ApiConstants.baseUrl}/orders/${widget.orderId}/cancel',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        if (mounted) {
          AppToast.success(context, 'Pesanan berhasil dibatalkan');
          _fetchOrderDetail();
          setState(() {
            _isPaymentSuccess = true;
          });
        }
      } else {
        throw Exception(response.data['message'] ?? 'Gagal membatalkan pesanan');
      }
    } on DioException catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        final resData = e.response?.data;
        final serverMsg = (resData is Map && resData['message'] != null)
            ? resData['message'].toString()
            : 'Terjadi kesalahan jaringan';
        AppToast.error(context, serverMsg);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        AppToast.error(context, e.toString());
      }
    }
  }

  /// Menampilkan dialog pilihan ubah metode pembayaran
  void _showChangePaymentMethodDialog() {
    final currentMethod = _order!['paymentMethod']?.toString() ?? '';
    final methods = [
      {'value': 'COD', 'label': 'COD (Bayar di Tempat)', 'icon': Icons.local_shipping_outlined},
      {'value': 'GOPAY', 'label': 'GoPay', 'icon': Icons.account_balance_wallet_outlined},
      {'value': 'OVO', 'label': 'OVO', 'icon': Icons.account_balance_wallet_outlined},
      {'value': 'DANA', 'label': 'DANA', 'icon': Icons.account_balance_wallet_outlined},
      {'value': 'SHOPEEPAY', 'label': 'ShopeePay', 'icon': Icons.account_balance_wallet_outlined},
    ];

    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          title: const Text('Ubah Metode Pembayaran', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 17)),
          content: SizedBox(
            width: double.maxFinite,
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: methods.length,
              itemBuilder: (context, index) {
                final m = methods[index];
                final value = m['value'] as String;
                final label = m['label'] as String;
                final icon = m['icon'] as IconData;
                final isSelected = value == currentMethod;

                return ListTile(
                  leading: Icon(icon, color: isSelected ? _primaryColor : Colors.grey),
                  title: Text(label, style: TextStyle(fontWeight: isSelected ? FontWeight.bold : FontWeight.normal, fontSize: 14)),
                  trailing: isSelected ? const Icon(Icons.check_circle, color: _primaryColor, size: 20) : null,
                  onTap: () {
                    Navigator.pop(context);
                    if (!isSelected) {
                      _updatePaymentMethodApi(value);
                    }
                  },
                );
              },
            ),
          ),
        );
      },
    );
  }

  /// Memanggil API untuk mengubah metode pembayaran pesanan
  Future<void> _updatePaymentMethodApi(String newMethod) async {
    setState(() {
      _isLoading = true;
    });

    try {
      final token = await _getToken();
      final response = await _dio.put(
        '${ApiConstants.baseUrl}/orders/${widget.orderId}/payment-method',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
        data: {'paymentMethod': newMethod},
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        if (mounted) {
          AppToast.success(context, 'Metode pembayaran berhasil diubah');
          _fetchOrderDetail();
          setState(() {
            _isPaymentSuccess = true;
          });
        }
      } else {
        throw Exception(response.data['message'] ?? 'Gagal mengubah metode pembayaran');
      }
    } on DioException catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        final resData = e.response?.data;
        final serverMsg = (resData is Map && resData['message'] != null)
            ? resData['message'].toString()
            : 'Terjadi kesalahan jaringan';
        AppToast.error(context, serverMsg);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
        AppToast.error(context, e.toString());
      }
    }
  }

  /// Membuat tombol persisten di bagian bawah jika pesanan belum dibayar (PENDING)
  Widget? _buildBottomAction() {
    if (_order == null) return null;
    final status = _order!['status']?.toString() ?? '';
    final paymentMethod = _order!['paymentMethod']?.toString() ?? '';
    final isEWallet = paymentMethod != 'COD';

    if (status == 'PENDING') {
      return Container(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        decoration: BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Colors.grey.shade200)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              children: [
                // Tombol Batalkan Pesanan
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: OutlinedButton(
                      onPressed: _confirmCancelOrder,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: const Color(0xFFB71C1C),
                        side: const BorderSide(color: Color(0xFFB71C1C), width: 1.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: const Text(
                        'Batalkan',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                // Tombol Ubah Metode Pembayaran
                Expanded(
                  child: SizedBox(
                    height: 46,
                    child: OutlinedButton(
                      onPressed: _showChangePaymentMethodDialog,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.grey.shade700,
                        side: BorderSide(color: Colors.grey.shade400, width: 1.5),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(24),
                        ),
                      ),
                      child: const Text(
                        'Ubah Bayar',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                      ),
                    ),
                  ),
                ),
              ],
            ),
            if (isEWallet) ...[
              const SizedBox(height: 12),
              // Tombol Bayar Sekarang
              SizedBox(
                width: double.infinity,
                height: 48,
                child: ElevatedButton(
                  onPressed: _openPaymentPage,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryColor,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                  ),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.payment, size: 18),
                      SizedBox(width: 6),
                      Text(
                        'Bayar Sekarang',
                        style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      );
    }
    return null;
  }

  /// Membuat header bagian informasi detail pesanan (Title section) dengan ikon.
  Widget _sectionHeader(IconData icon, String label) {
    return Row(
      children: [
        Icon(icon, size: 18, color: _primaryColor),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14.5),
        ),
      ],
    );
  }

  /// Menggambar visual rincian pesanan.
  Widget _buildContent() {
    final order = _order!;
    final status = order['status']?.toString() ?? '';
    final colors = _statusColors(status);
    final items = (order['items'] as List?) ?? [];
    final subtotal = _subtotal(items);
    
    // API backend belum menyertakan ongkir & diskon secara dinamis, set default terlebih dahulu
    const shippingFee = 0.0;
    const discount = 0.0;
    final totalPrice = order['totalPrice'];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        // Status pill besar yang menonjol di bagian paling atas halaman
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 12),
            decoration: BoxDecoration(
              color: colors['bg'],
              borderRadius: BorderRadius.circular(30),
            ),
            child: Text(
              status,
              style: TextStyle(
                color: colors['fg'],
                fontWeight: FontWeight.bold,
                fontSize: 14,
                letterSpacing: 0.5,
              ),
            ),
          ),
        ),
        const SizedBox(height: 20),

        // Card utama berisi: Daftar Produk, Informasi Alamat Pengiriman, dan Metode Pembayaran
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Daftar Produk
              _sectionHeader(Icons.shopping_bag_outlined, 'Daftar Produk'),
              const SizedBox(height: 14),
              ...items.map((item) {
                final variant = item['variant'] ?? {};
                final product = variant['product'] ?? {};
                final imageUrl = _getImageUrl(product['imageUrl']?.toString());
                final quantity = item['quantity'] ?? 1;
                final price = item['price'];

                return Padding(
                  padding: const EdgeInsets.only(bottom: 16),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Gambar kecil produk
                      ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          width: 60,
                          height: 60,
                          color: Colors.grey[200],
                          child: imageUrl.isNotEmpty
                              ? CachedNetworkImage(
                                  imageUrl: imageUrl,
                                  fit: BoxFit.cover,
                                  placeholder: (context, url) => const Center(
                                    child: SizedBox(
                                      width: 14,
                                      height: 14,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                      ),
                                    ),
                                  ),
                                  errorWidget: (context, url, error) =>
                                      const Icon(
                                        Icons.image_not_supported,
                                        color: Colors.grey,
                                        size: 20,
                                      ),
                                )
                              : const Icon(
                                  Icons.image_outlined,
                                  color: Colors.grey,
                                ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      
                      // Teks Detail Tipe, Harga, dan Kuantitas Produk
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product['name']?.toString() ?? 'No Name',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                fontSize: 14.5,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            if ((variant['name'] ?? '')
                                .toString()
                                .isNotEmpty) ...[
                              const SizedBox(height: 2),
                              Text(
                                'Variant: ${variant['name']}',
                                style: TextStyle(
                                  color: Colors.grey.shade600,
                                  fontSize: 12.5,
                                ),
                              ),
                            ],
                            const SizedBox(height: 6),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(
                                  '${quantity}x',
                                  style: TextStyle(
                                    color: Colors.grey.shade600,
                                    fontSize: 13,
                                  ),
                                ),
                                Text(
                                  _formatRupiah(price),
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 14,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),

              const Divider(height: 20),
              
              // 2. Alamat Pengiriman
              _sectionHeader(
                Icons.location_on_outlined,
                'Alamat Pengiriman',
              ),
              const SizedBox(height: 10),
              Text(
                order['shippingAddress']?.toString() ?? '-',
                style: const TextStyle(fontSize: 13.5, height: 1.4),
              ),

              const Divider(height: 28),
              
              // 3. Metode Pembayaran
              _sectionHeader(Icons.payments_outlined, 'Metode Pembayaran'),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  border: Border.all(color: const Color(0xFF15746A)),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  order['paymentMethod']?.toString() ?? '-',
                  style: const TextStyle(
                    color: Color(0xFF15746A),
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 16),

        // Panel Bawah berisi ringkasan total pembayaran
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFF5E3D2),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Column(
            children: [
              _summaryRow('Subtotal', _formatRupiah(subtotal)),
              const SizedBox(height: 10),
              _summaryRow('Biaya Pengiriman', _formatRupiah(shippingFee)),
              const SizedBox(height: 10),
              _summaryRow(
                'Diskon Voucher',
                '-${_formatRupiah(discount)}',
                valueColor: _discountColor,
              ),
              const Divider(height: 24),
              _summaryRow(
                'Total Pesanan',
                _formatRupiah(totalPrice),
                isBold: true,
                valueColor: _primaryColor,
              ),
            ],
          ),
        ),

        const SizedBox(height: 24),
        Center(
          child: Icon(
            Icons.pets,
            color: _primaryColor.withOpacity(0.35),
            size: 26,
          ),
        ),
      ],
    );
  }

  /// Membuat baris teks ringkasan rincian nominal pembayaran.
  Widget _summaryRow(
    String label,
    String value, {
    bool isBold = false,
    Color? valueColor,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: TextStyle(
            color: isBold ? Colors.black87 : Colors.grey.shade600,
            fontWeight: isBold ? FontWeight.bold : FontWeight.normal,
            fontSize: isBold ? 15 : 13.5,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            color: valueColor ?? Colors.black87,
            fontWeight: isBold ? FontWeight.bold : FontWeight.w600,
            fontSize: isBold ? 16 : 13.5,
          ),
        ),
      ],
    );
  }
}
