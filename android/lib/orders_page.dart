import 'package:flutter/material.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'core/constants/api_constants.dart';
import 'order_detail_page.dart';

class OrdersPage extends StatefulWidget {
  const OrdersPage({super.key});

  @override
  State<OrdersPage> createState() => _OrdersPageState();
}

class _OrdersPageState extends State<OrdersPage> {
  static const _primaryColor = Color(0xFFF16453);
  static const _bgColor = Color(0xFFFDF1E7);

  final Dio _dio = Dio();
  List<dynamic> _orders = [];
  bool _isLoading = true;
  String _errorMessage = '';

  // null = tab "Semua"
  String? _selectedStatus;

  final List<Map<String, String?>> _tabs = const [
    {'label': 'Semua', 'value': null},
    {'label': 'Pending', 'value': 'PENDING'},
    {'label': 'Diproses', 'value': 'DIPROSES'},
    {'label': 'Selesai', 'value': 'SELESAI'},
  ];

  @override
  void initState() {
    super.initState();
    _fetchOrders();
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('jwt_token');
  }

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

  void _onTabSelected(String? status) {
    if (_selectedStatus == status) return;
    setState(() {
      _selectedStatus = status;
    });
    _fetchOrders();
  }

  void _openDetail(String orderId) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => OrderDetailPage(orderId: orderId),
      ),
    );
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

  static const List<String> _monthsId = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'Mei',
    'Jun',
    'Jul',
    'Agu',
    'Sep',
    'Okt',
    'Nov',
    'Des',
  ];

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

  Map<String, Color> _statusColors(String status) {
    switch (status) {
      case 'PENDING':
        return {'bg': const Color(0xFFF7E4A8), 'fg': const Color(0xFF8A6D1D)};
      case 'DIPROSES':
        return {'bg': const Color(0xFFBCEAE2), 'fg': const Color(0xFF15746A)};
      case 'SELESAI':
        return {'bg': const Color(0xFFC7EAC9), 'fg': const Color(0xFF1F7A32)};
      default:
        return {'bg': Colors.grey.shade300, 'fg': Colors.grey.shade800};
    }
  }

  Widget _buildActionButton(String status, String orderId) {
    switch (status) {
      case 'PENDING':
        return ElevatedButton(
          onPressed: () => _openDetail(orderId),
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
      case 'DIPROSES':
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
      case 'SELESAI':
        return ElevatedButton(
          onPressed: () => _openDetail(orderId),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF1F6E52),
            foregroundColor: Colors.white,
            elevation: 0,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(24),
            ),
          ),
          child: const Text(
            'Beri Ulasan',
            style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12.5),
          ),
        );
      default:
        return OutlinedButton(
          onPressed: () => _openDetail(orderId),
          child: const Text('Lihat Detail'),
        );
    }
  }

  Widget _buildOrderCard(dynamic order) {
    final status = order['status']?.toString() ?? '';
    final colors = _statusColors(status);
    final items = (order['items'] as List?) ?? [];
    final firstItem = items.isNotEmpty ? items.first : null;
    final variant = firstItem?['variant'] ?? {};
    final product = variant['product'] ?? {};
    final imageUrl = _getImageUrl(product['imageUrl']?.toString());
    final orderId = order['id']?.toString() ?? '';
    debugPrint(
      'Order $orderId -> product.imageUrl raw: ${product['imageUrl']}, computed url: $imageUrl',
    );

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
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _formatDate(order['createdAt']?.toString()),
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        product['name']?.toString() ?? 'No Name',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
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
                _buildActionButton(status, orderId),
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
