import 'package:material_ui/material_ui.dart';

/// Banner status sederhana: tampil hanya saat memuat atau ada error.
class StatusBanner extends StatelessWidget {
  final bool isOffline;
  final bool isSyncing;
  final String? errorMessage;
  final VoidCallback onSync;

  const StatusBanner({
    super.key,
    required this.isOffline,
    required this.isSyncing,
    this.errorMessage,
    required this.onSync,
  });

  @override
  Widget build(BuildContext context) {
    final hasError = errorMessage != null && errorMessage!.isNotEmpty;
    if (!isSyncing && !hasError) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: hasError ? const Color(0xFFFDF0DA) : const Color(0xFFF6EFE6),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          if (isSyncing)
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else
            const Icon(Icons.cloud_off_rounded, size: 18, color: Color(0xFFD97706)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              isSyncing ? 'Memuat menu...' : errorMessage!,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontSize: 13, color: Color(0xFF4A3428)),
            ),
          ),
          if (hasError && !isSyncing)
            TextButton(
              onPressed: onSync,
              child: const Text('Coba Lagi'),
            ),
        ],
      ),
    );
  }
}
