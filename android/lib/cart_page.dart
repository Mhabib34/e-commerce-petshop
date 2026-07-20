import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'core/constants/api_constants.dart';
import 'core/utils/app_toast.dart';
import 'checkout_page.dart';

/// Halaman Keranjang Belanja (CartPage) untuk menampilkan produk-produk yang telah dimasukkan ke keranjang.
/// Halaman ini mendukung:
/// - Mengatur kuantitas item (tambah/kurang) dengan pembaruan UI optimis (Optimistic UI Update).
/// - Memilih produk tertentu yang ingin di-checkout menggunakan checkbox bundar.
/// - Menghapus item dari keranjang secara satuan atau sekaligus yang dicentang.
/// - Kalkulasi dinamis total harga berdasarkan item terpilih.
class CartPage extends StatefulWidget {
  const CartPage({super.key});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  // Palet warna khusus halaman Keranjang Belanja
  static const _primaryColor = Color(0xFFF16453);
  static const _bgColor = Color(0xFFFDF1E7);
  static const _stepperBgColor = Color(0xFFF3E4D2);

  final Dio _dio = ApiConstants.getDio();
  List<dynamic> _cartItems = []; // Menyimpan list data item keranjang dari API
  bool _isLoading = true;
  String _errorMessage = '';
  
  // Set untuk menampung ID item keranjang belanja yang sedang dipilih (dicentang) untuk checkout
  Set<String> _selectedItemIds = {}; 

  @override
  void initState() {
    super.initState();
    _fetchCartItems(); // Muat data keranjang saat halaman dibuka
  }

  /// Mengambil token JWT dari SharedPreferences.
  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('jwt_token');
  }

  /// Memuat data item keranjang belanja dari server API.
  Future<void> _fetchCartItems() async {
    setState(() {
      _isLoading = true;
      _errorMessage = '';
    });

    try {
      final token = await _getToken();
      final response = await _dio.get(
        '${ApiConstants.baseUrl}/cart',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        setState(() {
          final data = response.data['data'];
          // Backend mengirimkan struktur data yang bervariasi, sesuaikan ekstraksi list itemnya
          if (data is List) {
            _cartItems = data;
          } else if (data is Map) {
            _cartItems =
                data['items'] ?? data['cartItems'] ?? data['products'] ?? [];
          } else {
            _cartItems = [];
          }
          _isLoading = false;
        });
      } else {
        throw Exception(response.data['message'] ?? 'Gagal memuat keranjang');
      }
    } catch (e) {
      debugPrint("Error fetching cart: $e");
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal memuat keranjang. Silakan coba lagi.';
      });
    }
  }

  /// Memperbarui jumlah kuantitas produk terpilih.
  /// Menerapkan pola **Optimistic UI Update** untuk memberikan pengalaman responsif:
  /// Angka kuantitas di UI langsung diubah, baru kemudian mengirim request ke server.
  /// Jika server gagal memproses, UI akan dikembalikan ke angka semula.
  Future<void> _updateQuantity(
    String cartItemId,
    int currentQuantity,
    int change,
  ) async {
    final newQuantity = currentQuantity + change;
    if (newQuantity < 1) return;

    // 1. Pembaruan UI Optimis (Langsung ganti nilai di layar sebelum request selesai)
    setState(() {
      final index = _cartItems.indexWhere((item) => item['id'] == cartItemId);
      if (index != -1) {
        _cartItems[index]['quantity'] = newQuantity;
      }
    });

    try {
      final token = await _getToken();
      final response = await _dio.put(
        '${ApiConstants.baseUrl}/cart/$cartItemId',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
        data: {'quantity': newQuantity},
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        // Pembaruan berhasil di backend, tidak perlu refresh list agar UI tidak berkedip
      } else {
        throw Exception(response.data['message'] ?? 'Gagal mengubah kuantitas');
      }
    } catch (e) {
      debugPrint("Error updating quantity: $e");
      // 2. Kembalikan ke nilai semula jika request ke backend gagal
      setState(() {
        final index = _cartItems.indexWhere((item) => item['id'] == cartItemId);
        if (index != -1) {
          _cartItems[index]['quantity'] = currentQuantity;
        }
      });
      if (mounted) {
        AppToast.error(context, 'Gagal mengubah kuantitas');
      }
    }
  }

  /// Menghapus satu item tertentu dari keranjang belanja.
  /// Menerapkan pola **Optimistic UI Update**.
  Future<void> _deleteItem(String cartItemId) async {
    // Simpan salinan list item keranjang asli untuk cadangan jika proses gagal
    final originalItems = List.from(_cartItems);

    // 1. Pembaruan UI Optimis (Langsung hapus item dari list dan daftar centang)
    setState(() {
      _cartItems.removeWhere((item) => item['id'] == cartItemId);
      _selectedItemIds.remove(cartItemId);
    });

    try {
      final token = await _getToken();
      final response = await _dio.delete(
        '${ApiConstants.baseUrl}/cart/$cartItemId',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        // Berhasil dihapus dari server
      } else {
        throw Exception(response.data['message'] ?? 'Gagal menghapus produk');
      }
    } catch (e) {
      debugPrint("Error deleting item: $e");
      // 2. Kembalikan item yang dihapus jika request ke server gagal
      setState(() {
        _cartItems = originalItems;
      });
      if (mounted) {
        AppToast.error(context, 'Gagal menghapus produk');
      }
    }
  }

  /// Menghapus semua item keranjang yang sedang diberi centang secara massal.
  Future<void> _deleteSelectedItems() async {
    if (_selectedItemIds.isEmpty) {
      AppToast.warning(context, 'Pilih item yang ingin dihapus');
      return;
    }

    final idsToDelete = List<String>.from(_selectedItemIds);
    final originalItems = List.from(_cartItems);

    // 1. Pembaruan UI Optimis
    setState(() {
      _cartItems.removeWhere((item) => idsToDelete.contains(item['id']));
      _selectedItemIds.clear();
    });

    try {
      final token = await _getToken();
      // Melakukan perulangan penghapusan untuk setiap ID terpilih di API
      for (final id in idsToDelete) {
        final response = await _dio.delete(
          '${ApiConstants.baseUrl}/cart/$id',
          options: Options(headers: {'Authorization': 'Bearer $token'}),
        );
        if (!(response.statusCode == 200 && response.data['success'] == true)) {
          throw Exception(response.data['message'] ?? 'Gagal menghapus produk');
        }
      }
      if (mounted) {
        AppToast.success(context, 'Produk berhasil dihapus dari keranjang');
      }
    } catch (e) {
      debugPrint("Error deleting selected items: $e");
      // 2. Kembalikan ke state awal jika ada error
      setState(() {
        _cartItems = originalItems;
      });
      if (mounted) {
        AppToast.error(context, 'Gagal menghapus produk');
      }
    }
  }

  /// Mengarahkan pengguna menuju halaman Checkout dengan item-item yang sedang dicentang.
  Future<void> _checkout() async {
    if (_selectedItemIds.isEmpty) {
      AppToast.warning(context, 'Pilih setidaknya satu produk untuk checkout');
      return;
    }

    final List<Map<String, dynamic>> checkoutItems = [];
    
    // Kumpulkan info detail produk yang dicentang
    for (var item in _cartItems) {
      if (_selectedItemIds.contains(item['id'])) {
        final variant = item['variant'] ?? {};
        final product = variant['product'] ?? {};

        checkoutItems.add({
          'cartItemId': item['id'],
          'id': item['variantId'], // variantId digunakan untuk API checkout
          'name': '${product['name']} - ${variant['name']}',
          'price': (double.tryParse(product['price']?.toString() ?? '0') ?? 0.0) + (double.tryParse(variant['price']?.toString() ?? '0') ?? 0.0),
          'imageUrl': product['imageUrl'],
          'quantity': item['quantity'],
        });
      }
    }

    // Arahkan ke halaman CheckoutPage dengan data item checkout terpilih
    await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) =>
            CheckoutPage(checkoutItems: checkoutItems, isDirectCheckout: false),
      ),
    );

    // Setelah kembali dari halaman Checkout, reset pilihan centang dan muat ulang item keranjang terbaru
    if (mounted) {
      setState(() {
        _selectedItemIds.clear();
      });
      _fetchCartItems();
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

  /// Memformat angka nominal ke Rupiah terformat.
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

  /// Menghitung harga per unit item (Harga Produk + Harga Tambahan Varian).
  double _itemPrice(dynamic item) {
    final variant = item['variant'] ?? {};
    final product = variant['product'] ?? {};
    final pPrice = double.tryParse(product['price']?.toString() ?? '0') ?? 0.0;
    final vPrice = double.tryParse(variant['price']?.toString() ?? '0') ?? 0.0;
    return pPrice + vPrice;
  }

  /// Menghitung total harga belanjaan dari seluruh item keranjang yang sedang dicentang.
  double _calculateTotal() {
    double total = 0;
    for (var item in _cartItems) {
      if (_selectedItemIds.contains(item['id'])) {
        final quantity = item['quantity'] as int? ?? 1;
        total += (_itemPrice(item) * quantity);
      }
    }
    return total;
  }

  /// Memeriksa apakah seluruh item yang ada di keranjang sedang dicentang.
  bool _isAllSelected() {
    if (_cartItems.isEmpty) return false;
    return _selectedItemIds.length == _cartItems.length;
  }

  /// Mengaktifkan atau menonaktifkan seluruh centang item sekaligus (Pilih Semua).
  void _toggleSelectAll(bool? value) {
    setState(() {
      if (value == true) {
        _selectedItemIds = _cartItems
            .map<String>((item) => item['id'].toString())
            .toSet();
      } else {
        _selectedItemIds.clear();
      }
    });
  }

  /// Mengaktifkan atau menonaktifkan centang satu item keranjang tertentu.
  void _toggleSelectItem(String cartItemId, bool? value) {
    setState(() {
      if (value == true) {
        _selectedItemIds.add(cartItemId);
      } else {
        _selectedItemIds.remove(cartItemId);
      }
    });
  }

  /// Membuat widget checkbox melingkar kustom yang estetik.
  Widget _buildCircleCheckbox({
    required bool value,
    required ValueChanged<bool?> onChanged,
    double size = 24,
  }) {
    return GestureDetector(
      onTap: () => onChanged(!value),
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: value ? _primaryColor : Colors.white,
          border: Border.all(
            color: value ? _primaryColor : Colors.grey.shade400,
            width: 1.5,
          ),
        ),
        child: value
            ? Icon(Icons.check, size: size * 0.65, color: Colors.white)
            : null,
      ),
    );
  }

  /// Membuat widget pengatur kuantitas item keranjang belanja.
  Widget _buildQuantityStepper(String cartItemId, int quantity) {
    return Container(
      decoration: BoxDecoration(
        color: _stepperBgColor,
        borderRadius: BorderRadius.circular(20),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Tombol kurangi kuantitas
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: quantity > 1
                ? () => _updateQuantity(cartItemId, quantity, -1)
                : null,
            child: Padding(
              padding: const EdgeInsets.all(6.0),
              child: Icon(
                Icons.remove,
                size: 16,
                color: quantity > 1 ? Colors.black87 : Colors.grey.shade400,
              ),
            ),
          ),
          SizedBox(
            width: 22,
            child: Text(
              '$quantity',
              textAlign: TextAlign.center,
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
            ),
          ),
          // Tombol tambah kuantitas
          InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: () => _updateQuantity(cartItemId, quantity, 1),
            child: const Padding(
              padding: EdgeInsets.all(6.0),
              child: Icon(Icons.add, size: 16, color: Colors.black87),
            ),
          ),
        ],
      ),
    );
  }

  /// Membuat kartu widget visual untuk masing-masing item keranjang belanja.
  Widget _buildCartItemCard(dynamic cartItem) {
    final cartItemId = cartItem['id'];
    final variant = cartItem['variant'] ?? {};
    final product = variant['product'] ?? {};
    final quantity = cartItem['quantity'] ?? 1;
    final imageUrl = _getImageUrl(product['imageUrl']);
    final isSelected = _selectedItemIds.contains(cartItemId);
    final price = _itemPrice(cartItem);

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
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
      child: Stack(
        children: [
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Checkbox centang checkout item keranjang
                _buildCircleCheckbox(
                  value: isSelected,
                  onChanged: (val) => _toggleSelectItem(cartItemId, val),
                ),
                const SizedBox(width: 10),
                // Gambar produk
                ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    width: 72,
                    height: 72,
                    color: Colors.grey[200],
                    child: imageUrl.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: imageUrl,
                            fit: BoxFit.cover,
                            placeholder: (context, url) => const Center(
                              child: SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                ),
                              ),
                            ),
                            errorWidget: (context, url, error) => const Icon(
                              Icons.image_not_supported,
                              color: Colors.grey,
                            ),
                          )
                        : const Icon(Icons.image_outlined, color: Colors.grey),
                  ),
                ),
                const SizedBox(width: 12),
                // Detail teks produk (Nama, varian, harga, kuantitas)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.only(right: 24.0),
                        child: Text(
                          product['name'] ?? 'No Name',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      if ((variant['name'] ?? '').toString().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          variant['name'].toString(),
                          style: TextStyle(
                            color: Colors.grey.shade600,
                            fontSize: 12.5,
                          ),
                        ),
                      ],
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            _formatRupiah(price),
                            style: const TextStyle(
                              color: _primaryColor,
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                            ),
                          ),
                          _buildQuantityStepper(cartItemId, quantity),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          // Tombol Hapus Pojok Kanan Atas
          Positioned(
            top: 4,
            right: 4,
            child: IconButton(
              icon: const Icon(
                Icons.delete_outline,
                color: Colors.black54,
                size: 20,
              ),
              onPressed: () => _deleteItem(cartItemId),
              constraints: const BoxConstraints(),
              padding: const EdgeInsets.all(6),
              splashRadius: 18,
            ),
          ),
        ],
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
          icon: const Icon(Icons.arrow_back, color: Colors.black87),
          onPressed: () => Navigator.of(context).maybePop(),
        ),
        title: const Text(
          'Keranjang Saya',
          style: TextStyle(fontWeight: FontWeight.bold, color: Colors.black87),
        ),
        centerTitle: false,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage.isNotEmpty
          ? Center(child: Text(_errorMessage))
          : _cartItems.isEmpty
          ? const Center(child: Text('Keranjang Anda kosong'))
          : Column(
              children: [
                // Bilah Pilih Semua & Hapus massal di bagian atas list
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 8),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Row(
                        children: [
                          _buildCircleCheckbox(
                            value: _isAllSelected(),
                            onChanged: _toggleSelectAll,
                          ),
                          const SizedBox(width: 10),
                          const Text(
                            'Pilih Semua',
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                      TextButton(
                        onPressed: _deleteSelectedItems,
                        style: TextButton.styleFrom(
                          foregroundColor: _primaryColor,
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(0, 0),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        child: const Text(
                          'Hapus',
                          style: TextStyle(fontWeight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ),
                ),
                // Daftar Produk Keranjang
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    itemCount: _cartItems.length,
                    itemBuilder: (context, index) =>
                        _buildCartItemCard(_cartItems[index]),
                  ),
                ),
              ],
            ),
      // Panel Bawah untuk Checkout (Hanya muncul jika isi keranjang tidak kosong)
      bottomNavigationBar: _cartItems.isEmpty
          ? null
          : Container(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 10,
                    offset: Offset(0, -3),
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  // Total Pembayaran terpusat
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Total Pembayaran',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 13,
                        ),
                      ),
                      Text(
                        _formatRupiah(_calculateTotal()),
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 19,
                          color: _primaryColor,
                        ),
                      ),
                    ],
                  ),
                  // Tombol Checkout
                  ElevatedButton(
                    onPressed: _selectedItemIds.isEmpty ? null : _checkout,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryColor,
                      disabledBackgroundColor: _primaryColor.withOpacity(0.4),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 36,
                        vertical: 14,
                      ),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(30),
                      ),
                    ),
                    child: const Text(
                      'Checkout',
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 15,
                      ),
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
