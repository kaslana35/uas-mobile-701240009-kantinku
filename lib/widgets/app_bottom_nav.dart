import 'package:kantinku/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

/// Navigasi utama versi mockup v1: Menu, Keranjang, Riwayat, Profil.
class AppBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int>? onTap;

  const AppBottomNav({
    super.key,
    required this.currentIndex,
    this.onTap,
  });

  static const List<String> routes = ['/', '/cart', '/orders', '/profile'];

  static void navigate(BuildContext context, int index) {
    if (index < 0 || index >= routes.length) return;
    Navigator.of(context).pushNamedAndRemoveUntil(routes[index], (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    return BottomNavigationBar(
      type: BottomNavigationBarType.fixed,
      currentIndex: currentIndex,
      selectedItemColor: AppTheme.terracotta,
      unselectedItemColor: AppTheme.mutedCocoa,
      showSelectedLabels: true,
      showUnselectedLabels: true,
      onTap: onTap ?? (index) => navigate(context, index),
      items: const [
        BottomNavigationBarItem(
          icon: Icon(Icons.restaurant_menu_rounded),
          label: 'Menu',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.shopping_bag_outlined),
          label: 'Keranjang',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.history_rounded),
          label: 'Riwayat',
        ),
        BottomNavigationBarItem(
          icon: Icon(Icons.person_outline),
          label: 'Profil',
        ),
      ],
    );
  }
}
