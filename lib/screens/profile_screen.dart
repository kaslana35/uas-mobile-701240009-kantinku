import 'package:kantinku/theme/app_theme.dart';
import 'package:kantinku/widgets/app_bottom_nav.dart';
import 'package:material_ui/material_ui.dart';

/// Halaman profil statis (tanpa login) sekaligus pintu masuk mode pengelola.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
      bottomNavigationBar: const AppBottomNav(currentIndex: 3),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        children: [
          const CircleAvatar(
            radius: 44,
            backgroundColor: AppTheme.terracotta,
            child: Icon(Icons.person_rounded, size: 52, color: Colors.white),
          ),
          const SizedBox(height: 16),
          const Text(
            'KantinKu',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 4),
          const Text(
            'Katalog menu kantin offline-first',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.mutedCocoa, fontSize: 13),
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text('NIM: 701240009'),
                  SizedBox(height: 6),
                  Text('Kelas: SI 5'),
                  SizedBox(height: 6),
                  Text('Versi aplikasi: 1.0.0'),
                  SizedBox(height: 6),
                  Text('Mode Pengelola: tanpa login'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          const Text(
            'Mode Pengelola',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.restaurant_menu_rounded,
                  color: AppTheme.terracotta),
              title: const Text('Kelola Menu'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).pushNamed('/manage-menu'),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.storefront_rounded,
                  color: AppTheme.terracotta),
              title: const Text('Kelola Lapak'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () => Navigator.of(context).pushNamed('/manage-stalls'),
            ),
          ),
        ],
      ),
    );
  }
}
