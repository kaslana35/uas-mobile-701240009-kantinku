import 'dart:developer' as developer;

import '../models/menu_item.dart';
import '../models/order_summary.dart';
import '../models/stall.dart';
import '../services/remote_api_service.dart';

/// Error bisnis dari lapisan repository (bukan error jaringan).
class RepositoryException implements Exception {
  final String message;

  const RepositoryException(this.message);

  @override
  String toString() => 'RepositoryException: $message';
}

/// Arsitektur REST-only: semua operasi langsung ke `RemoteApiService`.
class MenuRepository {
  final RemoteApiService remote;

  MenuRepository({required this.remote});

  Future<List<MenuItem>> getCachedMenus() => remote.fetchMenus();

  Future<List<MenuItem>> loadMenus() => remote.fetchMenus();

  Future<List<Stall>> getStalls() => remote.fetchStalls();

  Future<bool> syncMenus() async {
    try {
      await remote.fetchStalls();
      await remote.fetchMenus();
      return true;
    } on ApiException catch (error, stack) {
      developer.log(
        'Sync menu gagal: $error',
        name: 'MenuRepository',
        error: error,
        stackTrace: stack,
        level: 900,
      );
      return false;
    }
  }

  Future<bool> syncStalls() async {
    try {
      await remote.fetchStalls();
      return true;
    } on ApiException catch (error, stack) {
      developer.log(
        'Sync lapak gagal: $error',
        name: 'MenuRepository',
        error: error,
        stackTrace: stack,
        level: 900,
      );
      return false;
    }
  }

  Future<void> createMenu(MenuItem menu) => remote.createMenu(menu);

  Future<void> updateMenu(MenuItem menu) => remote.updateMenu(menu);

  Future<void> deleteMenu(String id) => remote.deleteMenu(id);

  Future<void> createStall(Stall stall) => remote.createStall(stall);

  Future<void> updateStall(Stall stall) => remote.updateStall(stall);

  Future<void> deleteStall(String id) => remote.deleteStall(id);

  Future<void> submitOrder(OrderSummary order) => remote.sendOrder(order);

  Future<List<OrderSummary>> getOrders() => remote.fetchOrders();

  Future<OrderSummary> updateOrderStatus(String orderId, String orderStatus) =>
      remote.updateOrderStatus(orderId, orderStatus);

  Future<OrderSummary> updatePaymentStatus(String orderId, String paymentStatus) =>
      remote.updatePaymentStatus(orderId, paymentStatus);

  Future<OrderSummary> finishOrder(String orderId, String clientOrderId) =>
      remote.finishOrder(orderId, clientOrderId);

  Future<String> uploadImage({required List<int> bytes, required String filename}) =>
      remote.uploadImage(bytes: bytes, filename: filename);
}
