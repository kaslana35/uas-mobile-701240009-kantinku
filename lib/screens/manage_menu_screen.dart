import 'package:material_ui/material_ui.dart';
import 'package:kantinku/widgets/app_drawer.dart';

class ManageMenuScreen extends StatelessWidget {
  const ManageMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Kelola Menu')),
      drawer: const AppDrawer(),
      body: const Center(
        child: Text('CRUD menu akan diimplementasikan pada Hari 5.'),
      ),
      floatingActionButton: const FloatingActionButton(
        onPressed: null,
        child: Icon(Icons.add),
      ),
    );
  }
}
