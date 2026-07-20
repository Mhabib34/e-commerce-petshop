import 'package:flutter/material.dart';
import 'home_page.dart';
import 'cart_page.dart';
import 'orders_page.dart';
import 'profile_page.dart';
import 'core/cart_notifier.dart';

/// [MainNavigation] adalah widget pembungkus navigasi utama aplikasi (Dashboard).
/// Widget ini menggunakan [BottomNavigationBar] untuk berpindah di antara 4 halaman utama:
/// Home, Cart, Orders, dan Profile, serta mengelola lencana (badge) jumlah keranjang secara global.
class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  // Indeks tab yang aktif saat ini (0: Home, 1: Cart, 2: Orders, 3: Profile)
  int _selectedIndex = 0;
  
  // Warna utama untuk tab yang dipilih
  static const _primaryColor = Color(0xFFF16453);

  // Daftar widget halaman yang sesuai dengan urutan tab navigasi bawah
  final List<Widget> _pages = const [
    HomePage(),
    CartPage(),
    OrdersPage(),
    ProfilePage(),
  ];

  @override
  void initState() {
    super.initState();
    // Sinkronkan dan ambil data jumlah item di keranjang dari API saat pertama kali masuk halaman navigasi utama
    CartNotifier.instance.refresh();
  }

  /// Memproses penekanan tombol tab pada BottomNavigationBar.
  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index; // Mengubah halaman yang aktif
    });
    // Melakukan refresh badge kuantitas keranjang setiap kali berpindah tab untuk memastikan data selalu sinkron
    CartNotifier.instance.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // [canPop] diatur true hanya jika pengguna berada di tab Home (index 0).
      // Ini berarti aplikasi tidak akan langsung ditutup jika tombol 'Back' Android ditekan di tab lain.
      canPop: _selectedIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        // Jika pengguna berada di luar tab Home (Cart/Orders/Profile) dan menekan tombol 'Back' Android,
        // alihkan halaman kembali ke tab Home (index 0) alih-alih keluar dari aplikasi.
        setState(() {
          _selectedIndex = 0;
        });
        CartNotifier.instance.refresh();
      },
      child: Scaffold(
        // Menampilkan halaman yang sesuai dengan indeks tab yang sedang dipilih
        body: SafeArea(child: _pages[_selectedIndex]),
        bottomNavigationBar: BottomNavigationBar(
          type: BottomNavigationBarType.fixed, // Mencegah pergeseran ukuran (shifting) saat tab dipilih
          currentIndex: _selectedIndex,
          onTap: _onItemTapped,
          selectedItemColor: _primaryColor,
          unselectedItemColor: Colors.grey,
          showUnselectedLabels: true,
          items: [
            // Tab 1: Home
            const BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: 'Home',
            ),
            
            // Tab 2: Cart (Keranjang Belanja) dilengkapi dengan Badge Dinamis
            BottomNavigationBarItem(
              icon: ValueListenableBuilder<int>(
                valueListenable: CartNotifier.instance, // Mendengarkan pembaruan kuantitas keranjang secara global
                builder: (context, count, _) {
                  return Badge(
                    label: Text('$count'),
                    isLabelVisible: count > 0, // Hanya menampilkan lencana jika isi keranjang > 0
                    child: const Icon(Icons.shopping_cart_outlined),
                  );
                },
              ),
              activeIcon: ValueListenableBuilder<int>(
                valueListenable: CartNotifier.instance,
                builder: (context, count, _) {
                  return Badge(
                    label: Text('$count'),
                    isLabelVisible: count > 0,
                    child: const Icon(Icons.shopping_cart),
                  );
                },
              ),
              label: 'Cart',
            ),
            
            // Tab 3: Orders (Riwayat Pesanan)
            const BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_outlined),
              activeIcon: Icon(Icons.receipt_long),
              label: 'Orders',
            ),
            
            // Tab 4: Profile (Profil Pengguna)
            const BottomNavigationBarItem(
              icon: Icon(Icons.person_outline),
              activeIcon: Icon(Icons.person),
              label: 'Profile',
            ),
          ],
        ),
      ),
    );
  }
}
