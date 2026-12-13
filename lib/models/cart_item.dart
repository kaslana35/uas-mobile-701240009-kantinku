import 'menu_item.dart';
import 'model_codec.dart';

/// Satu baris item di keranjang / snapshot baris `order_items`.
class CartItem {
  final MenuItem menu;
  final int quantity;
  final String note;

  const CartItem({
    required this.menu,
    required this.quantity,
    this.note = '',
  }) : assert(quantity >= 1, 'quantity harus minimal 1');

  /// Harga deterministik dari snapshot menu saat item dimasukkan.
  int get subtotal => menu.price * quantity;

  factory CartItem.fromMap(Map<String, Object?> map, MenuItem menu) {
    return CartItem(
      menu: menu,
      quantity: ModelCodec.integer(map['quantity'] ?? 1, 'quantity'),
      note: ModelCodec.nullableString(map['note']) ?? '',
    );
  }

  Map<String, Object?> toMap() => {
        'menu_id': menu.id,
        'menu_name': menu.name,
        'unit_price': menu.price,
        'quantity': quantity,
        'subtotal': subtotal,
        'note': note,
      };

  /// Membangun item riwayat dari baris `order_items` yang sudah berisi
  /// snapshot nama & harga; field menu lain memakai nilai netral.
  factory CartItem.fromOrderItemMap(Map<String, Object?> map) {
    final snapshot = MenuItem(
      id: ModelCodec.string(map['menu_id'], 'menu_id'),
      name: ModelCodec.string(map['menu_name'], 'menu_name'),
      category: 'Makanan',
      price: ModelCodec.integer(map['unit_price'], 'unit_price'),
      description: null,
      imageUrl: null,
      rating: 0,
      reviewCount: 0,
      isAvailable: true,
      isSynced: true,
      updatedAt: DateTime.fromMillisecondsSinceEpoch(0),
    );
    return CartItem.fromMap(map, snapshot);
  }

  factory CartItem.fromJson(Map<String, dynamic> json) {
    final rawMenu = json['menu'];
    if (rawMenu is! Map) {
      throw FormatException(
        'Field "menu" harus objek, ditemukan ${rawMenu.runtimeType}',
        rawMenu?.toString(),
      );
    }
    return CartItem(
      menu: MenuItem.fromJson(Map<String, dynamic>.from(rawMenu)),
      quantity: ModelCodec.integer(json['quantity'] ?? 1, 'quantity'),
      note: ModelCodec.nullableString(json['note']) ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
        'menu': menu.toJson(),
        'quantity': quantity,
        'subtotal': subtotal,
        'note': note,
      };

  @override
  String toString() => 'CartItem(${menu.name} x$quantity, $note)';
}
