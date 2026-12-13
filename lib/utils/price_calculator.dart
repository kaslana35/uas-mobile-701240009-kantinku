import '../models/cart_item.dart';

/// Kalkulator harga murni: tidak bergantung UI, waktu, atau angka acak.
class PriceCalculator {
  const PriceCalculator._();

  static int subtotal({required int unitPrice, required int quantity}) {
    if (unitPrice < 0) {
      throw ArgumentError.value(unitPrice, 'unitPrice', 'Harga tidak boleh negatif');
    }
    if (quantity < 0) {
      throw ArgumentError.value(quantity, 'quantity', 'Jumlah tidak boleh negatif');
    }
    return unitPrice * quantity;
  }

  static int totalItems(Iterable<CartItem> items) =>
      items.fold<int>(0, (total, item) => total + item.quantity);

  static int totalPrice(Iterable<CartItem> items) =>
      items.fold<int>(0, (total, item) => total + item.subtotal);

  /// Alias deterministik untuk [totalPrice].
  static int totalFromCartItems(Iterable<CartItem> items) => totalPrice(items);

  /// Format Rupiah tanpa paket `intl`: "Rp 15.000", "Rp 1.000.000".
  static String formatRupiah(int amount) {
    final negative = amount < 0;
    final digits = amount.abs().toString();
    final buffer = StringBuffer();
    for (var i = 0; i < digits.length; i++) {
      if (i > 0 && (digits.length - i) % 3 == 0) buffer.write('.');
      buffer.write(digits[i]);
    }
    return '${negative ? '-' : ''}Rp $buffer';
  }
}
