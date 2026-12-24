import 'package:kantinku/models/order_summary.dart';
import 'package:kantinku/providers/auth_provider.dart';
import 'package:kantinku/providers/cart_provider.dart';
import 'package:kantinku/theme/app_theme.dart';
import 'package:kantinku/utils/price_calculator.dart';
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
    final user = context.watch<AuthProvider>().user;
    final canManageStatus = user?.isAdmin == true || user?.isPemilikLapak == true;
    final ownerStallId = user?.isPemilikLapak == true ? user!.stallId : null;
    final orders = ownerStallId == null
        ? cart.orders
        : cart.orders
            .where((order) =>
                order.items.any((item) => item.menu.stallId == ownerStallId))
            .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Pesanan')),
      body: orders.isEmpty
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
              itemCount: orders.length,
              itemBuilder: (context, index) {
                final order = orders[index];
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
                      '${order.orderStatus} • ${order.paymentStatus} • ${order.totalItems} item • ${PriceCalculator.formatRupiah(order.totalPrice)}',
                    ),
                    trailing: canManageStatus
                        ? PopupMenuButton<String>(
                            tooltip: 'Ubah status',
                            onSelected: (value) async {
                              final cart = context.read<CartProvider>();
                              final ok = value == '__mark_paid__'
                                  ? await cart.markPaid(order.id)
                                  : await cart.updateOrderStatus(order.id, value);
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text(ok
                                      ? (value == '__mark_paid__'
                                          ? 'Pembayaran ditandai lunas'
                                          : 'Status pesanan diperbarui')
                                      : (context
                                              .read<CartProvider>()
                                              .errorMessage ??
                                          'Gagal memperbarui')),
                                ),
                              );
                            },
                            itemBuilder: (context) => [
                              for (final status in OrderSummary.orderStatuses)
                                PopupMenuItem(
                                  value: status,
                                  child: Text(
                                    status,
                                    style: TextStyle(
                                      fontWeight: status == order.orderStatus
                                          ? FontWeight.w700
                                          : FontWeight.w400,
                                    ),
                                  ),
                                ),
                              if (order.paymentMethod == OrderSummary.paymentTunai &&
                                  order.paymentStatus == OrderSummary.statusTunai)
                                const PopupMenuItem(
                                  value: '__mark_paid__',
                                  child: Text('Tandai Lunas (Tunai)'),
                                ),
                            ],
                            child: Chip(
                              label: Text(order.orderStatus,
                                  style: const TextStyle(fontSize: 11)),
                              visualDensity: VisualDensity.compact,
                            ),
                          )
                        : (order.orderStatus == OrderSummary.orderSelesai ||
                                order.orderStatus == OrderSummary.orderDibatalkan)
                            ? Chip(
                                label: Text(order.orderStatus,
                                    style: const TextStyle(fontSize: 11)),
                                visualDensity: VisualDensity.compact,
                              )
                            : TextButton(
                                onPressed: () async {
                                  final ok = await context
                                      .read<CartProvider>()
                                      .finishOrder(order);
                                  if (!context.mounted) return;
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    SnackBar(
                                      content: Text(ok
                                          ? 'Pesanan selesai. Terima kasih!'
                                          : (context
                                                  .read<CartProvider>()
                                                  .errorMessage ??
                                              'Gagal menyelesaikan pesanan')),
                                    ),
                                  );
                                },
                                child: const Text('Selesai Makan'),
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
