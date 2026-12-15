import 'package:flutter_test/flutter_test.dart';
import 'package:kantinku/main.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_repository.dart';

void main() {
  testWidgets('form CRUD menolak nama kosong dan harga bukan angka',
      (tester) async {
    await tester.pumpWidget(KantinKuApp(repository: FakeMenuRepository()));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Kelola Menu'));
    await tester.pumpAndSettle();

    await tester.tap(find.byIcon(Icons.add));
    await tester.pumpAndSettle();
    expect(find.byType(AlertDialog), findsOneWidget);

    await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Nama menu wajib diisi'), findsOneWidget);
    expect(find.text('Harga wajib diisi'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField).at(0), 'Camilan Baru');
    await tester.enterText(find.byType(TextFormField).at(1), 'abc');
    await tester.tap(find.widgetWithText(FilledButton, 'Simpan'));
    await tester.pumpAndSettle();
    expect(find.text('Harga harus angka'), findsOneWidget);
  });
}
