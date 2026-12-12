import 'package:material_ui/material_ui.dart';
import 'package:kantinku/screens/cart_screen.dart';
import 'package:kantinku/screens/catalog_screen.dart';
import 'package:kantinku/screens/manage_menu_screen.dart';
import 'package:kantinku/screens/menu_detail_screen.dart';
import 'package:kantinku/screens/order_history_screen.dart';
import 'package:kantinku/screens/order_summary_screen.dart';
import 'package:kantinku/theme/app_theme.dart';

void main() {
  runApp(const KantinKuApp());
}

class KantinKuApp extends StatelessWidget {
  const KantinKuApp({super.key});

  static final Map<String, WidgetBuilder> appRoutes = {
    '/': (context) => const CatalogScreen(),
    '/menu': (context) => const MenuDetailScreen(),
    '/cart': (context) => const CartScreen(),
    '/order-summary': (context) => const OrderSummaryScreen(),
    '/orders': (context) => const OrderHistoryScreen(),
    '/manage-menu': (context) => const ManageMenuScreen(),
  };

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'KantinKu',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light,
      initialRoute: '/',
      routes: appRoutes,
    );
  }
}
