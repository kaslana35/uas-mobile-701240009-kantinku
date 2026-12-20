import 'package:kantinku/providers/cart_provider.dart';
import 'package:kantinku/providers/menu_provider.dart';
import 'package:kantinku/providers/stall_provider.dart';
import 'package:kantinku/repositories/menu_repository.dart';
import 'package:kantinku/screens/main_shell.dart';
import 'package:kantinku/screens/manage_menu_screen.dart';
import 'package:kantinku/screens/menu_detail_screen.dart';
import 'package:kantinku/screens/order_summary_screen.dart';
import 'package:kantinku/screens/manage_stall_screen.dart';
import 'package:kantinku/services/local_db_service.dart';
import 'package:kantinku/services/remote_api_service.dart';
import 'package:kantinku/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final local = LocalDbService();
  await local.init(); // tabel SQLite terbentuk sebelum UI dipakai

  final repository = MenuRepository(
    local: local,
    remote: RemoteApiService(),
  );
  runApp(KantinKuApp(repository: repository));
}

class KantinKuApp extends StatelessWidget {
  final MenuRepository repository;

  const KantinKuApp({super.key, required this.repository});

  static final Map<String, WidgetBuilder> appRoutes = {
    '/': (context) => const MainShell(initialIndex: 0),
    '/menu': (context) => const MenuDetailScreen(),
    '/cart': (context) => const MainShell(initialIndex: 1),
    '/order-summary': (context) => const OrderSummaryScreen(),
    '/orders': (context) => const MainShell(initialIndex: 2),
    '/manage-menu': (context) => const ManageMenuScreen(),
    '/manage-stalls': (context) => const ManageStallScreen(),
    '/profile': (context) => const MainShell(initialIndex: 3),
  };

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => StallProvider(repository)..load()),
        ChangeNotifierProvider(create: (_) => MenuProvider(repository)..load()),
        ChangeNotifierProvider(create: (_) => CartProvider(repository)),
      ],
      child: MaterialApp(
        title: 'KantinKu',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        initialRoute: '/',
        routes: appRoutes,
      ),
    );
  }
}
