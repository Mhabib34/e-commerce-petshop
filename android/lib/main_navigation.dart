import 'package:flutter/material.dart';
import 'home_page.dart';
import 'cart_page.dart';
import 'orders_page.dart';
import 'core/cart_notifier.dart';

class MainNavigation extends StatefulWidget {
  const MainNavigation({super.key});

  @override
  State<MainNavigation> createState() => _MainNavigationState();
}

class _MainNavigationState extends State<MainNavigation> {
  int _selectedIndex = 0;
  static const _primaryColor = Color(0xFFF16453);

  final List<Widget> _pages = const [
    HomePage(),
    CartPage(),
    OrdersPage(),
    Center(child: Text('Profil (segera hadir)')),
  ];

  @override
  void initState() {
    super.initState();
    // Sinkronkan badge cart begitu app dibuka
    CartNotifier.instance.refresh();
  }

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
    // Refresh badge tiap kali pindah tab, jaga-jaga ada perubahan dari halaman lain
    CartNotifier.instance.refresh();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      // Hanya izinkan app benar-benar keluar (pop) kalau sedang di tab Home (index 0).
      canPop: _selectedIndex == 0,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        // Kalau bukan di tab Home, tombol back Android akan
        // membawa user kembali ke tab Home dulu, bukan menutup app.
        setState(() {
          _selectedIndex = 0;
        });
        CartNotifier.instance.refresh();
      },
      child: Scaffold(
        body: SafeArea(child: _pages[_selectedIndex]),
        bottomNavigationBar: BottomNavigationBar(
          type: BottomNavigationBarType.fixed,
          currentIndex: _selectedIndex,
          onTap: _onItemTapped,
          selectedItemColor: _primaryColor,
          unselectedItemColor: Colors.grey,
          showUnselectedLabels: true,
          items: [
            const BottomNavigationBarItem(
              icon: Icon(Icons.home_outlined),
              activeIcon: Icon(Icons.home),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: ValueListenableBuilder<int>(
                valueListenable: CartNotifier.instance,
                builder: (context, count, _) {
                  return Badge(
                    label: Text('$count'),
                    isLabelVisible: count > 0,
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
            const BottomNavigationBarItem(
              icon: Icon(Icons.receipt_long_outlined),
              activeIcon: Icon(Icons.receipt_long),
              label: 'Orders',
            ),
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
