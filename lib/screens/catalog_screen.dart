import 'package:material_ui/material_ui.dart';
import 'package:kantinku/widgets/app_drawer.dart';

class CatalogScreen extends StatelessWidget {
  const CatalogScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Katalog Menu'),
        actions: const [IconButton(onPressed: null, icon: Icon(Icons.sync))],
      ),
      drawer: const AppDrawer(),
      body: const Center(
        child: Text('Katalog menu akan diimplementasikan pada Hari 5.'),
      ),
    );
  }
}
