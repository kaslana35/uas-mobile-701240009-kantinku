import 'package:flutter_test/flutter_test.dart';
import 'package:kantinku/main.dart';
import 'helpers/fake_repository.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('Drawer menampilkan dua peran pengguna', (tester) async {
    await tester.pumpWidget(KantinKuApp(repository: FakeMenuRepository()));
    await tester.pumpAndSettle();

    expect(find.text('Katalog Menu'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();

    expect(find.text('Mode Pembeli (Mahasiswa)'), findsOneWidget);
    expect(find.text('Mode Pengelola (Admin)'), findsOneWidget);
    expect(find.text('Kelola Menu'), findsOneWidget);
  });
}
