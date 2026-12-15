import 'package:kantinku/models/order_summary.dart';
import 'package:kantinku/providers/menu_provider.dart';
import 'package:kantinku/theme/app_theme.dart';
import 'package:kantinku/utils/price_calculator.dart';
import 'package:kantinku/widgets/app_drawer.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class OrderSummaryScreen extends StatelessWidget {
  const OrderSummaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final arguments = ModalRoute.of(context)?.settings.arguments;
    if (arguments is! OrderSummary) {
      return Scaffold(
        appBar: AppBar(title: const Text('Ringkasan Pesanan')),
        drawer: const AppDrawer(),
        body: const Center(child: Text('Pesanan tidak ditemukan.')),
      );
    }

    final order = arguments;
    final offline = context.watch<MenuProvider>().isOffline;
    final wib = order.createdAt.toUtc().add(const Duration(hours: 7));
    final time =
        '${wib.hour.toString().padLeft(2, '0')}:${wib.minute.toString().padLeft(2, '0')} WIB';

    return Scaffold(
      appBar: AppBar(title: const Text('Ringkasan Pesanan')),
      drawer: const AppDrawer(),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 24, 20, 32),
          children: [
            CircleAvatar(
              radius: 34,
              backgroundColor: AppTheme.terracotta,
              child: const Icon(Icons.check_rounded, color: Colors.white, size: 40),
            ),
            const SizedBox(height: 16),
            const Text(
              'Pesanan Berhasil Dibuat!',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'Pesanan ID: ${order.id}',
              textAlign: TextAlign.center,
              style: const TextStyle(color: AppTheme.mutedCocoa),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _pill(order.paymentStatus, AppTheme.offlineAmber),
                const SizedBox(width: 8),
                _pill(
                  offline ? 'Tersimpan Lokal (Pending)' : 'Tersinkron',
                  offline ? AppTheme.mutedCocoa : AppTheme.onlineGreen,
                ),
              ],
            ),
            const SizedBox(height: 24),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _row('Lokasi', 'Kantin Utama'),
                    _row('Waktu', time),
                    if (order.customerName.isNotEmpty)
                      _row('Pemesan', order.customerName),
                    const Divider(height: 24),
                    ...order.items.map(
                      (item) => _row(
                        '${item.quantity}x ${item.menu.name}',
                        PriceCalculator.formatRupiah(item.subtotal),
                      ),
                    ),
                    const Divider(height: 24),
                    _row(
                      'Total',
                      PriceCalculator.formatRupiah(order.totalPrice),
                      bold: true,
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),
            OutlinedButton(
              onPressed: () => Navigator.of(context)
                  .pushNamedAndRemoveUntil('/', (_) => false),
              child: const Text('Kembali ke Menu'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _pill(String label, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Text(
        label,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _row(String label, String value, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: bold ? AppTheme.cocoa : AppTheme.mutedCocoa,
                fontWeight: bold ? FontWeight.w700 : FontWeight.normal,
              ),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w600,
              color: AppTheme.cocoa,
            ),
          ),
        ],
      ),
    );
  }
}
