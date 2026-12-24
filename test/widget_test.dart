import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:kantinku/main.dart';

import 'helpers/fake_repository.dart';

void main() {
  testWidgets('bottom nav menampilkan 3 tab utama', (tester) async {
    await tester.binding.setSurfaceSize(const Size(1080, 2200));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(KantinKuApp(repository: FakeMenuRepository()));
    await tester.pumpAndSettle();

    expect(find.text('Menu'), findsWidgets);
    expect(find.text('Keranjang'), findsWidgets);
    expect(find.text('Riwayat'), findsWidgets);
    expect(find.text('Profil'), findsNothing);

    await tester.tap(find.text('Riwayat').last);
    await tester.pumpAndSettle();
    expect(find.text('Riwayat Pesanan'), findsOneWidget);
  });
}
