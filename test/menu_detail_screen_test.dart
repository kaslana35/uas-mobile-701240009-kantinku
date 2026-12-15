import 'package:flutter_test/flutter_test.dart';
import 'package:kantinku/models/menu_item.dart';
import 'package:kantinku/screens/menu_detail_screen.dart';
import 'package:kantinku/theme/app_theme.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('stok habis menampilkan badge dan tombol Stok Habis',
      (tester) async {
    final menu = MenuItem(
      id: 'M-005',
      name: 'Pisang Goreng',
      category: 'Snack',
      price: 8000,
      isAvailable: false,
      rating: 4.4,
      reviewCount: 9,
      reviewPreview1: 'Krispi.',
      updatedAt: DateTime.utc(2026, 12, 15),
    );

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Navigator(
          onGenerateRoute: (_) => MaterialPageRoute<void>(
            settings: RouteSettings(name: '/menu', arguments: menu),
            builder: (_) => const MenuDetailScreen(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Stok Habis'), findsOneWidget);
    expect(find.text('Tambah ke Keranjang'), findsNothing);
    expect(find.text('★ 4.4'), findsOneWidget);
    expect(find.text('“Krispi.”'), findsOneWidget);
  });
}
