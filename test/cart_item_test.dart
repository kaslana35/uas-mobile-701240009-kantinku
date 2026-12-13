import 'package:flutter_test/flutter_test.dart';
import 'package:kantinku/models/cart_item.dart';
import 'package:kantinku/models/menu_item.dart';

MenuItem sampleMenu() => MenuItem(
      id: 'M-001',
      name: 'Nasi Goreng Spesial',
      category: 'Makanan',
      price: 15000,
      updatedAt: DateTime.utc(2026, 12, 12),
    );

void main() {
  group('CartItem', () {
    test('fromMap memakai menu yang diberikan dan membaca note', () {
      final item = CartItem.fromMap(
        {'quantity': 2, 'note': 'Tidak pedas'},
        sampleMenu(),
      );

      expect(item.quantity, 2);
      expect(item.note, 'Tidak pedas');
      expect(item.subtotal, 30000);
    });

    test('toMap menghasilkan snapshot order_items', () {
      final item = CartItem(menu: sampleMenu(), quantity: 2, note: 'Es sedikit');
      expect(item.toMap(), equals({
        'menu_id': 'M-001',
        'menu_name': 'Nasi Goreng Spesial',
        'unit_price': 15000,
        'quantity': 2,
        'subtotal': 30000,
        'note': 'Es sedikit',
      }));
    });

    test('fromJson ↔ toJson roundtrip dengan menu bersarang', () {
      final item = CartItem(menu: sampleMenu(), quantity: 1, note: '');
      expect(CartItem.fromJson(item.toJson()).toJson(), equals(item.toJson()));
    });

    test('fromOrderItemMap membangun item riwayat dari snapshot', () {
      final item = CartItem.fromOrderItemMap({
        'menu_id': 'M-001',
        'menu_name': 'Nasi Goreng Spesial',
        'unit_price': 15000,
        'quantity': 1,
        'subtotal': 15000,
        'note': '',
      });

      expect(item.menu.id, 'M-001');
      expect(item.menu.price, 15000);
      expect(item.subtotal, 15000);
    });
  });
}
