import 'package:material_ui/material_ui.dart';
import 'package:kantinku/widgets/app_drawer.dart';

class OrderHistoryScreen extends StatelessWidget {
  const OrderHistoryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Pesanan')),
      drawer: const AppDrawer(),
      body: const Center(
        child: Text('Riwayat pesanan akan diimplementasikan pada Hari 5.'),
      ),
    );
  }
}
