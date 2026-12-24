import 'dart:developer' as developer;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../models/cart_item.dart';
import '../models/menu_item.dart';
import '../models/order_summary.dart';
import '../repositories/menu_repository.dart';
import '../services/remote_api_service.dart';
import '../utils/price_calculator.dart';

/// State keranjang lintas halaman. Semua angka dihitung PriceCalculator.
class CartProvider extends ChangeNotifier {
  static const String _localOrdersKey = 'kantinku_local_order_ids';
  final MenuRepository _repository;

  CartProvider(this._repository);

  final List<CartItem> _items = [];
  String _customerName = '';
  String _selectedTableId = '';
  String _paymentMethod = OrderSummary.paymentTunai;
  String? _errorMessage;
  bool _isSubmitting = false;
  OrderSummary? _lastOrder;
  List<OrderSummary> _orders = [];

  List<CartItem> get items => List.unmodifiable(_items);
  int get itemCount => _items.length;
  int get totalItems => PriceCalculator.totalItems(_items);
  int get totalPrice => PriceCalculator.totalPrice(_items);
  String get customerName => _customerName;
  String get selectedTableId => _selectedTableId;
  String get paymentMethod => _paymentMethod;
  String? get errorMessage => _errorMessage;
  bool get isSubmitting => _isSubmitting;
  bool get isEmpty => _items.isEmpty;
  OrderSummary? get lastOrder => _lastOrder;
  List<OrderSummary> get orders => List.unmodifiable(_orders);

  Future<void> addItem(
    MenuItem menu, {
    int quantity = 1,
    String note = '',
  }) async {
    if (!menu.isAvailable || quantity < 1) return;

    final index = _items.indexWhere((item) => item.menu.id == menu.id);
    if (index == -1) {
      _items.add(CartItem(menu: menu, quantity: quantity, note: note));
    } else {
      final current = _items[index];
      _items[index] = CartItem(
        menu: menu,
        quantity: current.quantity + quantity,
        note: note.isEmpty ? current.note : note,
      );
    }
    notifyListeners();
  }

  void updateQuantity(String menuId, int delta) {
    final index = _items.indexWhere((item) => item.menu.id == menuId);
    if (index == -1) return;

    final current = _items[index];
    final next = current.quantity + delta;
    if (next < 1) {
      _items.removeAt(index);
    } else {
      _items[index] = CartItem(
        menu: current.menu,
        quantity: next,
        note: current.note,
      );
    }
    notifyListeners();
  }

  void updateNote(String menuId, String note) {
    final index = _items.indexWhere((item) => item.menu.id == menuId);
    if (index == -1) return;

    final current = _items[index];
    _items[index] = CartItem(
      menu: current.menu,
      quantity: current.quantity,
      note: note,
    );
    notifyListeners();
  }

  void removeItem(String menuId) {
    _items.removeWhere((item) => item.menu.id == menuId);
    notifyListeners();
  }

  void clear() {
    _items.clear();
    _customerName = '';
    _selectedTableId = '';
    notifyListeners();
  }

  void setTable(String tableId) {
    _selectedTableId = tableId;
    notifyListeners();
  }

  void setCustomerName(String name) {
    _customerName = name.trim();
    notifyListeners();
  }

  /// Memuat riwayat pesanan dari SQLite via repository.
  Future<Set<String>> _localOrderIds() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_localOrdersKey) ?? const <String>[];
    return raw.toSet();
  }

  Future<void> _rememberLocalOrder(String orderId) async {
    final prefs = await SharedPreferences.getInstance();
    final ids = (prefs.getStringList(_localOrdersKey) ?? <String>[]).toSet();
    ids.add(orderId);
    await prefs.setStringList(_localOrdersKey, ids.toList());
  }

  Future<void> loadOrders() async {
    final all = await _repository.getOrders();
    final localIds = await _localOrderIds();
    _orders = all.where((o) => localIds.contains(o.id) || localIds.contains(o.clientOrderId)).toList();
    notifyListeners();
  }

  Future<bool> updateOrderStatus(String orderId, String orderStatus) async {
    try {
      final updated = await _repository.updateOrderStatus(orderId, orderStatus);
      _orders = _orders.map((o) => o.id == orderId ? updated : o).toList();
      _errorMessage = null;
      notifyListeners();
      return true;
    } on ApiException catch (error, stack) {
      developer.log('updateOrderStatus gagal: $error',
          name: 'CartProvider', error: error, stackTrace: stack, level: 900);
      _errorMessage = 'Gagal memperbarui status: ${error.message}';
      notifyListeners();
      return false;
    }
  }

  Future<bool> markPaid(String orderId) async {
    try {
      final updated = await _repository.updatePaymentStatus(orderId, OrderSummary.statusTunaiLunas);
      _orders = _orders.map((o) => o.id == orderId ? updated : o).toList();
      _errorMessage = null;
      notifyListeners();
      return true;
    } on ApiException catch (error, stack) {
      developer.log('markPaid gagal: $error',
          name: 'CartProvider', error: error, stackTrace: stack, level: 900);
      _errorMessage = 'Gagal memperbarui pembayaran: ${error.message}';
      notifyListeners();
      return false;
    }
  }

  Future<bool> finishOrder(OrderSummary order) async {
    try {
      final updated = await _repository.finishOrder(order.id, order.clientOrderId);
      _orders = _orders.map((o) => o.id == order.id ? updated : o).toList();
      _errorMessage = null;
      notifyListeners();
      return true;
    } on ApiException catch (error, stack) {
      developer.log('finishOrder gagal: $error',
          name: 'CartProvider', error: error, stackTrace: stack, level: 900);
      _errorMessage = 'Gagal menyelesaikan pesanan: ${error.message}';
      notifyListeners();
      return false;
    }
  }

  void setPaymentMethod(String method) {
    if (method != OrderSummary.paymentTunai &&
        method != OrderSummary.paymentQris) {
      throw ArgumentError.value(method, 'method', 'Metode harus tunai atau qris');
    }
    _paymentMethod = method;
    _errorMessage = null;
    notifyListeners();
  }

  /// Membuat satu pesanan. Guard [isSubmitting] mencegah double-tap.
  Future<OrderSummary?> placeOrder() async {
    if (_isSubmitting || _items.isEmpty) return null;

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final now = DateTime.now();
      final stamp = '${now.year.toString().padLeft(4, '0')}'
          '${now.month.toString().padLeft(2, '0')}'
          '${now.day.toString().padLeft(2, '0')}';
      final suffix = (now.millisecondsSinceEpoch % 1000)
          .toString()
          .padLeft(3, '0');

      final order = OrderSummary(
        id: 'ORD-$stamp-$suffix',
        clientOrderId: const Uuid().v4(),
        tableId: _selectedTableId,
        customerName: _customerName,
        totalItems: totalItems,
        totalPrice: totalPrice,
        paymentMethod: _paymentMethod,
        paymentStatus: OrderSummary.statusFor(_paymentMethod),
        createdAt: now,
        items: List<CartItem>.from(_items),
      );

      await _repository.submitOrder(order);
      await _rememberLocalOrder(order.id);
      await _rememberLocalOrder(order.clientOrderId);
      _lastOrder = order;
      _orders = [order, ..._orders.where((o) => o.id != order.id)];
      _items.clear();
      _customerName = '';
      _selectedTableId = '';
      return order;
    } on ApiException catch (error, stack) {
      developer.log(
        'placeOrder gagal: $error',
        name: 'CartProvider',
        error: error,
        stackTrace: stack,
        level: 900,
      );
      _errorMessage = 'Pesanan gagal dikirim: ${error.message}';
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }
}
