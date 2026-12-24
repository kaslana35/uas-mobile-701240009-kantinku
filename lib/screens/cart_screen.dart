import 'package:kantinku/models/cart_item.dart';
import 'package:kantinku/models/order_summary.dart';
import 'package:kantinku/providers/auth_provider.dart';
import 'package:kantinku/providers/cart_provider.dart';
import 'package:kantinku/providers/table_provider.dart';
import 'package:kantinku/theme/app_theme.dart';
import 'package:kantinku/utils/price_calculator.dart';
import 'package:kantinku/widgets/empty_state.dart';
import 'package:kantinku/widgets/qris_panel.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class CartScreen extends StatefulWidget {
  const CartScreen({super.key});

  @override
  State<CartScreen> createState() => _CartScreenState();
}

class _CartScreenState extends State<CartScreen> {
  final TextEditingController _nameController = TextEditingController();
  bool _qrisConfirmed = false;

  @override
  void initState() {
    super.initState();
    _nameController.text = context.read<CartProvider>().customerName;
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cart = context.watch<CartProvider>();
    final tableProvider = context.watch<TableProvider>();
    final isPengelola = context.watch<AuthProvider>().isLoggedIn;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Keranjang'),
        actions: [
          if (!cart.isEmpty)
            IconButton(
              tooltip: 'Kosongkan keranjang',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: cart.clear,
            ),
        ],
      ),
      body: cart.isEmpty
          ? EmptyState(
              icon: Icons.shopping_bag_outlined,
              title: 'Keranjang masih kosong',
              subtitle: 'Pilih menu dari katalog untuk mulai memesan.',
              actionLabel: 'Lihat Katalog',
              onAction: () => Navigator.of(context)
                  .pushNamedAndRemoveUntil('/', (_) => false),
            )
          : SafeArea(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
                children: [
                  ...cart.items.map((item) => _itemCard(cart, item)),

                  const SizedBox(height: 12),
                  TextField(
                    controller: _nameController,
                    onChanged: cart.setCustomerName,
                    decoration: const InputDecoration(
                      labelText: 'Nama pemesan (opsional)',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                  ),
                  const SizedBox(height: 20),
                  const Text(
                    'Pilih Meja',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: tableProvider.tables.map((table) {
                      final selected = cart.selectedTableId == table.id;
                      return FilterChip(
                        label: Text(
                          table.isOccupied
                              ? '${table.number} (Terisi)'
                              : table.number,
                        ),
                        selected: selected,
                        onSelected: table.isOccupied
                            ? null
                            : (_) => cart.setTable(table.id),
                      );
                    }).toList(),
                  ),
                  if (cart.selectedTableId.isEmpty)
                    const Padding(
                      padding: EdgeInsets.only(top: 6),
                      child: Text(
                        'Pilih salah satu meja yang kosong.',
                        style: TextStyle(fontSize: 12, color: AppTheme.danger),
                      ),
                    ),
                  const SizedBox(height: 20),
                  const Text(
                    'Metode Pembayaran',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  _paymentOption(
                    cart: cart,
                    method: OrderSummary.paymentTunai,
                    title: 'Bayar di Kantin (Tunai)',
                    icon: Icons.payments_outlined,
                  ),
                  const SizedBox(height: 8),
                  _paymentOption(
                    cart: cart,
                    method: OrderSummary.paymentQris,
                    title: 'QRIS / E-Wallet Simulasi',
                    icon: Icons.qr_code_2_rounded,
                  ),
                  if (cart.paymentMethod == OrderSummary.paymentQris) ...[
                    const SizedBox(height: 12),
                    const QrisPanel(),
                    const SizedBox(height: 4),
                    CheckboxListTile(
                      value: _qrisConfirmed,
                      onChanged: (value) => setState(
                        () => _qrisConfirmed = value ?? false,
                      ),
                      title: const Text('Saya sudah membayar (simulasi)'),
                      controlAffinity: ListTileControlAffinity.leading,
                    ),
                  ],
                  const SizedBox(height: 18),
                  Row(
                    children: [
                      const Text('Total', style: TextStyle(fontSize: 16)),
                      const Spacer(),
                      Text(
                        PriceCalculator.formatRupiah(cart.totalPrice),
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w800,
                          color: AppTheme.terracotta,
                        ),
                      ),
                    ],
                  ),
                  if (isPengelola) ...[
                    const SizedBox(height: 12),
                    const Text(
                      'Akun pengelola tidak dapat memesan. Logout di tab Profil untuk memesan sebagai mahasiswa.',
                      style: TextStyle(fontSize: 12, color: AppTheme.danger),
                    ),
                  ],
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: isPengelola ||
                            cart.isSubmitting ||
                            cart.selectedTableId.isEmpty ||
                            (cart.paymentMethod == OrderSummary.paymentQris &&
                                !_qrisConfirmed)
                        ? null
                        : () => _checkout(cart),
                    child: cart.isSubmitting
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Text('Buat Pesanan'),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _itemCard(CartProvider provider, CartItem cartItem) {
    return Card(
      child: ListTile(
        leading: CircleAvatar(
          backgroundColor: AppTheme.terracotta,
          child: const Icon(Icons.restaurant, color: Colors.white, size: 20),
        ),
        title: Text(cartItem.menu.name),
        subtitle: Text(
          '${PriceCalculator.formatRupiah(cartItem.menu.price)} x ${cartItem.quantity}'
          '${cartItem.note.isEmpty ? '' : ' • ${cartItem.note}'}',
        ),
        trailing: SizedBox(
          width: 112,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              IconButton(
                icon: const Icon(Icons.remove_circle_outline, size: 20),
                onPressed: () => provider.updateQuantity(cartItem.menu.id, -1),
              ),
              Text('${cartItem.quantity}'),
              IconButton(
                icon: const Icon(Icons.add_circle_outline, size: 20),
                onPressed: () => provider.updateQuantity(cartItem.menu.id, 1),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _paymentOption({
    required CartProvider cart,
    required String method,
    required String title,
    required IconData icon,
  }) {
    final selected = cart.paymentMethod == method;
    return InkWell(
      onTap: () => cart.setPaymentMethod(method),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: selected ? const Color(0xFFFDF3EC) : Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppTheme.terracotta : const Color(0xFFE6D7C3),
          ),
        ),
        child: Row(
          children: [
            Icon(icon, color: selected ? AppTheme.terracotta : AppTheme.mutedCocoa),
            const SizedBox(width: 12),
            Expanded(child: Text(title)),
            Icon(
              selected ? Icons.radio_button_checked : Icons.radio_button_unchecked,
              color: selected ? AppTheme.terracotta : AppTheme.mutedCocoa,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _checkout(CartProvider cart) async {
    final tableId = cart.selectedTableId;
    final order = await cart.placeOrder();
    if (!mounted) return;
    if (order == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(cart.errorMessage ?? 'Pesanan gagal dibuat.')),
      );
      return;
    }
    if (tableId.isNotEmpty) {
      await context.read<TableProvider>().occupy(tableId);
    }
    if (!mounted) return;
    Navigator.of(context).pushNamed('/order-summary', arguments: order);
  }
}
