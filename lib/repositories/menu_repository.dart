import 'dart:developer' as developer;

import 'package:sqflite/sqflite.dart' show DatabaseException;

import '../models/menu_item.dart';
import '../models/order_summary.dart';
import '../models/stall.dart';
import '../services/local_db_service.dart';
import '../services/remote_api_service.dart';

/// Error bisnis dari lapisan repository (bukan error jaringan).
class RepositoryException implements Exception {
  final String message;

  const RepositoryException(this.message);

  @override
  String toString() => 'RepositoryException: $message';
}

/// Mengatur alur hybrid: baca SQLite instan, sinkron REST API di latar
/// belakang, dan tetap aman saat offline.
class MenuRepository {
  final LocalDbService local;
  final RemoteApiService remote;

  MenuRepository({required this.local, required this.remote});

  Future<List<MenuItem>> getCachedMenus() => local.getMenus();

  Future<List<MenuItem>> loadMenus() async {
    await syncMenus();
    return local.getMenus();
  }

  Future<List<Stall>> getStalls() => local.getStalls();

  /// Sinkronisasi lapak dilakukan lebih dulu karena menu mereferensikannya.
  Future<bool> syncStalls() async {
    try {
      for (final id in await local.getPendingStallDeleteIds()) {
        try {
          await remote.deleteStall(id);
          await local.deleteStall(id);
        } on ApiException catch (error, stack) {
          developer.log(
            'Pending delete stall $id gagal: $error',
            name: 'MenuRepository',
            error: error,
            stackTrace: stack,
            level: 900,
          );
          if (error.statusCode != 404) return false;
        } on DatabaseException catch (error, stack) {
          developer.log(
            'Pending delete stall $id terkendala FK: $error',
            name: 'MenuRepository',
            error: error,
            stackTrace: stack,
            level: 900,
          );
        }
      }

      for (final stall in await local.getPendingStalls()) {
        try {
          await remote.updateStall(stall);
        } on ApiException catch (error, stack) {
          if (error.statusCode != 404) {
            developer.log(
              'Sinkron stall ${stall.id} gagal: $error',
              name: 'MenuRepository',
              error: error,
              stackTrace: stack,
              level: 900,
            );
            return false;
          }
          await remote.createStall(stall);
        }
        await local.markStallSynced(stall.id);
      }

      final remoteStalls = await remote.fetchStalls();
      await local.upsertStalls(remoteStalls);
      return true;
    } on ApiException catch (error, stack) {
      developer.log(
        'Sync stall gagal (offline): $error',
        name: 'MenuRepository',
        error: error,
        stackTrace: stack,
        level: 900,
      );
      return false;
    }
  }

  Future<bool> syncMenus() async {
    if (!await syncStalls()) return false;
    try {
      for (final id in await local.getPendingDeleteIds()) {
        try {
          await remote.deleteMenu(id);
          await local.deleteMenu(id);
        } on ApiException catch (error, stack) {
          developer.log(
            'Pending delete $id gagal: $error',
            name: 'MenuRepository',
            error: error,
            stackTrace: stack,
            level: 900,
          );
          // 404 = sudah terhapus di server; tombstone tetap disembunyikan.
          if (error.statusCode != 404) return false;
        } on DatabaseException catch (error, stack) {
          // FK RESTRICT: menu dipertahankan sebagai tombstone tersembunyi.
          developer.log(
            'Pending delete $id terkendala FK: $error',
            name: 'MenuRepository',
            error: error,
            stackTrace: stack,
            level: 900,
          );
        }
      }

      for (final menu in await local.getPendingMenus()) {
        try {
          await remote.updateMenu(menu);
        } on ApiException catch (error, stack) {
          if (error.statusCode != 404) {
            developer.log(
              'Sinkron menu ${menu.id} gagal: $error',
              name: 'MenuRepository',
              error: error,
              stackTrace: stack,
              level: 900,
            );
            return false;
          }
          developer.log(
            'Menu ${menu.id} belum ada di server, dikirim via POST',
            name: 'MenuRepository',
          );
          await remote.createMenu(menu);
        }
        await local.markMenuSynced(menu.id);
      }

      final remoteMenus = await remote.fetchMenus();
      await local.upsertMenus(remoteMenus);
      return true;
    } on ApiException catch (error, stack) {
      developer.log(
        'Sync gagal (offline): $error',
        name: 'MenuRepository',
        error: error,
        stackTrace: stack,
        level: 900,
      );
      return false;
    }
    // DatabaseException sengaja tidak ditangkap di sini: error database
    // bukan berarti offline. MenuProvider akan menampilkannya sebagai error.
  }

  Future<void> createMenu(MenuItem menu) async {
    await local.insertMenu(menu);
    try {
      await remote.createMenu(menu);
      await local.markMenuSynced(menu.id);
    } on ApiException catch (error, stack) {
      developer.log(
        'createMenu ${menu.id} pending: $error',
        name: 'MenuRepository',
        error: error,
        stackTrace: stack,
        level: 900,
      );
      // statusCode null = gagal jaringan; biarkan is_synced = 0.
      if (error.statusCode != null) rethrow;
    }
  }

  Future<void> updateMenu(MenuItem menu) async {
    await local.updateMenu(menu);
    try {
      await remote.updateMenu(menu);
      await local.markMenuSynced(menu.id);
    } on ApiException catch (error, stack) {
      developer.log(
        'updateMenu ${menu.id} pending: $error',
        name: 'MenuRepository',
        error: error,
        stackTrace: stack,
        level: 900,
      );
      if (error.statusCode != null) rethrow;
    }
  }

  Future<void> deleteMenu(String id) async {
    try {
      await remote.deleteMenu(id);
      await local.deleteMenu(id);
    } on ApiException catch (error, stack) {
      developer.log(
        'deleteMenu $id: $error',
        name: 'MenuRepository',
        error: error,
        stackTrace: stack,
        level: 900,
      );
      await local.markPendingDelete(id);
      if (error.statusCode != null) rethrow;
    } on DatabaseException catch (error, stack) {
      developer.log(
        'deleteMenu $id terkendala FK: $error',
        name: 'MenuRepository',
        error: error,
        stackTrace: stack,
        level: 900,
      );
      await local.markPendingDelete(id);
      throw const RepositoryException(
        'Menu sudah pernah dipesan sehingga tidak dapat dihapus permanen.',
      );
    }
  }

  Future<void> submitOrder(OrderSummary order) async {
    await local.saveOrder(order);
    try {
      await remote.sendOrder(order);
      await local.markOrderSynced(order.id);
    } on ApiException catch (error, stack) {
      developer.log(
        'submitOrder ${order.id} pending: $error',
        name: 'MenuRepository',
        error: error,
        stackTrace: stack,
        level: 900,
      );
      if (error.statusCode != null) rethrow;
    }
  }

  Future<List<OrderSummary>> getOrders() => local.getOrders();

  // --- Lapak ---

  Future<void> createStall(Stall stall) async {
    await local.insertStall(stall);
    try {
      await remote.createStall(stall);
      await local.markStallSynced(stall.id);
    } on ApiException catch (error, stack) {
      developer.log(
        'createStall ${stall.id} pending: $error',
        name: 'MenuRepository',
        error: error,
        stackTrace: stack,
        level: 900,
      );
      if (error.statusCode != null) rethrow;
    }
  }

  Future<void> updateStall(Stall stall) async {
    await local.updateStall(stall);
    try {
      await remote.updateStall(stall);
      await local.markStallSynced(stall.id);
    } on ApiException catch (error, stack) {
      developer.log(
        'updateStall ${stall.id} pending: $error',
        name: 'MenuRepository',
        error: error,
        stackTrace: stack,
        level: 900,
      );
      if (error.statusCode != null) rethrow;
    }
  }

  Future<void> deleteStall(String id) async {
    try {
      await remote.deleteStall(id);
      await local.deleteStall(id);
    } on ApiException catch (error, stack) {
      developer.log(
        'deleteStall $id: $error',
        name: 'MenuRepository',
        error: error,
        stackTrace: stack,
        level: 900,
      );
      await local.markStallPendingDelete(id);
      if (error.statusCode != null) rethrow;
    } on DatabaseException catch (error, stack) {
      developer.log(
        'deleteStall $id terkendala FK: $error',
        name: 'MenuRepository',
        error: error,
        stackTrace: stack,
        level: 900,
      );
      await local.markStallPendingDelete(id);
      throw const RepositoryException(
        'Lapak masih memiliki menu sehingga tidak dapat dihapus permanen.',
      );
    }
  }
}
