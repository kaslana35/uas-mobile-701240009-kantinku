import 'package:material_ui/material_ui.dart';
import 'package:kantinku/theme/app_theme.dart';

/// Drawer dengan dua peran yang dipisahkan divider, tanpa login.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  void _navigate(BuildContext context, String route) {
    final navigator = Navigator.of(context);
    navigator.pop();
    navigator.pushNamed(route);
  }

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          DrawerHeader(
            decoration: const BoxDecoration(color: AppTheme.terracotta),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: const [
                Icon(Icons.storefront_rounded, color: Colors.white, size: 44),
                SizedBox(height: 12),
                Text(
                  'KantinKu',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Katalog Menu Kantin',
                  style: TextStyle(color: Color(0xFFF6DED2), fontSize: 13),
                ),
              ],
            ),
          ),
          _sectionLabel('Mode Pembeli (Mahasiswa)'),
          _item(
            context: context,
            icon: Icons.restaurant_menu_rounded,
            label: 'Katalog Menu',
            route: '/',
          ),
          _item(
            context: context,
            icon: Icons.shopping_bag_outlined,
            label: 'Keranjang Saya',
            route: '/cart',
          ),
          _item(
            context: context,
            icon: Icons.history_rounded,
            label: 'Riwayat Pesanan',
            route: '/orders',
          ),
          const Divider(),
          _sectionLabel('Mode Pengelola (Admin)'),
          _item(
            context: context,
            icon: Icons.admin_panel_settings_outlined,
            label: 'Kelola Menu',
            route: '/manage-menu',
          ),
          const Divider(),
          const AboutListTile(
            icon: Icon(Icons.info_outline),
            applicationName: 'KantinKu',
            applicationVersion: '1.0.0',
            aboutBoxChildren: [
              Text('Aplikasi katalog menu kantin offline-first.'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sectionLabel(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 14, 16, 2),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.bold,
          color: AppTheme.mutedCocoa,
        ),
      ),
    );
  }

  Widget _item({
    required BuildContext context,
    required IconData icon,
    required String label,
    required String route,
  }) {
    return ListTile(
      leading: Icon(icon, color: AppTheme.terracotta),
      title: Text(label),
      onTap: () => _navigate(context, route),
    );
  }
}
