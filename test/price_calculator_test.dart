import 'package:flutter_test/flutter_test.dart';
import 'package:kantinku/models/cart_item.dart';
import 'package:kantinku/models/menu_item.dart';
import 'package:kantinku/utils/price_calculator.dart';

MenuItem menu(String id, int price) => MenuItem(
      id: id,
      name: id,
      category: 'Makanan',
      price: price,
      updatedAt: DateTime.utc(2026, 12, 12),
    );

void main() {
  group('PriceCalculator', () {
    test('subtotal = unitPrice * quantity', () {
      expect(
        PriceCalculator.subtotal(unitPrice: 15000, quantity: 2),
        30000,
      );
      expect(PriceCalculator.subtotal(unitPrice: 15000, quantity: 0), 0);
    });

    test('harga atau jumlah negatif ditolak', () {
      expect(
        () => PriceCalculator.subtotal(unitPrice: -1, quantity: 1),
        throwsArgumentError,
      );
      expect(
        () => PriceCalculator.subtotal(unitPrice: 1000, quantity: -1),
        throwsArgumentError,
      );
    });

    test('totalItems menjumlahkan semua kuantitas', () {
      final items = [
        CartItem(menu: menu('M-001', 15000), quantity: 2),
        CartItem(menu: menu('M-002', 5000), quantity: 1),
      ];
      expect(PriceCalculator.totalItems(items), 3);
      expect(PriceCalculator.totalItems(const []), 0);
    });

    test('totalPrice deterministik untuk beberapa item', () {
      final items = [
        CartItem(menu: menu('M-001', 15000), quantity: 2),
        CartItem(menu: menu('M-002', 5000), quantity: 1),
      ];
      expect(PriceCalculator.totalPrice(items), 35000);
      expect(PriceCalculator.totalFromCartItems(items), 35000);
    });

    test('formatRupiah mengikuti format Indonesia', () {
      expect(PriceCalculator.formatRupiah(0), 'Rp 0');
      expect(PriceCalculator.formatRupiah(999), 'Rp 999');
      expect(PriceCalculator.formatRupiah(1000), 'Rp 1.000');
      expect(PriceCalculator.formatRupiah(15000), 'Rp 15.000');
      expect(PriceCalculator.formatRupiah(1000000), 'Rp 1.000.000');
      expect(PriceCalculator.formatRupiah(-5000), '-Rp 5.000');
    });
  });
}
