import 'package:kantinku/providers/cart_provider.dart';
import 'package:kantinku/theme/app_theme.dart';
import 'package:kantinku/utils/price_calculator.dart';
import 'package:kantinku/widgets/app_bottom_nav.dart';
import 'package:kantinku/widgets/empty_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  @override
  void initState() {
    super.initState();
    context.read<CartProvider>().loadOrders();
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Pesanan')),
      bottomNavigationBar: const AppBottomNav(currentIndex: 2),
      body: cart.orders.isEmpty
          ? EmptyState(
              icon: Icons.receipt_long_rounded,
              title: 'Belum ada riwayat',
              subtitle: 'Pesanan yang kamu buat akan muncul di sini.',
              actionLabel: 'Pesan Sekarang',
              onAction: () => Navigator.of(context)
                  .pushNamedAndRemoveUntil('/', (_) => false),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: cart.orders.length,
              itemBuilder: (context, index) {
                final order = cart.orders[index];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: const Color(0xFFFBECDD),
                      child: const Icon(
                        Icons.receipt_rounded,
                        color: AppTheme.terracotta,
                      ),
                    ),
                    title: Text(order.id),
                    subtitle: Text(
                      '${order.paymentStatus} • ${order.totalItems} item',
                    ),
                    trailing: Text(
                      PriceCalculator.formatRupiah(order.totalPrice),
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        color: AppTheme.terracotta,
                      ),
                    ),
                    onTap: () => Navigator.of(context)
                        .pushNamed('/order-summary', arguments: order),
                  ),
                );
              },
            ),
    );
  }
}
