import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'core/constants/api_constants.dart';
import 'core/cart_notifier.dart';
import 'core/utils/app_toast.dart';
import 'checkout_page.dart';

/// Halaman Detail Produk untuk menampilkan informasi rinci mengenai produk.
/// Halaman ini mendukung pemilihan varian produk, pengaturan jumlah beli (quantity),
/// penambahan produk ke keranjang belanja (Add to Cart), serta pembelian langsung (Beli Sekarang/Direct Checkout).

// ---- Palette warna khusus halaman Detail Produk ----
class _DetailColors {
  static const primary = Color(0xFFF16453);
  static const priceColor = Color(0xFFF16453);
  static const titleText = Color(0xFF201F1F);
  static const subtitleText = Color(0xFF6E6E6E);
  static const outlineTeal = Color(0xFF17766A);
  static const chipBorder = Color(0xFFE0DEDA);
}

class ProductDetailPage extends StatefulWidget {
  // Objek produk yang dikirimkan dari halaman Home/halaman pemanggil
  final Map<String, dynamic> product;

  const ProductDetailPage({super.key, required this.product});

  @override
  State<ProductDetailPage> createState() => _ProductDetailPageState();
}

class _ProductDetailPageState extends State<ProductDetailPage> {
  // Instance Dio untuk memicu pemanggilan API
  final Dio _dio = ApiConstants.getDio();
  
  Map<String, dynamic>? _product;
  int _quantity = 1; // Menyimpan kuantitas produk yang ingin dibeli
  String? _selectedVariantId; // Menyimpan ID varian produk terpilih
  bool _isWishlisted = false; // Status apakah produk masuk wishlist dekoratif

  @override
  void initState() {
    super.initState();
    _product = widget.product;
    
    // Set varian pertama secara default jika produk memiliki pilihan varian
    final variants = _product?['variants'];
    if (variants != null && variants is List && variants.isNotEmpty) {
      _selectedVariantId = variants[0]['id'].toString();
    }

    _checkWishlistStatus();
  }

  /// Memeriksa apakah produk ini sudah masuk wishlist user atau belum
  Future<void> _checkWishlistStatus() async {
    try {
      final token = await _getToken();
      if (token == null) return;

      final productId = _product?['id']?.toString();
      if (productId == null) return;

      final response = await _dio.get(
        '${ApiConstants.baseUrl}/wishlist/check/$productId',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        if (mounted) {
          setState(() {
            _isWishlisted = response.data['data']['isWishlisted'] ?? false;
          });
        }
      }
    } catch (e) {
      debugPrint('Error checking wishlist status: $e');
    }
  }

  /// Menambah atau menghapus produk dari wishlist
  Future<void> _toggleWishlist() async {
    final token = await _getToken();
    if (token == null) {
      if (mounted) {
        AppToast.warning(context, 'Anda harus login terlebih dahulu');
      }
      return;
    }

    final productId = _product?['id']?.toString();
    if (productId == null) return;

    final wasWishlisted = _isWishlisted;

    // Tampilan UI optimistik
    setState(() {
      _isWishlisted = !wasWishlisted;
    });

    try {
      if (wasWishlisted) {
        final response = await _dio.delete(
          '${ApiConstants.baseUrl}/wishlist/$productId',
          options: Options(headers: {'Authorization': 'Bearer $token'}),
        );

        if (response.statusCode == 200 && response.data['success'] == true) {
          if (mounted) {
            AppToast.success(context, 'Dihapus dari wishlist');
          }
        } else {
          throw Exception();
        }
      } else {
        final response = await _dio.post(
          '${ApiConstants.baseUrl}/wishlist',
          options: Options(headers: {'Authorization': 'Bearer $token'}),
          data: {'productId': productId},
        );

        if ((response.statusCode == 200 || response.statusCode == 201) && response.data['success'] == true) {
          if (mounted) {
            AppToast.success(context, 'Ditambahkan ke wishlist');
          }
        } else {
          throw Exception();
        }
      }
    } catch (e) {
      debugPrint('Error toggling wishlist: $e');
      if (mounted) {
        setState(() {
          _isWishlisted = wasWishlisted;
        });
        AppToast.error(context, 'Gagal memperbarui wishlist');
      }
    }
  }

  /// Mengambil token JWT pengguna dari SharedPreferences.
  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('jwt_token');
  }

  /// Menambahkan item ke keranjang belanja melalui API backend.
  Future<void> _addToCart() async {
    try {
      final token = await _getToken();
      if (token == null) {
        if (mounted) {
          AppToast.warning(context, 'Anda harus login terlebih dahulu');
        }
        return;
      }

      final variantId = _selectedVariantId;
      if (variantId == null) {
        AppToast.warning(context, 'Varian produk tidak tersedia');
        return;
      }

      // Kirim request POST berisi ID varian dan kuantitas produk ke endpoint '/cart'
      final response = await _dio.post(
        '${ApiConstants.baseUrl}/cart',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
        data: {'variantId': variantId, 'quantity': _quantity},
      );

      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.data['success'] == true) {
        // Sinkronkan badge cart di bottom nav agar angka keranjang langsung terupdate secara real-time
        CartNotifier.instance.refresh();
        if (mounted) {
          AppToast.success(
            context,
            response.data['message'] ?? 'Berhasil ditambahkan ke keranjang',
          );
        }
      } else {
        throw Exception(
          response.data['message'] ?? 'Gagal menambah ke keranjang',
        );
      }
    } catch (e) {
      debugPrint('Error add to cart: $e');
      if (mounted) {
        AppToast.error(context, 'Gagal menambahkan ke keranjang');
      }
    }
  }

  /// Memproses pembelian langsung tanpa melalui keranjang belanja utama (Direct Checkout).
  Future<void> _directCheckout() async {
    final token = await _getToken();
    if (token == null) {
      if (mounted) {
        AppToast.warning(context, 'Anda harus login terlebih dahulu');
      }
      return;
    }

    if (_product == null) return;

    final variantId = _selectedVariantId;
    if (variantId == null) {
      AppToast.warning(context, 'Varian produk tidak tersedia');
      return;
    }

    // Temukan detail objek varian terpilih dari list varian produk
    final variant = (_product!['variants'] as List?)?.firstWhere(
      (v) => v['id'].toString() == variantId,
      orElse: () => null,
    );

    // Siapkan list data pembelian langsung untuk dikirimkan ke halaman Checkout
    final List<Map<String, dynamic>> checkoutItems = [
      {
        'id': variantId,
        'name': '${_product!['name']}' + (variant != null ? ' - ${variant['name']}' : ''),
        'price': _getDisplayedPrice(),
        'imageUrl': _product!['imageUrl'],
        'quantity': _quantity,
      },
    ];

    if (!mounted) return;
    
    // Arahkan ke halaman CheckoutPage dengan mode isDirectCheckout bernilai true
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            CheckoutPage(checkoutItems: checkoutItems, isDirectCheckout: true),
      ),
    );
  }

  /// Membagikan tautan produk menggunakan plugin share_plus.
  void _shareProduct() {
    final name = _product?['name'] ?? 'Produk';
    final price = _formatRupiah(_product?['price']);
    Share.share('Lihat produk ini di Paw Patrol: $name - $price');
  }

  /// Membentuk URL gambar penuh dari backend.
  String _getImageUrl(String? rawPath) {
    if (rawPath == null || rawPath.isEmpty) return '';
    if (rawPath.startsWith('http://') || rawPath.startsWith('https://')) {
      return rawPath;
    }
    final serverUrl = ApiConstants.baseUrl.replaceAll('/api', '');
    final path = rawPath.startsWith('/') ? rawPath : '/uploads/$rawPath';
    return '$serverUrl$path';
  }

  /// Mengonversi angka harga menjadi format Rupiah terformat.
  String _formatRupiah(dynamic rawValue) {
    num value;
    if (rawValue is num) {
      value = rawValue;
    } else if (rawValue is String) {
      value = num.tryParse(rawValue) ?? 0;
    } else {
      value = 0;
    }

    final str = value.toInt().toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      final posFromRight = str.length - i;
      buffer.write(str[i]);
      if (posFromRight > 1 && posFromRight % 3 == 1) buffer.write('.');
    }
    return 'Rp $buffer';
  }

  /// Mendapatkan harga produk yang disesuaikan dengan harga varian jika varian dipilih.
  /// Skema: Harga Dasar Produk + Selisih Harga Varian
  double _getDisplayedPrice() {
    final productPrice = double.tryParse(_product?['price']?.toString() ?? '0') ?? 0.0;
    if (_selectedVariantId == null) return productPrice;
    final variants = _product?['variants'];
    if (variants != null && variants is List) {
      final v = variants.firstWhere((element) => element['id'].toString() == _selectedVariantId, orElse: () => null);
      if (v != null) {
         return productPrice + (double.tryParse(v['price']?.toString() ?? '0') ?? 0.0);
      }
    }
    return productPrice;
  }

  /// Mendapatkan stok produk berdasarkan varian terpilih, fallback ke stok produk utama jika tidak ada varian.
  int _getDisplayedStock() {
    final productStock = int.tryParse(_product?['stock']?.toString() ?? '0') ?? 0;
    if (_selectedVariantId == null) return productStock;
    final variants = _product?['variants'];
    if (variants != null && variants is List) {
      final v = variants.firstWhere((element) => element['id'].toString() == _selectedVariantId, orElse: () => null);
      if (v != null) {
         return int.tryParse(v['stock']?.toString() ?? '0') ?? 0;
      }
    }
    return productStock;
  }

  @override
  Widget build(BuildContext context) {
    if (_product == null) {
      return const Scaffold(
        body: Center(child: Text('Produk tidak ditemukan')),
      );
    }

    final product = _product!;
    final imageUrl = _getImageUrl(product['imageUrl']);
    final variants = product['variants'] is List
        ? product['variants'] as List
        : [];

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ---- Gambar + tombol overlay back, share, wishlist ----
                  Stack(
                    children: [
                      Container(
                        height: 420,
                        width: double.infinity,
                        color: Colors.grey[200],
                        child: imageUrl.isNotEmpty
                            ? CachedNetworkImage(
                                imageUrl: imageUrl,
                                fit: BoxFit.cover,
                                placeholder: (context, url) => const Center(
                                  child: CircularProgressIndicator(),
                                ),
                                errorWidget: (context, url, error) =>
                                    const Icon(
                                      Icons.image_not_supported,
                                      size: 80,
                                      color: Colors.grey,
                                    ),
                              )
                            : const Icon(
                                Icons.pets,
                                size: 80,
                                color: Colors.grey,
                              ),
                      ),
                      SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 8,
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _circleIconButton(
                                icon: Icons.arrow_back,
                                onTap: () => Navigator.pop(context),
                              ),
                              Row(
                                children: [
                                  _circleIconButton(
                                    icon: Icons.ios_share,
                                    onTap: _shareProduct,
                                  ),
                                  const SizedBox(width: 10),
                                  _circleIconButton(
                                    icon: _isWishlisted
                                        ? Icons.favorite
                                        : Icons.favorite_border,
                                    iconColor: _isWishlisted
                                        ? _DetailColors.primary
                                        : Colors.black87,
                                    onTap: _toggleWishlist,
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),

                  // ---- Kartu putih konten produk overlap ----
                  Transform.translate(
                    offset: const Offset(0, -24),
                    child: Container(
                      decoration: const BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.only(
                          topLeft: Radius.circular(24),
                          topRight: Radius.circular(24),
                        ),
                      ),
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 8),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: [
                              Text(
                                _formatRupiah(_getDisplayedPrice()),
                                style: const TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                  color: _DetailColors.priceColor,
                                ),
                              ),
                              // Lencana info sisa stok produk
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFDF0E6),
                                  borderRadius: BorderRadius.circular(20),
                                  border: Border.all(color: const Color(0xFFF16453).withValues(alpha: 0.3)),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      _getDisplayedStock() < 10 ? Icons.local_fire_department : Icons.inventory_2_outlined,
                                      size: 14,
                                      color: const Color(0xFFF16453),
                                    ),
                                    const SizedBox(width: 4),
                                    Text(
                                      'Sisa ${_getDisplayedStock()}',
                                      style: const TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: Color(0xFFF16453),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Text(
                            product['name'] ?? 'No Name',
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.bold,
                              color: _DetailColors.titleText,
                            ),
                          ),
                          const SizedBox(height: 8),

                          // ---- Bar Rating & Terjual (Data dummy, pemanis UI) ----
                          const Row(
                            children: [
                              Icon(
                                Icons.star,
                                size: 16,
                                color: Color(0xFFF5B301),
                              ),
                              SizedBox(width: 4),
                              Text(
                                '4.9',
                                style: TextStyle(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 13,
                                  ),
                              ),
                              SizedBox(width: 6),
                              Text(
                                '•',
                                style: TextStyle(
                                  color: _DetailColors.subtitleText,
                                ),
                              ),
                              SizedBox(width: 6),
                              Text(
                                '2.4k+ Terjual',
                                style: TextStyle(
                                  fontSize: 13,
                                  color: _DetailColors.subtitleText,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Deskripsi Produk
                          Text(
                            product['description'] ??
                                'Tidak ada deskripsi tersedia.',
                            style: const TextStyle(
                              fontSize: 14,
                              height: 1.5,
                              color: _DetailColors.subtitleText,
                            ),
                          ),
                          const SizedBox(height: 20),

                          // ---- Pilihan Varian Produk ----
                          if (variants.isNotEmpty) ...[
                            const Text(
                              'Pilih Varian',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: _DetailColors.titleText,
                              ),
                            ),
                            const SizedBox(height: 10),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              children: variants.map<Widget>((variant) {
                                final variantId = variant['id'].toString();
                                final isSelected =
                                    _selectedVariantId == variantId;
                                return GestureDetector(
                                  onTap: () {
                                    // Ganti varian terpilih dan perbarui state stock & price
                                    setState(() {
                                      _selectedVariantId = variantId;
                                    });
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 10,
                                    ),
                                    decoration: BoxDecoration(
                                      color: isSelected
                                          ? _DetailColors.primary.withValues(
                                              alpha: 0.08,
                                            )
                                          : Colors.white,
                                      borderRadius: BorderRadius.circular(30),
                                      border: Border.all(
                                        color: isSelected
                                            ? _DetailColors.primary
                                            : _DetailColors.chipBorder,
                                        width: isSelected ? 1.4 : 1,
                                      ),
                                    ),
                                    child: Text(
                                      variant['name'] ?? 'Varian',
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w500,
                                        color: isSelected
                                            ? _DetailColors.primary
                                            : _DetailColors.titleText,
                                      ),
                                    ),
                                  ),
                                );
                              }).toList(),
                            ),
                            const SizedBox(height: 12),
                            const Divider(),
                          ],
                          const SizedBox(height: 12),

                          // ---- Bar Pengaturan Jumlah/Kuantitas Beli ----
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text(
                                'Jumlah',
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: _DetailColors.titleText,
                                ),
                              ),
                              Row(
                                children: [
                                  // Tombol Kurang Kuantitas
                                  _stepperButton(
                                    icon: Icons.remove,
                                    onTap: _quantity > 1
                                        ? () => setState(() => _quantity--)
                                        : null,
                                  ),
                                  SizedBox(
                                    width: 36,
                                    child: Text(
                                      '$_quantity',
                                      textAlign: TextAlign.center,
                                      style: const TextStyle(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  // Tombol Tambah Kuantitas
                                  _stepperButton(
                                    icon: Icons.add,
                                    onTap: () => setState(() => _quantity++),
                                  ),
                                ],
                              ),
                            ],
                          ),
                          const SizedBox(height: 20),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ---- Bottom Action Bar: Tambah ke Keranjang & Beli Sekarang ----
          Container(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 12,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  // Tombol Tambah ke Keranjang
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: _addToCart,
                      icon: const Icon(Icons.shopping_cart_outlined, size: 18),
                      label: const Text('Tambah ke Keranjang'),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        foregroundColor: _DetailColors.outlineTeal,
                        side: const BorderSide(color: _DetailColors.outlineTeal),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                        textStyle: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  // Tombol Beli Sekarang (Direct Checkout)
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _directCheckout,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: _DetailColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(30),
                        ),
                      ),
                      child: const Text(
                        'Beli Sekarang',
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  /// Membuat tombol ikon melingkar dengan latar belakang putih transparan (overlay tombol back, share, wishlist).
  Widget _circleIconButton({
    required IconData icon,
    required VoidCallback onTap,
    Color iconColor = Colors.black87,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.9),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, size: 18, color: iconColor),
      ),
    );
  }

  /// Membuat tombol bundar stepper tambah/kurang kuantitas belanjaan.
  Widget _stepperButton({required IconData icon, VoidCallback? onTap}) {
    final isDisabled = onTap == null;
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 30,
        height: 30,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: isDisabled
                ? _DetailColors.chipBorder
                : _DetailColors.primary,
          ),
        ),
        child: Icon(
          icon,
          size: 16,
          color: isDisabled ? _DetailColors.chipBorder : _DetailColors.primary,
        ),
      ),
    );
  }
}
