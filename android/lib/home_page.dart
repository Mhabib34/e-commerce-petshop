import 'dart:async';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/constants/api_constants.dart';
import 'product_detail_page.dart';

class _HomeColors {
  static const background = Color(0xFFFDF0E6);
  static const primary = Color(0xFFF16453);
  static const priceColor = Color(0xFFC0392B);
  static const subtitleText = Color(0xFF6E6E6E);
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final TextEditingController _searchController = TextEditingController();
  final Dio _dio = ApiConstants.getDio();
  Timer? _debounce;

  List<dynamic> _categories = [];
  List<dynamic> _products = [];
  String? _selectedCategoryId;
  String _userName = 'Pelanggan';

  bool _isLoadingCategories = true;
  bool _isLoadingProducts = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    _fetchUserName();
    _fetchCategories();
    _fetchProducts();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('jwt_token');
  }

  Future<void> _fetchUserName() async {
    try {
      final token = await _getToken();
      if (token == null) return;

      final response = await _dio.get(
        '${ApiConstants.baseUrl}/auth/me',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      if (response.statusCode == 200 && mounted) {
        final name = response.data['data']?['name'];
        if (name != null && name.toString().isNotEmpty) {
          setState(() {
            _userName = name.toString().split(' ').first;
          });
        }
      }
    } catch (e) {
      debugPrint('Gagal memuat profil: $e');
    }
  }

  Future<void> _fetchCategories() async {
    try {
      final response = await _dio.get('${ApiConstants.baseUrl}/categories');
      if (response.statusCode == 200 && mounted) {
        setState(() {
          _categories = response.data['data'];
          _isLoadingCategories = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching categories: $e');
      if (mounted) {
        setState(() => _isLoadingCategories = false);
      }
    }
  }

  Future<void> _fetchProducts({String query = ''}) async {
    setState(() {
      _isLoadingProducts = true;
      _errorMessage = '';
    });

    try {
      final Map<String, dynamic> queryParams = {};
      if (query.isNotEmpty) queryParams['search'] = query;
      if (_selectedCategoryId != null) {
        queryParams['categoryId'] = _selectedCategoryId;
      }

      final response = await _dio.get(
        '${ApiConstants.baseUrl}/products',
        queryParameters: queryParams,
      );

      if (response.statusCode == 200 && mounted) {
        setState(() {
          _products = response.data['data'];
          _isLoadingProducts = false;
        });
      }
    } catch (e) {
      debugPrint('Error fetching products: $e');
      if (mounted) {
        setState(() {
          _isLoadingProducts = false;
          _errorMessage = 'Gagal memuat produk. Silakan coba lagi.';
        });
      }
    }
  }

  // Debounce 500ms: baru fetch setelah user berhenti mengetik, biar hemat API call
  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _fetchProducts(query: query.trim());
    });
  }

  String _getImageUrl(String? rawPath) {
    if (rawPath == null || rawPath.isEmpty) return '';
    // Kalau backend sudah kirim full URL (http://... atau https://...), pakai apa adanya
    if (rawPath.startsWith('http://') || rawPath.startsWith('https://')) {
      return rawPath;
    }
    final serverUrl = ApiConstants.baseUrl.replaceAll('/api', '');
    // Kalau rawPath sudah diawali '/' (misal "/uploads/nama.png"), jangan tambah "/uploads/" lagi
    final path = rawPath.startsWith('/') ? rawPath : '/uploads/$rawPath';
    return '$serverUrl$path';
  }

  // Terima dynamic karena API kadang kirim price sebagai String, kadang num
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

  // Mapping ikon & warna kategori berdasarkan nama (fallback ke ikon generik)
  ({IconData icon, Color color}) _categoryVisual(String name) {
    final lower = name.toLowerCase();
    if (lower.contains('makan')) {
      return (icon: Icons.restaurant, color: const Color(0xFFF3C6BC));
    } else if (lower.contains('aksesoris') ||
        lower.contains('kalung') ||
        lower.contains('collar')) {
      return (icon: Icons.pets, color: const Color(0xFF7FD8C9));
    } else if (lower.contains('obat') || lower.contains('kesehatan')) {
      return (
        icon: Icons.medical_services_outlined,
        color: const Color(0xFFF3D98B),
      );
    } else if (lower.contains('mainan') || lower.contains('toy')) {
      return (
        icon: Icons.sports_baseball_outlined,
        color: const Color(0xFFF3B8D0),
      );
    } else if (lower.contains('kandang') || lower.contains('rumah')) {
      return (icon: Icons.house_outlined, color: const Color(0xFFF3C892));
    }
    return (icon: Icons.category_outlined, color: const Color(0xFFE0E0E0));
  }

  void _resetCategoryFilter() {
    setState(() => _selectedCategoryId = null);
    _fetchProducts(query: _searchController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _HomeColors.background,
      child: RefreshIndicator(
        onRefresh: () async {
          await Future.wait([
            _fetchCategories(),
            _fetchProducts(query: _searchController.text.trim()),
          ]);
        },
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            _buildHeader(),
            _buildSearchBar(),
            _buildPromoBanner(),
            _buildCategorySection(),
            _buildProductSection(),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
      child: Row(
        children: [
          const CircleAvatar(
            radius: 20,
            backgroundColor: Color(0xFFF3D9CC),
            child: Icon(Icons.person, color: Colors.white),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Halo, $_userName! 👋',
                  style: const TextStyle(
                    fontSize: 13,
                    color: _HomeColors.subtitleText,
                  ),
                ),
                const Text(
                  'Paw Patrol',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: _HomeColors.primary,
                  ),
                ),
              ],
            ),
          ),
          Stack(
            clipBehavior: Clip.none,
            children: [
              const Icon(Icons.notifications_outlined, size: 26),
              Positioned(
                right: 0,
                top: 0,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: Colors.red,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: TextField(
        controller: _searchController,
        onChanged: _onSearchChanged,
        decoration: InputDecoration(
          hintText: 'Cari makanan, mainan...',
          prefixIcon: const Icon(Icons.search, size: 20),
          suffixIcon: ValueListenableBuilder<TextEditingValue>(
            valueListenable: _searchController,
            builder: (context, value, _) {
              if (value.text.isEmpty) return const SizedBox.shrink();
              return IconButton(
                icon: const Icon(Icons.close, size: 18),
                onPressed: () {
                  _searchController.clear();
                  _onSearchChanged('');
                },
              );
            },
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding: const EdgeInsets.symmetric(vertical: 0),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(30),
            borderSide: BorderSide.none,
          ),
        ),
      ),
    );
  }

  Widget _buildPromoBanner() {
    final screenWidth = MediaQuery.of(context).size.width;
    final bannerWidth = screenWidth - 96;

    return SizedBox(
      height: 140,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        children: [
          _promoCard(
            width: bannerWidth,
            color: _HomeColors.primary,
            title: 'Diskon 50%\nuntuk Mainan Baru!',
            buttonText: 'Cek Sekarang',
            imagePath: 'assets/images/promo_banner_1.png',
          ),
          const SizedBox(width: 12),
          _promoCard(
            width: bannerWidth,
            color: const Color(0xFF3DB9A6),
            title: 'Gratis Ongkir\nuntuk Member Baru!',
            buttonText: 'Cek Sekarang',
            imagePath: 'assets/images/promo_banner_2.png',
          ),
        ],
      ),
    );
  }

  Widget _promoCard({
    required double width,
    required Color color,
    required String title,
    required String buttonText,
    required String imagePath,
  }) {
    return Container(
      width: width,
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
      ),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 15,
                  ),
                ),
                const SizedBox(height: 10),
                ElevatedButton(
                  onPressed: () {},
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: color,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(20),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: Text(buttonText, style: const TextStyle(fontSize: 12)),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.asset(
              imagePath,
              width: 90,
              height: 108,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) =>
                  const Icon(Icons.pets, color: Colors.white54, size: 48),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCategorySection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Kategori',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              GestureDetector(
                onTap: _resetCategoryFilter,
                child: const Text(
                  'Lihat Semua',
                  style: TextStyle(
                    fontSize: 13,
                    color: _HomeColors.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 78,
            child: _isLoadingCategories
                ? const Center(child: CircularProgressIndicator())
                : ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: _categories.length,
                    itemBuilder: (context, index) {
                      final category = _categories[index];
                      final categoryId = category['id'];
                      final categoryName = category['name'] ?? '';
                      final isSelected = _selectedCategoryId == categoryId;
                      final visual = _categoryVisual(categoryName);

                      return Padding(
                        padding: const EdgeInsets.only(right: 16),
                        child: GestureDetector(
                          onTap: () {
                            setState(() {
                              _selectedCategoryId = isSelected
                                  ? null
                                  : categoryId;
                            });
                            _fetchProducts(
                              query: _searchController.text.trim(),
                            );
                          },
                          child: Column(
                            children: [
                              Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  color: visual.color,
                                  shape: BoxShape.circle,
                                  border: isSelected
                                      ? Border.all(
                                          color: _HomeColors.primary,
                                          width: 2,
                                        )
                                      : null,
                                ),
                                child: Icon(visual.icon, color: Colors.white),
                              ),
                              const SizedBox(height: 6),
                              Text(
                                categoryName,
                                style: const TextStyle(fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildProductSection() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Produk Terlaris',
                style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
              ),
              const Icon(Icons.filter_list, size: 22),
            ],
          ),
          const SizedBox(height: 12),
          _isLoadingProducts
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator()),
                )
              : _errorMessage.isNotEmpty
              ? Padding(
                  padding: const EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: Text(_errorMessage)),
                )
              : _products.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: Text('Tidak ada produk ditemukan')),
                )
              : GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.68,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                  ),
                  itemCount: _products.length,
                  itemBuilder: (context, index) {
                    final product = _products[index];
                    final imageUrl = _getImageUrl(product['imageUrl']);

                    return Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) =>
                                  ProductDetailPage(product: product),
                            ),
                          );
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              height: 110,
                              width: double.infinity,
                              color: Colors.grey[100],
                              child: imageUrl.isNotEmpty
                                  ? CachedNetworkImage(
                                      imageUrl: imageUrl,
                                      fit: BoxFit.cover,
                                      placeholder: (context, url) =>
                                          const Center(
                                            child: SizedBox(
                                              width: 24,
                                              height: 24,
                                              child: CircularProgressIndicator(
                                                strokeWidth: 2,
                                              ),
                                            ),
                                          ),
                                      errorWidget: (context, url, error) {
                                        debugPrint(
                                          'Gagal load gambar: $url\nError: $error',
                                        );
                                        return const Icon(
                                          Icons.image_not_supported,
                                          color: Colors.grey,
                                        );
                                      },
                                    )
                                  : const Icon(
                                      Icons.pets,
                                      size: 40,
                                      color: Colors.grey,
                                    ),
                            ),
                            Expanded(
                              child: Padding(
                                padding: const EdgeInsets.all(10),
                                child: Stack(
                                  children: [
                                    Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          product['name'] ?? 'No Name',
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            fontWeight: FontWeight.w600,
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 4),
                                        Text(
                                          _formatRupiah(product['price']),
                                          style: const TextStyle(
                                            color: _HomeColors.priceColor,
                                            fontWeight: FontWeight.bold,
                                            fontSize: 13,
                                          ),
                                        ),
                                      ],
                                    ),
                                    Positioned(
                                      right: 0,
                                      bottom: 0,
                                      child: GestureDetector(
                                        onTap: () {
                                          Navigator.push(
                                            context,
                                            MaterialPageRoute(
                                              builder: (context) =>
                                                  ProductDetailPage(
                                                    product: product,
                                                  ),
                                            ),
                                          );
                                        },
                                        child: Container(
                                          width: 30,
                                          height: 30,
                                          decoration: const BoxDecoration(
                                            color: _HomeColors.primary,
                                            shape: BoxShape.circle,
                                          ),
                                          child: const Icon(
                                            Icons.add,
                                            color: Colors.white,
                                            size: 18,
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
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }
}
