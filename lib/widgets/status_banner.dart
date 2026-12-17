import 'package:material_ui/material_ui.dart';

/// Banner status koneksi + tombol sinkronisasi manual.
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
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isOffline
            ? const Color(0xFFFDF0DA)
            : const Color(0xFFE7F3EC),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                isOffline ? Icons.cloud_off_rounded : Icons.cloud_done_rounded,
                size: 18,
                color: isOffline
                    ? const Color(0xFFD97706)
                    : const Color(0xFF3F7D58),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  isOffline ? 'Mode Offline (Cache)' : 'Online — data tersinkron',
                  style: const TextStyle(
                    fontSize: 13,
                    color: Color(0xFF4A3428),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              TextButton.icon(
                onPressed: isSyncing ? null : onSync,
                icon: const Icon(Icons.sync, size: 18),
                label: const Text('Sync'),
              ),
            ],
          ),
          if (isOffline && errorMessage != null && errorMessage!.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(left: 26, bottom: 2),
              child: Text(
                errorMessage!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 11, color: Color(0xFF8A7565)),
              ),
            ),
        ],
      ),
    );
  }
}
