import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:kantinku/models/menu_item.dart';
import 'package:kantinku/providers/auth_provider.dart';
import 'package:kantinku/providers/menu_provider.dart';
import 'package:kantinku/providers/stall_provider.dart';
import 'package:kantinku/theme/app_theme.dart';
import 'package:kantinku/utils/price_calculator.dart';
import 'package:kantinku/widgets/empty_state.dart';
import 'package:kantinku/widgets/menu_image.dart';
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

  /// Aset gambar yang dibundle di aplikasi (tetap tampil saat offline).
  static const Map<String, String> _menuAssets = {
    'assets/images/nasi_goreng.png': 'Nasi Goreng Spesial',
    'assets/images/es_teh_manis.png': 'Es Teh Manis',
    'assets/images/mie_goreng_jawa.png': 'Mie Goreng Jawa',
    'assets/images/ayam_geprek_nasi.png': 'Ayam Geprek + Nasi',
    'assets/images/pisang_goreng.png': 'Pisang Goreng',
    'assets/images/bakso.png': 'Bakso',
    'assets/images/soto_ayam.png': 'Soto Ayam',
    'assets/images/es_teh_dingin.png': 'Es Teh Dingin',
  };

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MenuProvider>();
    final stallProvider = context.watch<StallProvider>();
    final auth = context.watch<AuthProvider>();
    final ownerStallId =
        auth.user?.isPemilikLapak == true ? auth.user!.stallId : null;
    final visibleMenus = ownerStallId == null
        ? provider.menus
        : provider.menus.where((m) => m.stallId == ownerStallId).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Menu')),
      body: visibleMenus.isEmpty
          ? EmptyState(
              icon: Icons.restaurant_menu_rounded,
              title: 'Belum ada menu',
              subtitle: 'Tambahkan menu baru untuk dikelola.',
              actionLabel: 'Tambah Menu',
              onAction: () => _openForm(context, provider, stallProvider, ownerStallId),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
              itemCount: visibleMenus.length,
              itemBuilder: (context, index) {
                final menu = visibleMenus[index];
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
                              _openForm(context, provider, stallProvider, ownerStallId,
                                  menu: menu),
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
        onPressed: () => _openForm(context, provider, stallProvider, ownerStallId),
        tooltip: 'Tambah menu',
        child: const Icon(Icons.add),
      ),
    );
  }

  void _openForm(
    BuildContext context,
    MenuProvider provider,
    StallProvider stallProvider,
    String? ownerStallId, {
    MenuItem? menu,
  }) {
    final nameController = TextEditingController(text: menu?.name ?? '');
    final priceController =
        TextEditingController(text: menu?.price.toString() ?? '');
    final descriptionController =
        TextEditingController(text: menu?.description ?? '');
    var selectedImage = (menu?.imageUrl?.isNotEmpty == true)
        ? menu!.imageUrl!
        : _menuAssets.keys.first;
    var category = menu?.category ?? 'Makanan';
    var stallId = ownerStallId ??
        menu?.stallId ??
        (stallProvider.stalls.isNotEmpty ? stallProvider.stalls.first.id : '');
    var available = menu?.isAvailable ?? true;
    var uploading = false;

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
                  DropdownMenu<String>(
                    initialSelection: stallId.isEmpty ? null : stallId,
                    expandedInsets: EdgeInsets.zero,
                    label: const Text('Lapak'),
                    onSelected: (value) =>
                        setDialogState(() => stallId = value ?? ''),
                    dropdownMenuEntries: (ownerStallId == null
                            ? stallProvider.stalls
                            : stallProvider.stalls
                                .where((s) => s.id == ownerStallId)
                                .toList())
                        .map(
                          (stall) => DropdownMenuEntry<String>(
                            value: stall.id,
                            label: stall.name,
                          ),
                        )
                        .toList(),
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
                  MenuImage(
                    source: selectedImage,
                    width: 260,
                    height: 110,
                    fit: BoxFit.cover,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        onPressed: uploading
                            ? null
                            : () async {
                                final picker = ImagePicker();
                                final picked = await picker.pickImage(
                                  source: ImageSource.gallery,
                                  imageQuality: 85,
                                  maxWidth: 1200,
                                );
                                if (picked == null) return;
                                setDialogState(() => selectedImage = picked.path);
                              },
                        icon: const Icon(Icons.photo_library_outlined),
                        label: const Text('Pilih dari HP'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  DropdownMenu<String>(
                    initialSelection: _menuAssets.containsKey(selectedImage)
                        ? selectedImage
                        : null,
                    expandedInsets: EdgeInsets.zero,
                    label: const Text('Atau pilih aset bawaan'),
                    onSelected: (value) => setDialogState(
                      () => selectedImage = value ?? selectedImage,
                    ),
                    dropdownMenuEntries: _menuAssets.entries
                        .map(
                          (entry) => DropdownMenuEntry<String>(
                            value: entry.key,
                            label: entry.value,
                          ),
                        )
                        .toList(),
                  ),
                  if (selectedImage.isNotEmpty && !_menuAssets.containsKey(selectedImage))
                    Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Text(
                        selectedImage.startsWith('http')
                            ? 'Menggunakan foto custom (URL)'
                            : 'Foto custom dipilih dari HP (akan diupload saat simpan)',
                        style: const TextStyle(fontSize: 11, color: AppTheme.mutedCocoa),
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
              onPressed: uploading
                  ? null
                  : () async {
                      if (!_formKey.currentState!.validate()) return;
                      var imageUrl = selectedImage;
                      final isLocalFile = imageUrl.isNotEmpty &&
                          !imageUrl.startsWith('assets/') &&
                          !imageUrl.startsWith('http://') &&
                          !imageUrl.startsWith('https://') &&
                          !imageUrl.startsWith('data:image');
                      if (isLocalFile) {
                        setDialogState(() => uploading = true);
                        final bytes = await File(imageUrl).readAsBytes();
                        final name = imageUrl.split(Platform.pathSeparator).last;
                        final uploaded = await provider.uploadImage(
                          bytes: bytes,
                          filename: name.isEmpty ? 'menu.png' : name,
                        );
                        setDialogState(() => uploading = false);
                        if (uploaded == null) {
                          if (!context.mounted) return;
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(provider.errorMessage ?? 'Upload gambar gagal'),
                            ),
                          );
                          return;
                        }
                        imageUrl = uploaded;
                      }

                      final saved = MenuItem(
                        id: menu?.id ?? 'M-${DateTime.now().millisecondsSinceEpoch}',
                        name: nameController.text.trim(),
                        category: category,
                        stallId: stallId,
                        price: int.parse(priceController.text.trim()),
                        description: descriptionController.text.trim().isEmpty
                            ? null
                            : descriptionController.text.trim(),
                        imageUrl: imageUrl,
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
              child: Text(uploading ? 'Mengupload...' : 'Simpan'),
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
