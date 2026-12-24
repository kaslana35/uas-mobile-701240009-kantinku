import 'cart_item.dart';
import 'model_codec.dart';

/// Header pesanan beserta item-itemnya.
class OrderSummary {
  static const String paymentTunai = 'tunai';
  static const String paymentQris = 'qris';
  static const String statusTunai = 'Menunggu Pembayaran di Kantin';
  static const String statusTunaiLunas = 'Lunas (Tunai)';
  static const String statusQris = 'Lunas (QRIS)';

  static const String orderDiterima = 'Diterima';
  static const String orderDiproses = 'Diproses';
  static const String orderSiap = 'Siap Diambil';
  static const String orderSelesai = 'Selesai';
  static const String orderDibatalkan = 'Dibatalkan';
  static const List<String> orderStatuses = [
    orderDiterima,
    orderDiproses,
    orderSiap,
    orderSelesai,
    orderDibatalkan,
  ];

  final String id;
  final String clientOrderId; // UUID unik dari perangkat, anti-duplikat retry
  final String tableId; // meja yang dipilih saat checkout (opsional)
  final String customerName;
  final int totalItems;
  final int totalPrice;
  final String paymentMethod;
  final String paymentStatus;
  final String orderStatus;
  final bool isSynced;
  final DateTime createdAt;
  final List<CartItem> items;

  const OrderSummary({
    required this.id,
    this.clientOrderId = '',
    this.tableId = '',
    this.customerName = '',
    required this.totalItems,
    required this.totalPrice,
    required this.paymentMethod,
    required this.paymentStatus,
    this.orderStatus = orderDiterima,
    this.isSynced = false,
    required this.createdAt,
    required this.items,
  });

  /// Status pembayaran bersifat closed-world sesuai metodenya.
  static String statusFor(String method) =>
      method == paymentQris ? statusQris : statusTunai;

  factory OrderSummary.fromMap(
    Map<String, Object?> orderMap,
    List<Map<String, Object?>> itemMaps,
  ) {
    return OrderSummary(
      id: ModelCodec.string(orderMap['id'], 'id'),
      clientOrderId:
          ModelCodec.nullableString(orderMap['client_order_id']) ?? '',
      tableId: ModelCodec.nullableString(orderMap['table_id']) ?? '',
      customerName: ModelCodec.nullableString(orderMap['customer_name']) ?? '',
      totalItems: ModelCodec.integer(orderMap['total_items'], 'total_items'),
      totalPrice: ModelCodec.integer(orderMap['total_price'], 'total_price'),
      paymentMethod:
          ModelCodec.string(orderMap['payment_method'], 'payment_method'),
      paymentStatus:
          ModelCodec.string(orderMap['payment_status'], 'payment_status'),
      orderStatus: ModelCodec.nullableString(orderMap['order_status']) ?? orderDiterima,
      isSynced: ModelCodec.boolean(orderMap['is_synced'] ?? 0, 'is_synced'),
      createdAt: ModelCodec.dateTime(orderMap['created_at'], 'created_at'),
      items: itemMaps.map(CartItem.fromOrderItemMap).toList(),
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'client_order_id': clientOrderId,
        'table_id': tableId,
        'customer_name': customerName,
        'total_items': totalItems,
        'total_price': totalPrice,
        'payment_method': paymentMethod,
        'payment_status': paymentStatus,
        'order_status': orderStatus,
        'is_synced': isSynced ? 1 : 0,
        'created_at': createdAt.toIso8601String(),
      };

  List<Map<String, Object?>> toItemMaps() => items.map((item) {
        return <String, Object?>{
          'order_id': id,
          ...item.toMap(),
        };
      }).toList();

  factory OrderSummary.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    if (rawItems is! List) {
      throw FormatException(
        'Field "items" harus List, ditemukan ${rawItems.runtimeType}',
        rawItems?.toString(),
      );
    }
    final items = rawItems.map((entry) {
      if (entry is! Map) {
        throw FormatException(
          'Setiap item harus objek, ditemukan ${entry.runtimeType}',
          entry?.toString(),
        );
      }
      return CartItem.fromJson(Map<String, dynamic>.from(entry));
    }).toList();

    return OrderSummary(
      id: ModelCodec.string(json['id'], 'id'),
      clientOrderId: ModelCodec.nullableString(
            json['clientOrderId'] ?? json['client_order_id'],
          ) ??
          '',
      tableId:
          ModelCodec.nullableString(json['tableId'] ?? json['table_id']) ?? '',
      customerName:
          ModelCodec.nullableString(json['customerName'] ?? json['customer_name']) ?? '',
      totalItems: ModelCodec.integer(json['totalItems'] ?? json['total_items'], 'totalItems'),
      totalPrice: ModelCodec.integer(json['totalPrice'] ?? json['total_price'], 'totalPrice'),
      paymentMethod: ModelCodec.string(
        json['paymentMethod'] ?? json['payment_method'],
        'paymentMethod',
      ),
      paymentStatus: ModelCodec.string(
        json['paymentStatus'] ?? json['payment_status'],
        'paymentStatus',
      ),
      orderStatus: ModelCodec.nullableString(
            json['orderStatus'] ?? json['order_status'],
          ) ??
          orderDiterima,
      isSynced: ModelCodec.boolean(
        json['isSynced'] ?? json['is_synced'] ?? 0,
        'isSynced',
      ),
      createdAt: ModelCodec.dateTime(
        json['createdAt'] ?? json['created_at'],
        'createdAt',
      ),
      items: items,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'clientOrderId': clientOrderId,
        'tableId': tableId,
        'customerName': customerName,
        'totalItems': totalItems,
        'totalPrice': totalPrice,
        'paymentMethod': paymentMethod,
        'paymentStatus': paymentStatus,
        'orderStatus': orderStatus,
        'isSynced': isSynced ? 1 : 0,
        'createdAt': createdAt.toIso8601String(),
        'items': items.map((item) => item.toJson()).toList(),
      };

  OrderSummary copyWith({String? orderStatus, bool? isSynced}) {
    return OrderSummary(
      id: id,
      clientOrderId: clientOrderId,
      tableId: tableId,
      customerName: customerName,
      totalItems: totalItems,
      totalPrice: totalPrice,
      paymentMethod: paymentMethod,
      paymentStatus: paymentStatus,
      orderStatus: orderStatus ?? this.orderStatus,
      isSynced: isSynced ?? this.isSynced,
      createdAt: createdAt,
      items: items,
    );
  }

  @override
  String toString() => 'OrderSummary($id, $paymentMethod, $totalPrice, $orderStatus)';
}
