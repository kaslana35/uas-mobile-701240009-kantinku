import 'package:material_ui/material_ui.dart';
import 'package:kantinku/widgets/app_drawer.dart';

class CartScreen extends StatelessWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Keranjang')),
      drawer: const AppDrawer(),
      body: const Center(
        child: Text('Keranjang akan diimplementasikan pada Hari 5.'),
      ),
    );
  }
}
