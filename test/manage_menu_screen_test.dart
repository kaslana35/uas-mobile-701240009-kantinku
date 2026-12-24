import 'package:flutter_test/flutter_test.dart';
import 'package:kantinku/providers/auth_provider.dart';
import 'package:kantinku/providers/menu_provider.dart';
import 'package:kantinku/providers/stall_provider.dart';
import 'package:kantinku/screens/manage_menu_screen.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'helpers/fake_auth.dart';
import 'helpers/fake_repository.dart';

void main() {
  testWidgets('form CRUD menolak nama kosong dan harga bukan angka',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(1080, 2200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final repo = FakeMenuRepository();
    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthProvider>.value(
            value: FakeAuthProvider(adminUser),
          ),
          ChangeNotifierProvider(create: (_) => StallProvider(repo)..load()),
          ChangeNotifierProvider(create: (_) => MenuProvider(repo)..load()),
        ],
        child: const MaterialApp(home: ManageMenuScreen()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Nama menu wajib diisi'), findsOneWidget);
    expect(find.text('Harga wajib diisi'), findsOneWidget);

    await tester.enterText(find.widgetWithText(TextFormField, 'Nama menu'), 'Bakso');
    await tester.enterText(find.widgetWithText(TextFormField, 'Harga (Rp)'), 'abc');
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Harga harus angka'), findsOneWidget);
  });
}
