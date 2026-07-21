import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:dio/dio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/constants/api_constants.dart';
import 'core/utils/app_toast.dart';

/// Halaman Pembayaran Kreatif (PaymentPage) untuk memproses e-wallet (GOPAY, OVO, DANA, SHOPEEPAY).
/// Menampilkan tema visual dinamis yang berubah sesuai brand e-wallet, timer hitung mundur,
/// simulasi interaktif (QR code/input PIN), dan memperbarui status pesanan menjadi DIPROSES.
class PaymentPage extends StatefulWidget {
  final Map<String, dynamic> order;

  const PaymentPage({super.key, required this.order});

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> with SingleTickerProviderStateMixin {
  late String _orderId;
  late String _paymentMethod;
  late double _totalPrice;

  // State untuk timer hitung mundur
  Timer? _countdownTimer;
  int _secondsRemaining = 900; // 15 menit

  // State untuk input dan interaksi
  final TextEditingController _phoneController = TextEditingController();
  bool _isProcessing = false;
  bool _isSuccess = false;
  String _pinText = '';

  // Animasi untuk success pop-up
  late AnimationController _successAnimController;
  late Animation<double> _scaleAnimation;

  @override
  void initState() {
    super.initState();
    _orderId = widget.order['id']?.toString() ?? '';
    _paymentMethod = widget.order['paymentMethod']?.toString() ?? 'GOPAY';
    _totalPrice = double.tryParse(widget.order['totalPrice']?.toString() ?? '0') ?? 0;

    final createdAtStr = widget.order['createdAt'] as String?;
    if (createdAtStr != null) {
      final createdAt = DateTime.parse(createdAtStr).toLocal();
      final now = DateTime.now();
      final diffSeconds = now.difference(createdAt).inSeconds;
      _secondsRemaining = 900 - diffSeconds;
      if (_secondsRemaining < 0) {
        _secondsRemaining = 0;
      }
    } else {
      _secondsRemaining = 900;
    }

    _startTimer();

    _successAnimController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    _scaleAnimation = CurvedAnimation(
      parent: _successAnimController,
      curve: Curves.elasticOut,
    );
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    _phoneController.dispose();
    _successAnimController.dispose();
    super.dispose();
  }

  // Mulai timer hitung mundur 15 menit
  void _startTimer() {
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (mounted) {
        setState(() {
          if (_secondsRemaining > 0) {
            _secondsRemaining--;
          } else {
            _countdownTimer?.cancel();
            if (mounted) {
              AppToast.warning(context, 'Waktu pembayaran telah habis.');
            }
          }
        });
      }
    });
  }

  String _getFormattedTimer() {
    final minutes = (_secondsRemaining ~/ 60).toString().padLeft(2, '0');
    final seconds = (_secondsRemaining % 60).toString().padLeft(2, '0');
    return '$minutes:$seconds';
  }

  // Mendapatkan skema warna dan detail aset berdasarkan jenis e-wallet
  Map<String, dynamic> _getWalletTheme() {
    switch (_paymentMethod.toUpperCase()) {
      case 'GOPAY':
        return {
          'name': 'GoPay',
          'primary': const Color(0xFF00AA13),
          'bgColor': const Color(0xFFE8F6EA),
          'logoText': 'go pay',
          'useQR': true,
          'instruction': 'Pindai kode QR GoPay di bawah menggunakan aplikasi Gojek Anda.',
        };
      case 'OVO':
        return {
          'name': 'OVO',
          'primary': const Color(0xFF4C2A86),
          'bgColor': const Color(0xFFF3EDF8),
          'logoText': 'ovo',
          'useQR': false,
          'instruction': 'Masukkan nomor HP Anda yang terdaftar di OVO untuk menerima push notification.',
        };
      case 'DANA':
        return {
          'name': 'DANA',
          'primary': const Color(0xFF118EEA),
          'bgColor': const Color(0xFFE7F3FD),
          'logoText': 'DANA',
          'useQR': false,
          'instruction': 'Masukkan nomor HP DANA Anda untuk memverifikasi transaksi pembayaran.',
        };
      case 'SHOPEEPAY':
        return {
          'name': 'ShopeePay',
          'primary': const Color(0xFFEE4D2D),
          'bgColor': const Color(0xFFFDF0ED),
          'logoText': 'ShopeePay',
          'useQR': true,
          'instruction': 'Pindai kode QR ShopeePay menggunakan aplikasi Shopee Anda.',
        };
      default:
        return {
          'name': 'E-Wallet',
          'primary': const Color(0xFFF16453),
          'bgColor': const Color(0xFFFDF1E7),
          'logoText': 'Wallet',
          'useQR': true,
          'instruction': 'Lakukan pembayaran menggunakan e-wallet pilihan Anda.',
        };
    }
  }

  String _formatRupiah(double value) {
    final intValue = value.round();
    final str = intValue.toString();
    final buffer = StringBuffer();
    for (int i = 0; i < str.length; i++) {
      final remaining = str.length - i;
      if (i > 0 && remaining % 3 == 0) buffer.write('.');
      buffer.write(str[i]);
    }
    return 'Rp ${buffer.toString()}';
  }

  void _copyToClipboard(String text, String label) {
    Clipboard.setData(ClipboardData(text: text));
    AppToast.info(context, '$label berhasil disalin ke clipboard');
  }

  Future<String?> _getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('jwt_token');
  }

  // Panggil API backend untuk memproses status bayar
  Future<void> _processPaymentApi() async {
    setState(() {
      _isProcessing = true;
    });

    try {
      final token = await _getToken();
      final dio = ApiConstants.getDio();

      final response = await dio.post(
        '${ApiConstants.baseUrl}/orders/$_orderId/pay',
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );

      if (response.statusCode == 200 && response.data['success'] == true) {
        if (mounted) {
          setState(() {
            _isProcessing = false;
            _isSuccess = true;
          });
          _successAnimController.forward();
        }
      } else {
        throw Exception(response.data['message'] ?? 'Gagal memperbarui status pembayaran');
      }
    } on DioException catch (e) {
      if (mounted) {
        setState(() {
          _isProcessing = false;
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
          _isProcessing = false;
        });
        AppToast.error(context, e.toString());
      }
    }
  }

  // Menampilkan dialog input PIN untuk OVO/DANA
  void _showPinDialog(Map<String, dynamic> theme) {
    if (_phoneController.text.trim().isEmpty) {
      AppToast.warning(context, 'Masukkan nomor telepon terlebih dahulu');
      return;
    }

    setState(() {
      _pinText = '';
    });

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              height: MediaQuery.of(context).size.height * 0.75,
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Container(
                    width: 48,
                    height: 5,
                    decoration: BoxDecoration(
                      color: Colors.grey.shade300,
                      borderRadius: BorderRadius.circular(10),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Masukkan PIN Keamanan ${theme['name']}',
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Demi keamanan Anda, masukkan PIN transaksi e-wallet Anda.',
                    style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 36),
                  
                  // PIN Dots
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(6, (index) {
                      final active = index < _pinText.length;
                      return Container(
                        margin: const EdgeInsets.symmetric(horizontal: 10),
                        width: 18,
                        height: 18,
                        decoration: BoxDecoration(
                          color: active ? theme['primary'] as Color : Colors.grey.shade200,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: active ? theme['primary'] as Color : Colors.grey.shade300,
                            width: 1.5,
                          ),
                        ),
                      );
                    }),
                  ),
                  const SizedBox(height: 48),

                  // Custom Keypad
                  Expanded(
                    child: GridView.builder(
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        childAspectRatio: 1.4,
                      ),
                      itemCount: 12,
                      itemBuilder: (context, index) {
                        Widget keyWidget;
                        if (index == 9) {
                          // Clear key
                          keyWidget = IconButton(
                            onPressed: () {
                              if (_pinText.isNotEmpty) {
                                setModalState(() {
                                  _pinText = _pinText.substring(0, _pinText.length - 1);
                                });
                              }
                            },
                            icon: const Icon(Icons.backspace_outlined, size: 22),
                          );
                        } else if (index == 10) {
                          // Zero key
                          keyWidget = _buildNumButton('0', theme['primary'] as Color, () {
                            if (_pinText.length < 6) {
                              setModalState(() {
                                _pinText += '0';
                              });
                            }
                          });
                        } else if (index == 11) {
                          // Confirm check key
                          keyWidget = IconButton(
                            onPressed: () {
                              if (_pinText.length == 6) {
                                Navigator.pop(context); // Tutup modal
                                _processPaymentApi(); // Jalankan API bayar
                              } else {
                                if (mounted) {
                                  AppToast.warning(context, 'Masukkan 6 digit PIN secara lengkap');
                                }
                              }
                            },
                            icon: Icon(Icons.check_circle, size: 36, color: theme['primary'] as Color),
                          );
                        } else {
                          // Numbers 1-9
                          final numValue = (index + 1).toString();
                          keyWidget = _buildNumButton(numValue, theme['primary'] as Color, () {
                            if (_pinText.length < 6) {
                              setModalState(() {
                                _pinText += numValue;
                              });
                              if (_pinText.length == 6) {
                                // Auto submit
                                final navigator = Navigator.of(context);
                                Future.delayed(const Duration(milliseconds: 200), () {
                                  navigator.pop();
                                  _processPaymentApi();
                                });
                              }
                            }
                          });
                        }

                        return Center(child: keyWidget);
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildNumButton(String num, Color primaryColor, VoidCallback onTap) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(40),
        child: Container(
          width: 60,
          height: 60,
          alignment: Alignment.center,
          child: Text(
            num,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = _getWalletTheme();
    final primaryColor = theme['primary'] as Color;
    final bgColor = theme['bgColor'] as Color;
    final useQR = theme['useQR'] as bool;

    return Stack(
      children: [
        Scaffold(
          backgroundColor: const Color(0xFFFDF1E7),
          appBar: AppBar(
            backgroundColor: const Color(0xFFFDF1E7),
            elevation: 0,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.black87),
              onPressed: () => Navigator.pop(context, false),
            ),
            title: Text(
              'Pembayaran ${theme['name']}',
              style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.black87),
            ),
            centerTitle: false,
          ),
          body: _secondsRemaining <= 0
              ? _buildExpiredScreen()
              : SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Timer Hitung Mundur Banner
                      Container(
                        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                        decoration: BoxDecoration(
                          color: const Color(0xFFFDF0E6),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: primaryColor.withValues(alpha: 0.3), width: 1),
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Row(
                              children: [
                                Icon(Icons.timer_outlined, color: primaryColor, size: 20),
                                const SizedBox(width: 10),
                                const Text(
                                  'Selesaikan Pembayaran Dalam',
                                  style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                                ),
                              ],
                            ),
                            Text(
                              _getFormattedTimer(),
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.bold,
                                color: primaryColor,
                                fontFamily: 'monospace',
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Card Rincian Tagihan
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.03),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Header Brand
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'TOTAL TAGIHAN',
                                      style: TextStyle(
                                        color: Colors.grey,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.bold,
                                        letterSpacing: 0.5,
                                      ),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      _formatRupiah(_totalPrice),
                                      style: TextStyle(
                                        color: primaryColor,
                                        fontWeight: FontWeight.bold,
                                        fontSize: 22,
                                      ),
                                    ),
                                  ],
                                ),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: bgColor,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Text(
                                    theme['logoText'] as String,
                                    style: TextStyle(
                                      color: primaryColor,
                                      fontWeight: FontWeight.w900,
                                      fontSize: 14,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const Divider(height: 32),

                            // ID Transaksi
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text(
                                      'ID PESANAN',
                                      style: TextStyle(color: Colors.grey, fontSize: 10),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      _orderId.length > 18 ? '${_orderId.substring(0, 18)}...' : _orderId,
                                      style: const TextStyle(
                                        fontFamily: 'monospace',
                                        fontSize: 13.5,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                                InkWell(
                                  onTap: () => _copyToClipboard(_orderId, 'ID Pesanan'),
                                  borderRadius: BorderRadius.circular(10),
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: Colors.grey.shade50,
                                      border: Border.all(color: Colors.grey.shade200),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(Icons.copy, size: 14, color: Colors.grey.shade700),
                                        const SizedBox(width: 4),
                                        Text(
                                          'Salin',
                                          style: TextStyle(fontSize: 11, color: Colors.grey.shade700),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Card Metode Interaksi
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(22),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.03),
                              blurRadius: 10,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Text(
                              'PETUNJUK PEMBAYARAN',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey.shade500,
                                letterSpacing: 0.5,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              theme['instruction'] as String,
                              style: TextStyle(
                                color: Colors.grey.shade700,
                                fontSize: 13,
                                height: 1.4,
                              ),
                              textAlign: TextAlign.center,
                            ),
                            const SizedBox(height: 24),

                            if (useQR) ...[
                              // Tampilan Mock QR Code dengan elemen ornamen estetik
                              Container(
                                width: 190,
                                height: 190,
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  borderRadius: BorderRadius.circular(16),
                                  border: Border.all(color: Colors.grey.shade200, width: 2),
                                ),
                                padding: const EdgeInsets.all(12),
                                child: Stack(
                                  children: [
                                    // Sudut Ornamen QR
                                    _qrCorner(top: 0, left: 0, isRight: false, isBottom: false, color: primaryColor),
                                    _qrCorner(top: 0, right: 0, isRight: true, isBottom: false, color: primaryColor),
                                    _qrCorner(bottom: 0, left: 0, isRight: false, isBottom: true, color: primaryColor),
                                    _qrCorner(bottom: 0, right: 0, isRight: true, isBottom: true, color: primaryColor),

                                    // Mock QR Code pattern inside
                                    Center(
                                      child: SizedBox(
                                        width: 140,
                                        height: 140,
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                          children: List.generate(14, (rIndex) {
                                            return Row(
                                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                              children: List.generate(14, (cIndex) {
                                                // Pola acak yang mensimulasikan QR Code
                                                final isFilled = (rIndex < 4 && cIndex < 4) ||
                                                    (rIndex < 4 && cIndex > 9) ||
                                                    (rIndex > 9 && cIndex < 4) ||
                                                    ((rIndex + cIndex) % 3 == 0) ||
                                                    ((rIndex * cIndex) % 5 == 2);
                                                return Container(
                                                  width: 8,
                                                  height: 8,
                                                  color: isFilled ? Colors.black87 : Colors.transparent,
                                                );
                                              }),
                                            );
                                          }),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 28),

                              // Tombol Geser Konfirmasi (Simulasi interaksi kreatif)
                              _buildSliderButton(primaryColor),
                            ] else ...[
                              // Tampilan Form Input HP untuk OVO/DANA
                              TextField(
                                controller: _phoneController,
                                keyboardType: TextInputType.phone,
                                style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                                decoration: InputDecoration(
                                  prefixIcon: Icon(Icons.phone_iphone, color: primaryColor),
                                  hintText: '081xxxxxxxxx',
                                  labelText: 'Nomor HP Terdaftar',
                                  labelStyle: TextStyle(color: Colors.grey.shade600, fontSize: 13),
                                  filled: true,
                                  fillColor: Colors.grey.shade50,
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: BorderSide(color: primaryColor, width: 1.5),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: BorderSide(color: Colors.grey.shade200),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 24),
                              
                              // Tombol Bayar
                              SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: () => _showPinDialog(theme),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: primaryColor,
                                    foregroundColor: Colors.white,
                                    padding: const EdgeInsets.symmetric(vertical: 16),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                                    elevation: 0,
                                  ),
                                  child: const Text(
                                    'Kirim Permintaan Bayar',
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
        ),

        // Indikator Loading Transaksi
        if (_isProcessing)
          Container(
            color: Colors.black.withValues(alpha: 0.5),
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    CircularProgressIndicator(color: primaryColor),
                    const SizedBox(height: 18),
                    const Text(
                      'Memproses Pembayaran...',
                      style: TextStyle(fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Jangan tutup aplikasi ini.',
                      style: TextStyle(color: Colors.grey.shade500, fontSize: 12),
                    ),
                  ],
                ),
              ),
            ),
          ),

        // Pop Up Sukses dengan Confetti/Efek Animasi elasticOut
        if (_isSuccess)
          _buildSuccessOverlay(primaryColor),
      ],
    );
  }

  // Sudut ornamen QR code helper
  Widget _qrCorner({
    double? top,
    double? bottom,
    double? left,
    double? right,
    required bool isRight,
    required bool isBottom,
    required Color color,
  }) {
    return Positioned(
      top: top,
      bottom: bottom,
      left: left,
      right: right,
      child: SizedBox(
        width: 26,
        height: 26,
        child: Stack(
          children: [
            Positioned(
              top: isBottom ? null : 0,
              bottom: isBottom ? 0 : null,
              left: isRight ? null : 0,
              right: isRight ? 0 : null,
              child: Container(
                width: 26,
                height: 4,
                color: color,
              ),
            ),
            Positioned(
              top: isBottom ? null : 0,
              bottom: isBottom ? 0 : null,
              left: isRight ? null : 0,
              right: isRight ? 0 : null,
              child: Container(
                width: 4,
                height: 26,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Slider untuk konfirmasi bayar QR (Simulasi yang fun)
  Widget _buildSliderButton(Color color) {
    return PetshopSliderButton(
      color: color,
      onConfirmation: _processPaymentApi,
    );
  }

  Widget _buildExpiredScreen() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.hourglass_disabled_rounded, color: Colors.grey.shade400, size: 80),
            const SizedBox(height: 24),
            const Text(
              'Waktu Pembayaran Habis',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Text(
              'Maaf, batas waktu 15 menit untuk menyelesaikan pembayaran telah kedaluwarsa. Silakan lakukan checkout kembali.',
              style: TextStyle(color: Colors.grey.shade600, fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 36),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pop(context, false),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFF16453),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                  elevation: 0,
                ),
                child: const Text('Kembali ke Pesanan Saya', style: TextStyle(fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Visual Overlay ketika pembayaran sukses
  Widget _buildSuccessOverlay(Color primaryColor) {
    return Container(
      color: Colors.black.withValues(alpha: 0.65),
      child: ScaleTransition(
        scale: _scaleAnimation,
        child: Center(
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 32),
            padding: const EdgeInsets.all(28),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(24),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Animated Bouncy Checkmark
                Container(
                  width: 90,
                  height: 90,
                  decoration: const BoxDecoration(
                    color: Color(0xFFE8F6EA),
                    shape: BoxShape.circle,
                  ),
                  child: const Center(
                    child: Icon(
                      Icons.check_circle_rounded,
                      size: 60,
                      color: Color(0xFF1F8A5E),
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                const Text(
                  'Pembayaran Sukses!',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Terima kasih! Pembayaran Anda sebesar ${_formatRupiah(_totalPrice)} berhasil dikonfirmasi. Status pesanan Anda sekarang sedang diproses.',
                  style: TextStyle(
                    color: Colors.grey.shade600,
                    fontSize: 13,
                    height: 1.5,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),

                // Button back
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton(
                    onPressed: () {
                      Navigator.pop(context, true); // Pop dengan status sukses = true
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFF16453),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
                      elevation: 0,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: const [
                        Text('Lihat Pesanan', style: TextStyle(fontWeight: FontWeight.bold)),
                        SizedBox(width: 6),
                        Icon(Icons.arrow_forward, size: 18),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// SliderButton kustom untuk pembayaran e-wallet.
/// Dibuat terpisah sebagai StatefulWidget untuk menjaga kestabilan posisi drag
/// dan tidak terpengaruh oleh event refresh parent widget (seperti detak countdown timer).
class PetshopSliderButton extends StatefulWidget {
  final Color color;
  final VoidCallback onConfirmation;

  const PetshopSliderButton({
    super.key,
    required this.color,
    required this.onConfirmation,
  });

  @override
  State<PetshopSliderButton> createState() => _PetshopSliderButtonState();
}

class _PetshopSliderButtonState extends State<PetshopSliderButton>
    with SingleTickerProviderStateMixin {
  double _dragPosition = 0.0;
  late AnimationController _animController;
  Animation<double>? _slideAnimation;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const double buttonSize = 50.0;
    const double trackHeight = 60.0;
    const double padding = 4.0;

    return LayoutBuilder(
      builder: (context, constraints) {
        final double maxDragDistance = constraints.maxWidth - buttonSize - (padding * 2);

        return Container(
          width: double.infinity,
          height: trackHeight,
          decoration: BoxDecoration(
            color: Colors.grey.shade100,
            borderRadius: BorderRadius.circular(30),
            border: Border.all(color: Colors.grey.shade200),
          ),
          padding: const EdgeInsets.all(padding),
          child: Stack(
            children: [
              // Hint text
              const Center(
                child: Text(
                  'Geser Untuk Konfirmasi Bayar',
                  style: TextStyle(
                    color: Colors.black54,
                    fontWeight: FontWeight.bold,
                    fontSize: 13.5,
                  ),
                ),
              ),
              
              // Sliding button
              Positioned(
                left: _dragPosition,
                top: 0,
                bottom: 0,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: GestureDetector(
                  onHorizontalDragUpdate: (details) {
                    if (_animController.isAnimating) return;
                    setState(() {
                      _dragPosition += details.delta.dx;
                      if (_dragPosition < 0.0) _dragPosition = 0.0;
                      if (_dragPosition > maxDragDistance) _dragPosition = maxDragDistance;
                    });
                  },
                  onHorizontalDragEnd: (details) {
                    if (_dragPosition > maxDragDistance * 0.8) {
                      // Slide to end
                      setState(() {
                        _dragPosition = maxDragDistance;
                      });
                      widget.onConfirmation();
                    } else {
                      // Smoothly animate back to start
                      _slideAnimation = Tween<double>(
                        begin: _dragPosition,
                        end: 0.0,
                      ).animate(CurvedAnimation(
                        parent: _animController,
                        curve: Curves.easeOut,
                      ))
                        ..addListener(() {
                          setState(() {
                            _dragPosition = _slideAnimation!.value;
                          });
                        });
                      _animController.forward(from: 0.0);
                    }
                  },
                  child: Container(
                    width: buttonSize,
                    height: buttonSize,
                    decoration: BoxDecoration(
                      color: widget.color,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: widget.color.withValues(alpha: 0.35),
                          blurRadius: 4,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.double_arrow_rounded,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
            ],
          ),
        );
      },
    );
  }
}
