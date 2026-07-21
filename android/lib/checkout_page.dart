import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'core/constants/api_constants.dart';
import 'core/cart_notifier.dart';
import 'core/utils/app_toast.dart';
import 'success_checkout_page.dart';
import 'payment_page.dart';

/// Halaman Checkout untuk melakukan finalisasi pemesanan produk.
/// Halaman ini mendukung:
/// - Mengisi/mengedit alamat pengiriman (alamat default disinkronkan dari profil).
/// - Memilih metode pembayaran (COD, GoPay, OVO, DANA, ShopeePay).
/// - Meninjau produk belanjaan serta memperbarui kuantitas kembali jika diperlukan.
/// - Menghitung Subtotal, Biaya Pengiriman flat, dan Total Akhir.
/// - Mendukung pemesanan dari keranjang belanja maupun pembelian langsung (Direct Checkout).

// ---- Palette warna khusus halaman Checkout ----
class _CheckoutColors {
  static const background = Color(0xFFFDF0E6);
  static const primary = Color(0xFFF16453);
  static const titleText = Color(0xFF201F1F);
  static const subtitleText = Color(0xFF6E6E6E);
  static const cardBg = Color(0xFFFFFFFF);
  static const chipBg = Color(0xFFF3EFE9);
}

class CheckoutPage extends StatefulWidget {
  // Item yang akan di-checkout
  final List<Map<String, dynamic>> checkoutItems;
  
  // Flag penanda apakah pembelian langsung (tanpa lewat keranjang belanja)
  final bool isDirectCheckout;

  const CheckoutPage({
    super.key,
    required this.checkoutItems,
    this.isDirectCheckout = false,
  });

  @override
  State<CheckoutPage> createState() => _CheckoutPageState();
}

class _CheckoutPageState extends State<CheckoutPage> {
  final Dio _dio = ApiConstants.getDio();
  final TextEditingController _addressController = TextEditingController();

  bool _isLoading = false;
  bool _isFetchingProfile = true;

  // Menyimpan metode pembayaran pilihan pengguna
  String _selectedPaymentMethod = 'COD';

  // Biaya pengiriman tetap (flat rate)
  static const double _shippingFee = 15000;

  // Salinan lokal & mutable dari checkoutItems, supaya quantity bisa diubah
  // di halaman ini tanpa mengubah widget.checkoutItems (final).
  late List<Map<String, dynamic>> _items;

  // Menyimpan kuantitas kuantum awal untuk pelacakan sinkronisasi kuantitas ke keranjang belanja backend
  late final Map<String, int> _originalQuantities;

  @override
  void initState() {
    super.initState();
    // Menduplikasi list agar dapat diubah nilainya secara lokal (mutable)
    _items = widget.checkoutItems
        .map((e) => Map<String, dynamic>.from(e))
        .toList();

    // Petakan kuantitas awal item keranjang untuk sinkronisasi ke server
    _originalQuantities = {
      for (final item in _items)
        if (item['cartItemId'] != null)
          item['cartItemId'].toString(): (item['quantity'] as int? ?? 1),
    };

    _fetchCustomerInfo(); // Memuat alamat default pengguna dari profil
  }

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  /// Mengambil token JWT dari SharedPreferences.
  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('jwt_token');
  }

  /// Memuat profil pengguna untuk melakukan auto-fill alamat pengiriman jika tersedia.
  Future<void> _fetchCustomerInfo() async {
    try {
      final token = await _getToken();
      if (token == null) {
        setState(() => _isFetchingProfile = false);
        return;
      }

      final response = await _dio.get(
        '${ApiConstants.baseUrl}/auth/me',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        final data = response.data['data'];
        final address = data['address'];
        if (address != null && address.toString().isNotEmpty) {
          // Set alamat yang terdaftar di profil ke form alamat pengiriman
          _addressController.text = address.toString();
        }
      }
    } catch (e) {
      debugPrint('Gagal memuat profil: $e');
    } finally {
      if (mounted) {
        setState(() => _isFetchingProfile = false);
      }
    }
  }

  /// Mengonversi nilai objek harga ke tipe numerik.
  num _parsePrice(dynamic rawValue) {
    if (rawValue is num) return rawValue;
    if (rawValue is String) return num.tryParse(rawValue) ?? 0;
    return 0;
  }

  /// Mengambil nilai stok varian produk.
  int _getStock(Map<String, dynamic> item) {
    final raw = item['stock'];
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    if (raw is String) return int.tryParse(raw) ?? 999999;
    return 999999;
  }

  /// Memformat mata uang nominal ke format Rupiah.
  String _formatRupiah(num value) {
    final str = value.toInt().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      final posFromRight = str.length - i;
      buffer.write(str[i]);
      if (posFromRight > 1 && posFromRight % 3 == 1) buffer.write('.');
    }
    return 'Rp $buffer';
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

  /// Menghitung harga subtotal seluruh item.
  num _calculateSubtotal() {
    num total = 0;
    for (var item in _items) {
      final price = _parsePrice(item['price']);
      final quantity = item['quantity'] as int? ?? 1;
      total += price * quantity;
    }
    return total;
  }

  /// Mengubah kuantitas item secara lokal di halaman checkout.
  void _updateQuantity(int index, int delta) {
    final item = _items[index];
    final currentQty = item['quantity'] as int? ?? 1;
    final maxStock = _getStock(item);
    final newQty = currentQty + delta;

    if (newQty < 1) return;

    // Batasi kuantitas agar tidak melebihi stok yang tersedia
    if (newQty > maxStock) {
      AppToast.warning(context, 'Stok tersisa hanya $maxStock');
      return;
    }

    setState(() {
      _items[index] = {..._items[index], 'quantity': newQty};
    });
  }

  /// Mengirim pesanan akhir (checkout) ke backend API.
  Future<void> _processCheckout() async {
    if (_addressController.text.trim().isEmpty) {
      AppToast.warning(context, 'Alamat pengiriman wajib diisi');
      return;
    }

    setState(() => _isLoading = true);

    try {
      final token = await _getToken();
      if (token == null) {
        throw Exception('Token tidak ditemukan, silakan login kembali.');
      }

      final backendPaymentMethod = _selectedPaymentMethod;

      // Sinkronisasi Kuantitas terlebih dahulu jika memesan dari keranjang belanja:
      // Karena API '/orders' keranjang belanja mengambil kuantitas yang tersimpan di server,
      // kita harus memperbarui keranjang di server (via PUT /cart/{id}) jika ada perubahan kuantitas di halaman ini.
      if (!widget.isDirectCheckout) {
        for (final item in _items) {
          final cartItemId = item['cartItemId'];
          if (cartItemId == null) continue;

          final newQty = item['quantity'] as int? ?? 1;
          final oldQty = _originalQuantities[cartItemId.toString()];

          if (oldQty != null && newQty != oldQty) {
            await _dio.put(
              '${ApiConstants.baseUrl}/cart/$cartItemId',
              options: Options(headers: {'Authorization': 'Bearer $token'}),
              data: {'quantity': newQty},
            );
          }
        }
      }

      // Membangun payload data untuk dikirim ke API
      final Map<String, dynamic> payload = {
        'paymentMethod': backendPaymentMethod,
        'shippingAddress': _addressController.text.trim(),
      };

      String endpoint = '${ApiConstants.baseUrl}/orders';

      if (widget.isDirectCheckout) {
        // Jika pembelian langsung, gunakan endpoint direct checkout dengan menyertakan variantId dan quantity
        endpoint = '${ApiConstants.baseUrl}/orders/direct';
        payload['variantId'] = _items[0]['id'];
        payload['quantity'] = _items[0]['quantity'];
      } else {
        // Jika dari keranjang belanja, sertakan list ID item keranjang belanja
        payload['cartItemIds'] = _items.map((e) => e['cartItemId']).toList();
      }

      // Kirim data transaksi ke API
      final response = await _dio.post(
        endpoint,
        options: Options(headers: {'Authorization': 'Bearer $token'}),
        data: payload,
      );

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.data['success'] == true) {
        // Perbarui jumlah keranjang global setelah sukses checkout
        CartNotifier.instance.refresh();

        if (mounted) {
          final createdOrder = response.data['data'];
          if (backendPaymentMethod != 'COD') {
            // E-Wallet flow: ke halaman pembayaran dulu
            final payResult = await Navigator.push(
              context,
              MaterialPageRoute(
                builder: (context) => PaymentPage(order: createdOrder),
              ),
            );
            
            if (payResult == true) {
              if (mounted) {
                // Pembayaran sukses, masuk ke halaman sukses checkout
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const SuccessCheckoutPage(),
                  ),
                );
              }
            } else {
              if (mounted) {
                // Pembayaran tidak selesai, tutup halaman checkout
                Navigator.pop(context);
                AppToast.info(context, 'Pesanan dibuat. Silakan selesaikan pembayaran di menu Pesanan.');
              }
            }
          } else {
            // COD flow: langsung ke halaman sukses checkout
            Navigator.pushReplacement(
              context,
              MaterialPageRoute(
                builder: (context) => const SuccessCheckoutPage(),
              ),
            );
          }
        }
      } else {
        throw Exception(response.data['message'] ?? 'Gagal membuat pesanan');
      }
    } on DioException catch (e) {
      final responseData = e.response?.data;
      final serverMessage =
          (responseData is Map && responseData['message'] != null)
          ? responseData['message'].toString()
          : null;

      debugPrint('Checkout error: $e');
      if (mounted) {
        AppToast.error(
          context,
          serverMessage ?? 'Gagal membuat pesanan: ${e.message}',
        );
      }
    } catch (e) {
      debugPrint('Checkout error: $e');
      if (mounted) {
        AppToast.error(context, 'Gagal membuat pesanan: ${e.toString()}');
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final subtotal = _calculateSubtotal();
    final total = subtotal + _shippingFee;

    return Scaffold(
      backgroundColor: _CheckoutColors.background,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Form Alamat Pengiriman
                    _buildSectionTitle(Icons.location_on, 'Alamat Pengiriman'),
                    const SizedBox(height: 10),
                    _buildAddressField(),
                    const SizedBox(height: 22),
                    
                    // Pilihan Metode Pembayaran
                    _buildSectionTitle(
                      Icons.payments_outlined,
                      'Metode Pembayaran',
                    ),
                    const SizedBox(height: 10),
                    _buildPaymentMethods(),
                    const SizedBox(height: 22),
                    
                    // Ringkasan daftar pesanan produk
                    _buildSectionTitle(
                      Icons.receipt_long_outlined,
                      'Ringkasan Pesanan',
                    ),
                    const SizedBox(height: 10),
                    _buildOrderSummary(subtotal: subtotal, total: total),
                  ],
                ),
              ),
            ),
            _buildBottomButton(),
          ],
        ),
      ),
    );
  }

  /// Membuat header bar halaman Checkout.
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 8, 16, 8),
      child: Row(
        children: [
          IconButton(
            icon: const Icon(Icons.arrow_back, color: _CheckoutColors.primary),
            onPressed: () => Navigator.pop(context),
          ),
          const SizedBox(width: 4),
          const Text(
            'Checkout',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: _CheckoutColors.primary,
            ),
          ),
          const Spacer(),
          const CircleAvatar(
            radius: 18,
            backgroundColor: Color(0xFFF3D9CC),
            child: Icon(Icons.person, color: Colors.white, size: 18),
          ),
        ],
      ),
    );
  }

  /// Membuat judul seksian (Section Title) dengan ikon.
  Widget _buildSectionTitle(IconData icon, String title) {
    return Row(
      children: [
        Icon(icon, size: 18, color: _CheckoutColors.titleText),
        const SizedBox(width: 6),
        Text(
          title,
          style: const TextStyle(
            fontSize: 15.5,
            fontWeight: FontWeight.bold,
            color: _CheckoutColors.titleText,
          ),
        ),
      ],
    );
  }

  /// Membuat kolom input alamat pengiriman multi-line.
  Widget _buildAddressField() {
    return Container(
      decoration: BoxDecoration(
        color: _CheckoutColors.cardBg,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Stack(
        children: [
          TextField(
            controller: _addressController,
            maxLines: 3,
            enabled: !_isFetchingProfile,
            style: const TextStyle(fontSize: 13.5),
            decoration: const InputDecoration(
              hintText: 'Masukkan alamat pengiriman lengkap Anda di sini...',
              hintStyle: TextStyle(color: Color(0xFFB0AFAF), fontSize: 13.5),
              contentPadding: EdgeInsets.all(16),
              border: InputBorder.none,
            ),
          ),
          if (_isFetchingProfile)
            // Tampilkan loading kecil saat meng-auto-fill alamat dari profil
            const Positioned(
              top: 14,
              right: 14,
              child: SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            const Positioned(
              bottom: 10,
              right: 12,
              child: Icon(
                Icons.push_pin,
                size: 18,
                color: _CheckoutColors.primary,
              ),
            ),
        ],
      ),
    );
  }

  /// Membuat daftar pilihan metode pembayaran (COD, E-Wallet).
  Widget _buildPaymentMethods() {
    final methods = [
      {'label': 'COD', 'value': 'COD', 'icon': Icons.payments_outlined},
      {'label': 'GoPay', 'value': 'GOPAY', 'icon': Icons.account_balance_wallet_outlined},
      {'label': 'OVO', 'value': 'OVO', 'icon': Icons.account_balance_wallet_outlined},
      {'label': 'DANA', 'value': 'DANA', 'icon': Icons.account_balance_wallet_outlined},
      {'label': 'ShopeePay', 'value': 'SHOPEEPAY', 'icon': Icons.account_balance_wallet_outlined},
    ];

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: methods.map((m) {
        return SizedBox(
          width: (MediaQuery.of(context).size.width - 44) / 2, // Tampilan 2 kolom
          child: _paymentOption(
            label: m['label'] as String,
            value: m['value'] as String,
            icon: m['icon'] as IconData,
          ),
        );
      }).toList(),
    );
  }

  /// Konstruktor helper untuk widget pilihan pembayaran individu.
  Widget _paymentOption({
    required String label,
    required IconData icon,
    required String value,
  }) {
    final isSelected = _selectedPaymentMethod == value;
    return GestureDetector(
      onTap: () => setState(() => _selectedPaymentMethod = value),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18),
        decoration: BoxDecoration(
          color: _CheckoutColors.cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isSelected ? _CheckoutColors.primary : Colors.transparent,
            width: 1.6,
          ),
        ),
        child: Column(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: const BoxDecoration(
                color: _CheckoutColors.chipBg,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 20, color: _CheckoutColors.titleText),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
                color: _CheckoutColors.titleText,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Membuat area ringkasan pesanan (daftar produk, subtotal, ongkir, total akhir).
  Widget _buildOrderSummary({required num subtotal, required num total}) {
    return Container(
      decoration: BoxDecoration(
        color: _CheckoutColors.cardBg,
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // List produk belanjaan yang akan dipesan
          ListView.separated(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: _items.length,
            separatorBuilder: (context, index) => const SizedBox(height: 14),
            itemBuilder: (context, index) {
              final item = _items[index];
              final imageUrl = _getImageUrl(item['imageUrl']);
              final price = _parsePrice(item['price']);
              final quantity = item['quantity'] as int? ?? 1;
              final maxStock = _getStock(item);

              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      width: 50,
                      height: 50,
                      color: Colors.grey[100],
                      child: imageUrl.isNotEmpty
                          ? CachedNetworkImage(
                              imageUrl: imageUrl,
                              fit: BoxFit.cover,
                              errorWidget: (context, url, error) => const Icon(
                                Icons.image_not_supported,
                                size: 20,
                                color: Colors.grey,
                              ),
                            )
                          : const Icon(
                              Icons.pets,
                              size: 20,
                              color: Colors.grey,
                            ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          item['name'] ?? 'No Name',
                          style: const TextStyle(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w600,
                            color: _CheckoutColors.titleText,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 8),
                        _buildQuantityStepper(index, quantity, maxStock),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _formatRupiah(price * quantity),
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: _CheckoutColors.primary,
                    ),
                  ),
                ],
              );
            },
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1),
          ),
          // Subtotal & Ongkir
          _summaryRow('Subtotal', _formatRupiah(subtotal)),
          const SizedBox(height: 8),
          _summaryRow('Biaya Pengiriman', _formatRupiah(_shippingFee)),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 14),
            child: Divider(height: 1),
          ),
          // Total Akhir
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Total',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: _CheckoutColors.titleText,
                ),
              ),
              Text(
                _formatRupiah(total),
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: _CheckoutColors.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  /// Membuat stepper kuantitas kecil di dalam ringkasan produk.
  Widget _buildQuantityStepper(int index, int quantity, int maxStock) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        _stepperButton(
          icon: Icons.remove,
          onTap: quantity > 1 ? () => _updateQuantity(index, -1) : null,
        ),
        Container(
          width: 32,
          alignment: Alignment.center,
          child: Text(
            '$quantity',
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: _CheckoutColors.titleText,
            ),
          ),
        ),
        _stepperButton(
          icon: Icons.add,
          onTap: quantity < maxStock ? () => _updateQuantity(index, 1) : null,
        ),
      ],
    );
  }

  /// Membuat tombol stepper bundar kecil.
  Widget _stepperButton({
    required IconData icon,
    required VoidCallback? onTap,
  }) {
    final isEnabled = onTap != null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 24,
        height: 24,
        decoration: BoxDecoration(
          color: isEnabled ? _CheckoutColors.chipBg : Colors.grey[100],
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: 14,
          color: isEnabled ? _CheckoutColors.primary : Colors.grey[400],
        ),
      ),
    );
  }

  /// Membuat baris rincian pembayaran (Subtotal/Ongkir).
  Widget _summaryRow(String label, String value) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 13,
            color: _CheckoutColors.subtitleText,
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 13,
            color: _CheckoutColors.titleText,
          ),
        ),
      ],
    );
  }

  /// Membuat tombol aksi terbawah untuk memproses pembuatan pesanan (Buat Pesanan).
  Widget _buildBottomButton() {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      decoration: BoxDecoration(
        color: _CheckoutColors.background,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        child: ElevatedButton(
          onPressed: _isLoading ? null : _processCheckout,
          style: ElevatedButton.styleFrom(
            backgroundColor: _CheckoutColors.primary,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(vertical: 16),
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(30),
            ),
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
                  children: const [
                    Text(
                      'Buat Pesanan',
                      style: TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(width: 6),
                    Icon(Icons.arrow_forward, size: 18),
                  ],
                ),
        ),
      ),
    );
  }
}
