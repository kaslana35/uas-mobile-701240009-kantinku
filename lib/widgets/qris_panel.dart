import 'package:material_ui/material_ui.dart';

/// Panel QR statis untuk pembayaran QRIS simulasi.
class QrisPanel extends StatelessWidget {
  const QrisPanel({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE6D7C3)),
      ),
      child: Column(
        children: [
          Image.asset(
            'assets/images/qris.png',
            height: 150,
            fit: BoxFit.contain,
            errorBuilder: (_, _, _) => const Icon(
              Icons.qr_code_2_rounded,
              size: 120,
              color: Color(0xFF4A3428),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'QRIS / E-Wallet (Simulasi)',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
          ),
          const SizedBox(height: 4),
          const Text(
            'Pembayaran hanya simulasi — tidak ada transaksi nyata.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 11, color: Color(0xFF8A7565)),
          ),
        ],
      ),
    );
  }
}
