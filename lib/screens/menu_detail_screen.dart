import 'package:material_ui/material_ui.dart';
import 'package:kantinku/widgets/app_drawer.dart';

class MenuDetailScreen extends StatelessWidget {
  const MenuDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Detail Menu')),
      drawer: const AppDrawer(),
      body: const Center(
        child: Text('Detail menu akan diimplementasikan pada Hari 5.'),
      ),
    );
  }
}
