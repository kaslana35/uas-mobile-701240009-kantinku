import 'package:kantinku/screens/cart_screen.dart';
import 'package:kantinku/screens/catalog_screen.dart';
import 'package:kantinku/screens/order_history_screen.dart';
import 'package:kantinku/screens/profile_screen.dart';
import 'package:kantinku/widgets/app_bottom_nav.dart';
import 'package:material_ui/material_ui.dart';

/// Satu Scaffold untuk 4 tab utama: pindah tab tanpa transisi & tanpa reset state.
class MainShell extends StatefulWidget {
  final int initialIndex;

  const MainShell({super.key, this.initialIndex = 0});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  late int _index;

  static const List<Widget> _pages = [
    CatalogScreen(),
    CartScreen(),
    OrderHistoryScreen(),
    ProfileScreen(),
  ];

  @override
  void initState() {
    super.initState();
    _index = widget.initialIndex;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: AppBottomNav(
        currentIndex: _index,
        onTap: (index) => setState(() => _index = index),
      ),
    );
  }
}
