import 'package:kantinku/models/menu_item.dart';
import 'package:kantinku/providers/cart_provider.dart';
import 'package:kantinku/theme/app_theme.dart';
import 'package:kantinku/utils/price_calculator.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class MenuDetailScreen extends StatefulWidget {
  const MenuDetailScreen({super.key});

  @override
  State<MenuDetailScreen> createState() => _MenuDetailScreenState();
}

class _MenuDetailScreenState extends State<MenuDetailScreen> {
  int _quantity = 1;
  final TextEditingController _noteController = TextEditingController();

  @override
  void dispose() {
    _noteController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final arguments = ModalRoute.of(context)?.settings.arguments;
    if (arguments is! MenuItem) {
      return Scaffold(
        appBar: AppBar(title: const Text('Detail Menu')),
        body: const Center(child: Text('Menu tidak ditemukan.')),
      );
    }

    final subtotal = PriceCalculator.subtotal(
      unitPrice: arguments.price,
      quantity: _quantity,
    );
    final reviews = [
      arguments.reviewPreview1,
      arguments.reviewPreview2,
    ].whereType<String>().toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Detail Menu')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHero(arguments),
                    Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            arguments.name,
                            style: const TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w800,
                              color: AppTheme.cocoa,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            PriceCalculator.formatRupiah(arguments.price),
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                              color: AppTheme.terracotta,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              _badge(arguments.isAvailable),
                              const SizedBox(width: 10),
                              Text(
                                '★ ${arguments.rating.toStringAsFixed(1)}',
                                style: const TextStyle(
                                  fontWeight: FontWeight.w700,
                                  color: AppTheme.offlineAmber,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${arguments.reviewCount} ulasan',
                                style: const TextStyle(
                                  color: AppTheme.mutedCocoa,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ),
                          if (reviews.isNotEmpty) ...[
                            const SizedBox(height: 16),
                            ...reviews.map(
                              (review) => Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Text(
                                  '“$review”',
                                  style: const TextStyle(
                                    fontSize: 13,
                                    color: AppTheme.cocoa,
                                    fontStyle: FontStyle.italic,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 4),
                            const Text(
                              'Data contoh (statis) — bukan ulasan asli pembeli',
                              style: TextStyle(
                                fontSize: 11,
                                color: AppTheme.mutedCocoa,
                              ),
                            ),
                          ],
                          const SizedBox(height: 16),
                          Text(
                            arguments.description ?? 'Tanpa deskripsi.',
                            style: const TextStyle(
                              fontSize: 14,
                              color: AppTheme.mutedCocoa,
                              height: 1.5,
                            ),
                          ),
                          const SizedBox(height: 20),
                          TextField(
                            controller: _noteController,
                            decoration: const InputDecoration(
                              labelText: 'Catatan (opsional)',
                              hintText: 'Contoh: tidak pedas / es sedikit',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            _buildStickyBar(context, arguments, subtotal),
          ],
        ),
      ),
    );
  }

  Widget _buildHero(MenuItem menu) {
    final url = menu.imageUrl;
    if (url == null || url.isEmpty) {
      return Container(
        height: 240,
        color: AppTheme.terracotta,
        child: const Center(
          child: Icon(Icons.restaurant_rounded, size: 80, color: Colors.white),
        ),
      );
    }
    return Image.asset(
      url,
      height: 240,
      width: double.infinity,
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => Container(
        height: 240,
        color: AppTheme.terracotta,
        child: const Center(
          child: Icon(Icons.restaurant_rounded, size: 80, color: Colors.white),
        ),
      ),
    );
  }

  Widget _badge(bool available) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: available ? AppTheme.onlineGreen : const Color(0xFFE7E1DA),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        available ? 'Tersedia' : 'Habis',
        style: TextStyle(
          color: available ? Colors.white : AppTheme.cocoa,
          fontSize: 12,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _buildStickyBar(BuildContext context, MenuItem menu, int subtotal) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: const BoxDecoration(
        color: AppTheme.surfaceCream,
        boxShadow: [
          BoxShadow(color: Color(0x1A4A3428), blurRadius: 12, offset: Offset(0, -4)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Text('Jumlah', style: TextStyle(color: AppTheme.mutedCocoa)),
              const Spacer(),
              IconButton(
                tooltip: 'Kurangi jumlah',
                icon: const Icon(Icons.remove_circle_outline),
                onPressed: _quantity > 1
                    ? () => setState(() => _quantity--)
                    : null,
              ),
              Text('$_quantity', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              IconButton(
                tooltip: 'Tambah jumlah',
                icon: const Icon(Icons.add_circle_outline),
                onPressed: () => setState(() => _quantity++),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              const Text('Subtotal', style: TextStyle(color: AppTheme.mutedCocoa)),
              const Spacer(),
              Text(
                PriceCalculator.formatRupiah(subtotal),
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                  color: AppTheme.terracotta,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          FilledButton(
            onPressed: menu.isAvailable
                ? () {
                    context.read<CartProvider>().addItem(
                          menu,
                          quantity: _quantity,
                          note: _noteController.text.trim(),
                        );
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Ditambahkan ke keranjang')),
                    );
                  }
                : null,
            child: Text(menu.isAvailable ? 'Tambah ke Keranjang' : 'Stok Habis'),
          ),
        ],
      ),
    );
  }
}
