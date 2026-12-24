import 'package:kantinku/providers/auth_provider.dart';
import 'package:kantinku/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// Halaman profil statis (tanpa login untuk Mahasiswa) sekaligus pintu masuk
/// mode pengelola yang memerlukan login.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final user = auth.user;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil')),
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
            'Katalog menu kantin — alur self-order',
            textAlign: TextAlign.center,
            style: TextStyle(color: AppTheme.mutedCocoa, fontSize: 13),
          ),
          const SizedBox(height: 24),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('NIM: 701240009'),
                  const SizedBox(height: 6),
                  const Text('Kelas: SI 5'),
                  const SizedBox(height: 6),
                  const Text('Versi aplikasi: 1.0.0'),
                  const SizedBox(height: 6),
                  Text(user == null
                      ? 'Status: Pembeli (tanpa login)'
                      : 'Login sebagai: ${user.displayName} (${user.role})'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          if (user == null)
            FilledButton.icon(
              onPressed: () => Navigator.of(context).pushNamed('/login'),
              icon: const Icon(Icons.login),
              label: const Text('Login Pengelola'),
            )
          else
            OutlinedButton.icon(
              onPressed: () => auth.logout(),
              icon: const Icon(Icons.logout),
              label: const Text('Logout'),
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
          if (user?.isAdmin ?? false)
            Card(
              child: ListTile(
                leading: const Icon(Icons.storefront_rounded,
                    color: AppTheme.terracotta),
                title: const Text('Kelola Lapak'),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).pushNamed('/manage-stalls'),
              ),
            ),
          if (user != null && !user.isAdmin)
            const Padding(
              padding: EdgeInsets.only(top: 8),
              child: Text(
                'Kelola Lapak hanya untuk Admin Kantin.',
                style: TextStyle(fontSize: 12, color: AppTheme.mutedCocoa),
              ),
            ),
        ],
      ),
    );
  }
}
