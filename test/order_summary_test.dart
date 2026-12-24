import 'package:flutter_test/flutter_test.dart';
import 'package:kantinku/models/cart_item.dart';
import 'package:kantinku/models/menu_item.dart';
import 'package:kantinku/models/order_summary.dart';

MenuItem menu(String id, int price) => MenuItem(
      id: id,
      name: id,
      category: 'Makanan',
      price: price,
      updatedAt: DateTime.utc(2026, 12, 12),
    );

OrderSummary sampleOrder() => OrderSummary(
      id: 'ORD-20261212-001',
      clientOrderId: 'client-001',
      customerName: 'Bud',
      totalItems: 2,
      totalPrice: 20000,
      paymentMethod: OrderSummary.paymentQris,
      paymentStatus: OrderSummary.statusQris,
      createdAt: DateTime.utc(2026, 12, 12, 5, 45),
      items: [
        CartItem(menu: menu('M-001', 15000), quantity: 1, note: ''),
        CartItem(menu: menu('M-002', 5000), quantity: 1, note: 'Es sedikit'),
      ],
    );

void main() {
  group('OrderSummary', () {
    test('statusFor bersifat closed-world', () {
      expect(OrderSummary.statusFor(OrderSummary.paymentTunai),
          OrderSummary.statusTunai);
      expect(OrderSummary.statusFor(OrderSummary.paymentQris),
          OrderSummary.statusQris);
    });

    test('fromMap(orderMap, itemMaps) ↔ toMap/toItemMaps roundtrip', () {
      final order = sampleOrder();
      final rebuilt = OrderSummary.fromMap(order.toMap(), order.toItemMaps());

      expect(rebuilt.id, order.id);
      expect(rebuilt.customerName, 'Bud');
      expect(rebuilt.totalItems, 2);
      expect(rebuilt.totalPrice, 20000);
      expect(rebuilt.paymentMethod, 'qris');
      expect(rebuilt.isSynced, isFalse);
      expect(rebuilt.createdAt, order.createdAt);
      expect(rebuilt.items.map((e) => e.note).toList(), ['', 'Es sedikit']);
    });

    test('toItemMaps menyertakan order_id sebagai foreign key', () {
      final maps = sampleOrder().toItemMaps();
      expect(maps.length, 2);
      expect(maps.first['order_id'], 'ORD-20261212-001');
      expect(maps.first['menu_id'], 'M-001');
    });

    test('fromJson ↔ toJson roundtrip memuat items[]', () {
      final order = sampleOrder();
      final rebuilt = OrderSummary.fromJson(order.toJson());

      expect(rebuilt.toJson(), equals(order.toJson()));
      expect(rebuilt.items.length, 2);
      expect(rebuilt.items.last.menu.name, 'M-002');
    });

    test('items bukan List melempar FormatException', () {
      final json = sampleOrder().toJson();
      json['items'] = 'bukan list';
      expect(() => OrderSummary.fromJson(json), throwsFormatException);
    });

    test('orderStatus default Diterima dan ikut roundtrip', () {
      final order = sampleOrder();
      expect(order.orderStatus, OrderSummary.orderDiterima);
      final json = order.toJson();
      expect(json['orderStatus'], OrderSummary.orderDiterima);
      final rebuilt = OrderSummary.fromJson({
        ...json,
        'orderStatus': OrderSummary.orderDiproses,
      });
      expect(rebuilt.orderStatus, OrderSummary.orderDiproses);
    });
  });
}
