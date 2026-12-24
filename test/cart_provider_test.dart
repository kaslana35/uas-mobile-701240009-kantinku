import 'package:flutter_test/flutter_test.dart';
import 'package:kantinku/models/menu_item.dart';
import 'package:kantinku/models/order_summary.dart';
import 'package:kantinku/providers/cart_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/fake_repository.dart';

MenuItem menu(String id, {int price = 15000, bool available = true}) => MenuItem(
      id: id,
      name: 'Menu $id',
      category: 'Makanan',
      price: price,
      isAvailable: available,
      updatedAt: DateTime.utc(2026, 12, 14),
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late FakeMenuRepository repository;
  late CartProvider cart;

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    repository = FakeMenuRepository();
    cart = CartProvider(repository);
  });

  group('CartProvider', () {
    test('menambah menu yang sama menggabungkan quantity', () async {
      await cart.addItem(menu('M-001'));
      await cart.addItem(menu('M-001'), note: 'Tidak pedas');

      expect(cart.itemCount, 1);
      expect(cart.items.first.quantity, 2);
      expect(cart.items.first.note, 'Tidak pedas');
      expect(cart.totalItems, 2);
      expect(cart.totalPrice, 30000);
    });

    test('menu stok habis tidak bisa masuk keranjang', () async {
      await cart.addItem(menu('M-002', available: false));
      expect(cart.isEmpty, isTrue);
    });

    test('updateQuantity ke 0 menghapus item, catatan bisa diubah', () async {
      await cart.addItem(menu('M-001'), quantity: 2, note: 'A');

      cart.updateQuantity('M-001', -1);
      expect(cart.items.first.quantity, 1);
      expect(cart.totalPrice, 15000);

      cart.updateNote('M-001', 'Es sedikit');
      expect(cart.items.first.note, 'Es sedikit');

      cart.updateQuantity('M-001', -1);
      expect(cart.isEmpty, isTrue);
    });

    test('placeOrder menghasilkan status qris dan mengosongkan keranjang',
        () async {
      await cart.addItem(menu('M-001'));
      cart.setPaymentMethod(OrderSummary.paymentQris);
      cart.setCustomerName('Budi');
      cart.setTable('T-03');

      final order = await cart.placeOrder();

      expect(order, isNotNull);
      expect(order!.paymentStatus, OrderSummary.statusQris);
      expect(order.customerName, 'Budi');
      expect(order.id, startsWith('ORD-'));
      expect(order.clientOrderId, isNotEmpty);
      expect(order.tableId, 'T-03');
      expect(repository.orders, hasLength(1));
      expect(cart.isEmpty, isTrue);
    });

    test('metode tunai menghasilkan status menunggu bayar', () async {
      await cart.addItem(menu('M-001'));
      cart.setPaymentMethod(OrderSummary.paymentTunai);

      final order = await cart.placeOrder();

      expect(order!.paymentStatus, OrderSummary.statusTunai);
    });

    test('double-tap checkout hanya membuat satu pesanan', () async {
      await cart.addItem(menu('M-001'));
      cart.setPaymentMethod(OrderSummary.paymentQris);

      await Future.wait([cart.placeOrder(), cart.placeOrder()]);

      expect(repository.orders, hasLength(1));
    });

    test('keranjang kosong tidak bisa checkout', () async {
      expect(await cart.placeOrder(), isNull);
      expect(repository.orders, isEmpty);
    });
  });
}
