import 'package:kantinku/providers/auth_provider.dart';
import 'package:kantinku/providers/cart_provider.dart';
import 'package:kantinku/providers/menu_provider.dart';
import 'package:kantinku/providers/stall_provider.dart';
import 'package:kantinku/providers/table_provider.dart';
import 'package:kantinku/repositories/menu_repository.dart';
import 'package:kantinku/screens/main_shell.dart';
import 'package:kantinku/screens/menu_detail_screen.dart';
import 'package:kantinku/screens/order_summary_screen.dart';
import 'package:kantinku/services/remote_api_service.dart';
import 'package:kantinku/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final remote = RemoteApiService();
  final auth = AuthProvider(remote);
  await auth.restore();

  final repository = MenuRepository(remote: remote);
  runApp(KantinKuApp(repository: repository, authProvider: auth));
}

class KantinKuApp extends StatelessWidget {
  final MenuRepository repository;
  final AuthProvider? authProvider;

  const KantinKuApp({
    super.key,
    required this.repository,
    this.authProvider,
  });

  static Map<String, WidgetBuilder> routesFor(KantinKuApp app) => {
        '/': (context) => const MainShell(initialIndex: 0),
        '/menu': (context) => const MenuDetailScreen(),
        '/cart': (context) => const MainShell(initialIndex: 1),
        '/order-summary': (context) => const OrderSummaryScreen(),
        '/orders': (context) => const MainShell(initialIndex: 2),
      };

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>.value(
          value: authProvider ?? AuthProvider(repository.remote),
        ),
        ChangeNotifierProvider(create: (_) => StallProvider(repository)..load()),
        ChangeNotifierProvider(create: (_) => MenuProvider(repository)..load()),
        ChangeNotifierProvider(
          create: (_) => TableProvider(repository.remote)..load(),
        ),
        ChangeNotifierProvider(create: (_) => CartProvider(repository)),
      ],
      child: MaterialApp(
        title: 'KantinKu',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.light,
        initialRoute: '/',
        routes: routesFor(this),
      ),
    );
  }
}
