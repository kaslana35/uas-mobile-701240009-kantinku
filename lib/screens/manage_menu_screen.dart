import 'package:kantinku/models/menu_item.dart';
import 'package:kantinku/providers/menu_provider.dart';
import 'package:kantinku/theme/app_theme.dart';
import 'package:kantinku/utils/price_calculator.dart';
import 'package:kantinku/widgets/app_drawer.dart';
import 'package:kantinku/widgets/empty_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

class ManageMenuScreen extends StatefulWidget {
  const ManageMenuScreen({super.key});

  @override
  State<ManageMenuScreen> createState() => _ManageMenuScreenState();
}

class _ManageMenuScreenState extends State<ManageMenuScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  static const List<String> _categories = ['Makanan', 'Minuman', 'Snack'];

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MenuProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Menu')),
      drawer: const AppDrawer(),
      body: provider.menus.isEmpty
          ? EmptyState(
              icon: Icons.restaurant_menu_rounded,
              title: 'Belum ada menu',
              subtitle: 'Tambahkan menu baru untuk dikelola.',
              actionLabel: 'Tambah Menu',
              onAction: () => _openForm(context, provider),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
              itemCount: provider.menus.length,
              itemBuilder: (context, index) {
                final menu = provider.menus[index];
                return Card(
                  child: ListTile(
                    title: Text(menu.name),
                    subtitle: Text(
                      '${menu.category} • ${PriceCalculator.formatRupiah(menu.price)}'
                      '${menu.isAvailable ? '' : ' • Habis'}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Ubah menu',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () =>
                              _openForm(context, provider, menu: menu),
                        ),
                        IconButton(
                          tooltip: 'Hapus menu',
                          icon: const Icon(Icons.delete_outline),
                          color: AppTheme.danger,
                          onPressed: () =>
                              _confirmDelete(context, provider, menu),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(context, provider),
        tooltip: 'Tambah menu',
        child: const Icon(Icons.add),
      ),
    );
  }

  void _openForm(BuildContext context, MenuProvider provider, {MenuItem? menu}) {
    final nameController = TextEditingController(text: menu?.name ?? '');
    final priceController =
        TextEditingController(text: menu?.price.toString() ?? '');
    final descriptionController =
        TextEditingController(text: menu?.description ?? '');
    final imageController =
        TextEditingController(text: menu?.imageUrl ?? '');
    var category = menu?.category ?? 'Makanan';
    var available = menu?.isAvailable ?? true;

    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(menu == null ? 'Tambah Menu' : 'Ubah Menu'),
          content: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Nama menu'),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Nama menu wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Wrap(
                      spacing: 6,
                      children: _categories.map((item) {
                        return FilterChip(
                          label: Text(item),
                          selected: category == item,
                          onSelected: (_) =>
                              setDialogState(() => category = item),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: priceController,
                    keyboardType: TextInputType.number,
                    decoration: const InputDecoration(labelText: 'Harga (Rp)'),
                    validator: (value) {
                      if (value == null || value.trim().isEmpty) {
                        return 'Harga wajib diisi';
                      }
                      final parsed = int.tryParse(value.trim());
                      if (parsed == null) return 'Harga harus angka';
                      if (parsed <= 0) return 'Harga harus lebih dari 0';
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: descriptionController,
                    decoration: const InputDecoration(
                      labelText: 'Deskripsi (opsional)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: imageController,
                    decoration: const InputDecoration(
                      labelText: 'Path gambar (opsional)',
                    ),
                  ),
                  CheckboxListTile(
                    value: available,
                    onChanged: (value) =>
                        setDialogState(() => available = value ?? true),
                    title: const Text('Tersedia'),
                    controlAffinity: ListTileControlAffinity.leading,
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('Batal'),
            ),
            FilledButton(
              onPressed: () async {
                if (!_formKey.currentState!.validate()) return;
                final saved = MenuItem(
                  id: menu?.id ?? 'M-${DateTime.now().millisecondsSinceEpoch}',
                  name: nameController.text.trim(),
                  category: category,
                  price: int.parse(priceController.text.trim()),
                  description: descriptionController.text.trim().isEmpty
                      ? null
                      : descriptionController.text.trim(),
                  imageUrl: imageController.text.trim().isEmpty
                      ? 'assets/images/nasi_goreng.png'
                      : imageController.text.trim(),
                  rating: menu?.rating ?? 4.8,
                  reviewCount: menu?.reviewCount ?? 0,
                  reviewPreview1: menu?.reviewPreview1,
                  reviewPreview2: menu?.reviewPreview2,
                  isAvailable: available,
                  isSynced: false,
                  updatedAt: DateTime.now(),
                );

                final ok = menu == null
                    ? await provider.addMenu(saved)
                    : await provider.editMenu(saved);
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      ok
                          ? (menu == null
                              ? 'Menu ditambahkan'
                              : 'Menu diperbarui')
                          : (provider.errorMessage ?? 'Gagal menyimpan menu'),
                    ),
                  ),
                );
              },
              child: const Text('Simpan'),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDelete(
    BuildContext context,
    MenuProvider provider,
    MenuItem menu,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus menu?'),
        content: Text(
          'Menu "${menu.name}" akan dihapus. Tindakan ini tidak dapat dibatalkan.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () async {
              final ok = await provider.removeMenu(menu.id);
              if (dialogContext.mounted) Navigator.pop(dialogContext);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    ok
                        ? 'Menu dihapus'
                        : (provider.errorMessage ?? 'Gagal menghapus menu'),
                  ),
                ),
              );
            },
            child: const Text('Hapus'),
          ),
        ],
      ),
    );
  }
}
