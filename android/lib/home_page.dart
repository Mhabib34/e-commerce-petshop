import 'dart:async';
import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shimmer/shimmer.dart';
import 'core/constants/api_constants.dart';
import 'product_detail_page.dart';

/// Halaman Home (Beranda) aplikasi Paw Patrol.
/// Halaman ini menampilkan nama sapaan pengguna, kotak pencarian produk, banner promosi,
/// daftar kategori produk, dan daftar produk terlaris.
/// Fitur unggulan:
/// - Pencarian dengan mekanisme debounce (hemat panggilan API).
/// - Filter produk berdasarkan kategori.
/// - Pull-to-refresh untuk memuat ulang data.

// ---- Palette warna khusus halaman Beranda ----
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
  // Controller untuk teks pencarian produk
  final TextEditingController _searchController = TextEditingController();
  
  // Instance Dio dari API Constants untuk request HTTP
  final Dio _dio = ApiConstants.getDio();
  
  // Timer untuk mendeteksi kapan pengguna selesai mengetik (Debouncing)
  Timer? _debounce;

  // State data utama dari backend
  List<dynamic> _categories = [];
  List<dynamic> _products = [];
  String? _selectedCategoryId; // ID kategori terpilih untuk filter, null jika 'Lihat Semua'
  String _userName = 'Pelanggan'; // Default sapaan jika gagal memuat nama

  // State pemuatan (loading) dan pesan error
  bool _isLoadingCategories = true;
  bool _isLoadingProducts = true;
  String _errorMessage = '';

  @override
  void initState() {
    super.initState();
    // Memulai pemuatan data dari server ketika halaman diinisialisasi
    _fetchUserName();
    _fetchCategories();
    _fetchProducts();
  }

  @override
  void dispose() {
    // Membebaskan controller dan mematikan timer debounce saat halaman dihancurkan
    _searchController.dispose();
    _debounce?.cancel();
    super.dispose();
  }

  /// Mengambil token JWT pengguna dari SharedPreferences.
  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('jwt_token');
  }

  /// Memuat profil pengguna saat ini untuk mendapatkan nama sapaan.
  Future<void> _fetchUserName() async {
    try {
      final token = await _getToken();
      if (token == null) return;

      // Request data user dari endpoint '/auth/me'
      final response = await _dio.get(
        '${ApiConstants.baseUrl}/auth/me',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      if (response.statusCode == 200 && mounted) {
        final name = response.data['data']?['name'];
        if (name != null && name.toString().isNotEmpty) {
          setState(() {
            // Ambil kata pertama dari nama lengkap pengguna sebagai sapaan panggilan
            _userName = name.toString().split(' ').first;
          });
        }
      }
    } catch (e) {
      debugPrint('Gagal memuat profil: $e');
    }
  }

  /// Memuat daftar kategori dari API.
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

  /// Memuat daftar produk dari API, mendukung filter teks pencarian dan kategori ID.
  Future<void> _fetchProducts({String query = ''}) async {
    setState(() {
      _isLoadingProducts = true;
      _errorMessage = '';
    });

    try {
      final Map<String, dynamic> queryParams = {};
      
      // Tambahkan parameter query jika ada input pencarian
      if (query.isNotEmpty) queryParams['search'] = query;
      
      // Tambahkan parameter filter kategori jika ada kategori yang dipilih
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

  /// Mekanisme Debounce 500ms: Hanya mengirim request pencarian ke API
  /// setelah pengguna berhenti mengetik selama 500 milidetik.
  /// Ini menghemat beban panggilan API server secara signifikan.
  void _onSearchChanged(String query) {
    if (_debounce?.isActive ?? false) _debounce!.cancel();
    _debounce = Timer(const Duration(milliseconds: 500), () {
      _fetchProducts(query: query.trim());
    });
  }

  /// Menyusun URL gambar penuh yang valid agar dapat diakses oleh library CachedNetworkImage.
  String _getImageUrl(String? rawPath) {
    if (rawPath == null || rawPath.isEmpty) return '';
    // Jika backend mengirimkan URL absolut (misal: dimulai dengan http/https), gunakan langsung
    if (rawPath.startsWith('http://') || rawPath.startsWith('https://')) {
      return rawPath;
    }
    // Gabungkan domain utama server dengan path relatif gambar
    final serverUrl = ApiConstants.baseUrl.replaceAll('/api', '');
    final path = rawPath.startsWith('/') ? rawPath : '/uploads/$rawPath';
    return '$serverUrl$path';
  }

  /// Mengonversi nilai harga (angka/teks) menjadi format mata uang Rupiah terformat (misal: Rp 125.000).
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
      // Sisipkan tanda titik setiap kelipatan ribuan dari belakang
      if (posFromRight > 1 && posFromRight % 3 == 1) buffer.write('.');
    }
    return 'Rp $buffer';
  }

  /// Menentukan warna latar belakang bulat dan ikon untuk kategori berdasarkan nama kategori.
  /// Memiliki fallback jika nama kategori tidak cocok dengan kata kunci bawaan.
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

  /// Mereset filter kategori yang dipilih dan menampilkan semua produk.
  void _resetCategoryFilter() {
    setState(() => _selectedCategoryId = null);
    _fetchProducts(query: _searchController.text.trim());
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _HomeColors.background,
      child: RefreshIndicator(
        // Pemicu aksi pull-to-refresh untuk memperbarui data kategori & produk secara bersamaan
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

  /// Membuat header bar atas yang berisi info avatar pengguna, sapaan halo, nama aplikasi, dan tombol notifikasi.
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
          // Tombol notifikasi dekoratif dengan lencana titik merah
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

  /// Membuat kotak teks input pencarian dengan ikon kaca pembesar dan tombol reset silang (jika sedang mengetik).
  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: TextField(
        controller: _searchController,
        onChanged: _onSearchChanged, // Hubungkan pencarian dengan penanganan debounce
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
                  _onSearchChanged(''); // Hapus pencarian dan muat ulang produk tanpa filter pencarian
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

  /// Membuat area banner promosi horizontal yang menarik secara visual.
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

  /// Konstruktor helper untuk widget kartu promosi.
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

  /// Membuat bilah kategori produk dengan list bulat horizontal.
  /// Menandai kategori yang sedang terpilih dengan garis batas luar berwarna merah/primary.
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
                onTap: _resetCategoryFilter, // Reset filter agar memuat seluruh kategori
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
                ? ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: 5,
                    itemBuilder: (context, index) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 16),
                        child: Column(
                          children: [
                            Shimmer.fromColors(
                              baseColor: Colors.grey[300]!,
                              highlightColor: Colors.grey[100]!,
                              child: Container(
                                width: 52,
                                height: 52,
                                decoration: const BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Shimmer.fromColors(
                              baseColor: Colors.grey[300]!,
                              highlightColor: Colors.grey[100]!,
                              child: Container(
                                width: 40,
                                height: 10,
                                color: Colors.white,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  )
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
                            // Toggle pemilihan kategori filter
                            setState(() {
                              _selectedCategoryId = isSelected
                                  ? null
                                  : categoryId;
                            });
                            // Ambil ulang produk sesuai filter kategori terpilih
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

  /// Membuat area grid produk. Mengatur tampilan berdasarkan status pemuatan data,
  /// penanganan error koneksi, atau kondisi jika data produk kosong.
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
              ? GridView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    childAspectRatio: 0.68,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                  ),
                  itemCount: 4,
                  itemBuilder: (context, index) {
                    return Shimmer.fromColors(
                      baseColor: Colors.grey[300]!,
                      highlightColor: Colors.grey[100]!,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(16),
                        ),
                      ),
                    );
                  },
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
                  shrinkWrap: true, // Membatasi ukuran GridView agar sesuai tinggi kontennya di ListView parent
                  physics: const NeverScrollableScrollPhysics(), // Matikan scroll internal GridView agar menyatu dengan scroll halaman utama
                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2, // 2 produk per baris
                    childAspectRatio: 0.68, // Proporsi lebar dibanding tinggi kartu produk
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
                          // Buka halaman detail produk ketika kartu diklik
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
                            // Gambar Produk
                            Container(
                              height: 110,
                              width: double.infinity,
                              color: Colors.grey[100],
                              child: imageUrl.isNotEmpty
                                  ? CachedNetworkImage(
                                      imageUrl: imageUrl,
                                      fit: BoxFit.cover,
                                      placeholder: (context, url) =>
                                          Shimmer.fromColors(
                                            baseColor: Colors.grey[300]!,
                                            highlightColor: Colors.grey[100]!,
                                            child: Container(
                                              width: double.infinity,
                                              height: double.infinity,
                                              color: Colors.white,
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
                            // Info Detail Produk (Nama, Harga, dan Tombol Tambah ke Keranjang)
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
                                    // Tombol Bulat Tambah ke Keranjang (memicu navigasi ke Detail Produk)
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
