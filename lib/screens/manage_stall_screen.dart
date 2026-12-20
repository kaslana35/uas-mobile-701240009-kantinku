import 'package:kantinku/models/stall.dart';
import 'package:kantinku/providers/stall_provider.dart';
import 'package:kantinku/theme/app_theme.dart';
import 'package:kantinku/widgets/empty_state.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

/// CRUD lapak khusus Mode Pengelola.
class ManageStallScreen extends StatefulWidget {
  const ManageStallScreen({super.key});

  @override
  State<ManageStallScreen> createState() => _ManageStallScreenState();
}

class _ManageStallScreenState extends State<ManageStallScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<StallProvider>();

    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Lapak')),
      body: provider.stalls.isEmpty
          ? EmptyState(
              icon: Icons.storefront_rounded,
              title: 'Belum ada lapak',
              subtitle: 'Tambahkan lapak pertama untuk mengelola menu.',
              actionLabel: 'Tambah Lapak',
              onAction: () => _openForm(context, provider),
            )
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
              itemCount: provider.stalls.length,
              itemBuilder: (context, index) {
                final stall = provider.stalls[index];
                return Card(
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFFBECDD),
                      child: Icon(Icons.storefront_rounded,
                          color: AppTheme.terracotta),
                    ),
                    title: Text(stall.name),
                    subtitle: Text(
                      '${stall.ownerName ?? '-'}${stall.location == null ? '' : ' • ${stall.location}'}'
                      '${stall.isAvailable ? '' : ' • Tutup'}',
                    ),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'Ubah lapak',
                          icon: const Icon(Icons.edit_outlined),
                          onPressed: () =>
                              _openForm(context, provider, stall: stall),
                        ),
                        IconButton(
                          tooltip: 'Hapus lapak',
                          icon: const Icon(Icons.delete_outline),
                          color: AppTheme.danger,
                          onPressed: () => _confirmDelete(context, provider, stall),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _openForm(context, provider),
        tooltip: 'Tambah lapak',
        child: const Icon(Icons.add),
      ),
    );
  }

  void _openForm(BuildContext context, StallProvider provider, {Stall? stall}) {
    final nameController = TextEditingController(text: stall?.name ?? '');
    final ownerController =
        TextEditingController(text: stall?.ownerName ?? '');
    final locationController =
        TextEditingController(text: stall?.location ?? '');
    var available = stall?.isAvailable ?? true;

    showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (dialogContext, setDialogState) => AlertDialog(
          title: Text(stall == null ? 'Tambah Lapak' : 'Ubah Lapak'),
          content: SingleChildScrollView(
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextFormField(
                    controller: nameController,
                    decoration: const InputDecoration(labelText: 'Nama lapak'),
                    validator: (value) => value == null || value.trim().isEmpty
                        ? 'Nama lapak wajib diisi'
                        : null,
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: ownerController,
                    decoration: const InputDecoration(
                      labelText: 'Nama pengelola (opsional)',
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: locationController,
                    decoration: const InputDecoration(
                      labelText: 'Lokasi di kantin (opsional)',
                    ),
                  ),
                  CheckboxListTile(
                    value: available,
                    onChanged: (value) =>
                        setDialogState(() => available = value ?? true),
                    title: const Text('Lapak buka'),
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
                final saved = Stall(
                  id: stall?.id ?? 'S-${DateTime.now().millisecondsSinceEpoch}',
                  name: nameController.text.trim(),
                  ownerName: ownerController.text.trim().isEmpty
                      ? null
                      : ownerController.text.trim(),
                  location: locationController.text.trim().isEmpty
                      ? null
                      : locationController.text.trim(),
                  isAvailable: available,
                  isSynced: false,
                  updatedAt: DateTime.now(),
                );
                final ok = stall == null
                    ? await provider.addStall(saved)
                    : await provider.editStall(saved);
                if (dialogContext.mounted) Navigator.pop(dialogContext);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      ok
                          ? (stall == null
                              ? 'Lapak ditambahkan'
                              : 'Lapak diperbarui')
                          : (provider.errorMessage ?? 'Gagal menyimpan lapak'),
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
    StallProvider provider,
    Stall stall,
  ) {
    showDialog<void>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Hapus lapak?'),
        content: Text(
          'Lapak "${stall.name}" akan dihapus. Menu yang masih bertumpu pada lapak ini harus dipindah atau dihapus terlebih dahulu.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () async {
              final ok = await provider.removeStall(stall.id);
              if (dialogContext.mounted) Navigator.pop(dialogContext);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    ok
                        ? 'Lapak dihapus'
                        : (provider.errorMessage ?? 'Gagal menghapus lapak'),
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
