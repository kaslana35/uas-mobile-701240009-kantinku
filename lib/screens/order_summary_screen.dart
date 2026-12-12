import 'package:material_ui/material_ui.dart';
import 'package:kantinku/widgets/app_drawer.dart';

class OrderSummaryScreen extends StatelessWidget {
  const OrderSummaryScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ringkasan Pesanan')),
      drawer: const AppDrawer(),
      body: const Center(
        child: Text('Struk pesanan akan diimplementasikan pada Hari 5.'),
      ),
    );
  }
}
