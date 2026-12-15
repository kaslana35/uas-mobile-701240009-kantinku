import 'package:flutter_test/flutter_test.dart';
import 'package:kantinku/main.dart';
import 'package:kantinku/models/menu_item.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_repository.dart';

MenuItem sample(String id, String name, String category) => MenuItem(
      id: id,
      name: name,
      category: category,
      price: 15000,
      updatedAt: DateTime.utc(2026, 12, 15),
    );

void main() {
  testWidgets('katalog menampilkan menu dan filter kategori bekerja',
      (tester) async {
    final repository = FakeMenuRepository();
    repository.menus.addAll({
      'M-001': sample('M-001', 'Nasi Goreng', 'Makanan'),
      'M-002': sample('M-002', 'Es Teh', 'Minuman'),
    });

    await tester.pumpWidget(KantinKuApp(repository: repository));
    await tester.pumpAndSettle();

    expect(find.text('Nasi Goreng'), findsOneWidget);
    expect(find.text('Es Teh'), findsOneWidget);

    await tester.tap(find.widgetWithText(FilterChip, 'Minuman'));
    await tester.pumpAndSettle();

    expect(find.text('Nasi Goreng'), findsNothing);
    expect(find.text('Es Teh'), findsOneWidget);
  });
}
