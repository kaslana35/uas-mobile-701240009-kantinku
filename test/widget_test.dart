import 'package:flutter_test/flutter_test.dart';
import 'package:kantinku/main.dart';

import 'helpers/fake_repository.dart';

void main() {
  testWidgets('bottom nav mengarah ke Profil dan mode pengelola', (tester) async {
    await tester.pumpWidget(KantinKuApp(repository: FakeMenuRepository()));
    await tester.pumpAndSettle();

    expect(find.text('Katalog Menu'), findsOneWidget);

    await tester.tap(find.text('Profil'));
    await tester.pumpAndSettle();

    expect(find.text('Mode Pengelola'), findsOneWidget);
    expect(find.text('Kelola Menu'), findsOneWidget);
    expect(find.text('Kelola Lapak'), findsOneWidget);
  });
}
