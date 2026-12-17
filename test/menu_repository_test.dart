import 'package:flutter_test/flutter_test.dart';
import 'package:kantinku/models/cart_item.dart';
import 'package:kantinku/models/menu_item.dart';
import 'package:kantinku/models/order_summary.dart';
import 'package:kantinku/models/stall.dart';
import 'package:kantinku/repositories/menu_repository.dart';
import 'package:kantinku/services/local_db_service.dart';
import 'package:kantinku/services/remote_api_service.dart';
import 'package:sqflite/sqflite.dart' show DatabaseException;

class FakeDbException extends DatabaseException {
  FakeDbException(super.message);

  @override
  int? getResultCode() => 787; // SQLITE_CONSTRAINT_FOREIGNKEY

  @override
  Object? get result => null;
}

MenuItem sampleMenu({String id = 'M-001', bool synced = true}) => MenuItem(
      id: id,
      name: 'Menu $id',
      category: 'Makanan',
      price: 15000,
      isSynced: synced,
      updatedAt: DateTime.utc(2026, 12, 14),
    );

OrderSummary sampleOrder() => OrderSummary(
      id: 'ORD-20261214-001',
      totalItems: 1,
      totalPrice: 15000,
      paymentMethod: OrderSummary.paymentQris,
      paymentStatus: OrderSummary.statusQris,
      createdAt: DateTime.utc(2026, 12, 14, 4),
      items: [
        CartItem(menu: sampleMenu(), quantity: 1, note: ''),
      ],
    );

class FakeLocalDbService extends LocalDbService {
  final Map<String, MenuItem> menus = {};
  final Set<String> pendingDeletes = {};
  final List<OrderSummary> orders = [];
  final Set<String> syncedOrders = {};
  final Map<String, Stall> stalls = {};
  final Set<String> pendingStallDeletes = {};
  bool failStallSyncWithDb = false;
  bool failDeleteWithFk = false;
  bool failSyncWithDb = false;

  @override
  Future<void> init() async {}

  @override
  Future<List<MenuItem>> getMenus() async =>
      menus.values.where((m) => !pendingDeletes.contains(m.id)).toList();

  @override
  Future<MenuItem?> getMenu(String id) async => menus[id];

  @override
  Future<void> upsertMenus(List<MenuItem> items) async {
    for (final item in items) {
      menus[item.id] = item.copyWith(isSynced: true);
      pendingDeletes.remove(item.id);
    }
  }

  @override
  Future<void> insertMenu(MenuItem item) async =>
      menus[item.id] = item.copyWith(isSynced: false);

  @override
  Future<void> updateMenu(MenuItem item) async {
    if (menus.containsKey(item.id)) {
      menus[item.id] = item.copyWith(isSynced: false);
    }
  }

  @override
  Future<void> deleteMenu(String id) async {
    if (failDeleteWithFk) {
      throw FakeDbException('FOREIGN KEY constraint failed');
    }
    menus.remove(id);
    pendingDeletes.remove(id);
  }

  @override
  Future<void> markMenuSynced(String id) async {
    final item = menus[id];
    if (item != null) menus[id] = item.copyWith(isSynced: true);
  }

  @override
  Future<List<MenuItem>> getPendingMenus() async => menus.values
      .where((m) => !m.isSynced && !pendingDeletes.contains(m.id))
      .toList();

  @override
  Future<List<String>> getPendingDeleteIds() async {
    if (failSyncWithDb) throw FakeDbException('database error');
    return pendingDeletes.toList();
  }

  @override
  Future<void> markPendingDelete(String id) async => pendingDeletes.add(id);

  @override
  Future<void> saveOrder(OrderSummary order) async => orders.add(order);

  @override
  Future<void> markOrderSynced(String id) async => syncedOrders.add(id);

  @override
  Future<List<OrderSummary>> getOrders() async => orders;

  @override
  Future<List<Stall>> getStalls() async => stalls.values
      .where((stall) => !pendingStallDeletes.contains(stall.id))
      .toList();

  @override
  Future<Stall?> getStall(String id) async => stalls[id];

  @override
  Future<void> upsertStalls(List<Stall> items) async {
    for (final item in items) {
      stalls[item.id] = item.copyWith(isSynced: true);
      pendingStallDeletes.remove(item.id);
    }
  }

  @override
  Future<void> insertStall(Stall item) async =>
      stalls[item.id] = item.copyWith(isSynced: false);

  @override
  Future<void> updateStall(Stall item) async {
    if (stalls.containsKey(item.id)) {
      stalls[item.id] = item.copyWith(isSynced: false);
    }
  }

  @override
  Future<void> deleteStall(String id) async {
    if (failDeleteWithFk) {
      throw FakeDbException('FOREIGN KEY constraint failed');
    }
    stalls.remove(id);
    pendingStallDeletes.remove(id);
  }

  @override
  Future<void> markStallSynced(String id) async {
    final item = stalls[id];
    if (item != null) stalls[id] = item.copyWith(isSynced: true);
  }

  @override
  Future<List<Stall>> getPendingStalls() async => stalls.values
      .where((stall) => !stall.isSynced && !pendingStallDeletes.contains(stall.id))
      .toList();

  @override
  Future<List<String>> getPendingStallDeleteIds() async {
    if (failStallSyncWithDb) throw FakeDbException('database error');
    return pendingStallDeletes.toList();
  }

  @override
  Future<void> markStallPendingDelete(String id) async =>
      pendingStallDeletes.add(id);
}

class FakeRemoteApiService extends RemoteApiService {
  final Map<String, MenuItem> menus = {};
  final Map<String, Stall> stalls = {};
  final List<OrderSummary> receivedOrders = [];
  bool offline = false;

  void _check() {
    if (offline) throw const ApiException('offline');
  }

  @override
  Future<List<MenuItem>> fetchMenus() async {
    _check();
    return menus.values.toList();
  }

  @override
  Future<MenuItem> createMenu(MenuItem item) async {
    _check();
    menus[item.id] = item;
    return item;
  }

  @override
  Future<MenuItem> updateMenu(MenuItem item) async {
    _check();
    if (!menus.containsKey(item.id)) {
      throw ApiException('not found', statusCode: 404);
    }
    menus[item.id] = item;
    return item;
  }

  @override
  Future<void> deleteMenu(String id) async {
    _check();
    if (!menus.containsKey(id)) {
      throw ApiException('not found', statusCode: 404);
    }
    menus.remove(id);
  }

  @override
  Future<void> sendOrder(OrderSummary order) async {
    _check();
    receivedOrders.add(order);
  }

  @override
  Future<List<Stall>> fetchStalls() async {
    _check();
    return stalls.values.toList();
  }

  @override
  Future<Stall> createStall(Stall stall) async {
    _check();
    stalls[stall.id] = stall;
    return stall;
  }

  @override
  Future<Stall> updateStall(Stall stall) async {
    _check();
    if (!stalls.containsKey(stall.id)) {
      throw ApiException('not found', statusCode: 404);
    }
    stalls[stall.id] = stall;
    return stall;
  }

  @override
  Future<void> deleteStall(String id) async {
    _check();
    if (!stalls.containsKey(id)) {
      throw ApiException('not found', statusCode: 404);
    }
    stalls.remove(id);
  }
}

void main() {
  late FakeLocalDbService local;
  late FakeRemoteApiService remote;
  late MenuRepository repository;

  setUp(() {
    local = FakeLocalDbService();
    remote = FakeRemoteApiService();
    repository = MenuRepository(local: local, remote: remote);
  });

  group('MenuRepository — online', () {
    test('loadMenus mengambil data REST lalu menyimpan ke cache', () async {
      remote.menus['M-001'] = sampleMenu();

      final result = await repository.loadMenus();

      expect(result, hasLength(1));
      expect(result.first.isSynced, isTrue);
      expect(local.menus['M-001']?.isSynced, isTrue);
    });

    test('menu lokal pending dikirim via POST bila belum ada di server', () async {
      local.menus['M-002'] = sampleMenu(id: 'M-002', synced: false);

      final online = await repository.syncMenus();

      expect(online, isTrue);
      expect(remote.menus.containsKey('M-002'), isTrue);
      expect(local.menus['M-002']?.isSynced, isTrue);
    });
  });

  group('MenuRepository — offline', () {
    test('cache tetap terbaca dan syncMenus mengembalikan false', () async {
      local.menus['M-001'] = sampleMenu();
      remote.offline = true;

      expect(await repository.syncMenus(), isFalse);
      expect(await repository.getCachedMenus(), hasLength(1));
    });

    test('cache kosong + offline menghasilkan list kosong, tidak crash', () async {
      remote.offline = true;

      final result = await repository.loadMenus();

      expect(result, isEmpty);
    });

    test('createMenu offline tetap tersimpan dengan isSynced false', () async {
      remote.offline = true;

      await repository.createMenu(sampleMenu(id: 'M-003'));

      expect(local.menus['M-003']?.isSynced, isFalse);
      expect(remote.menus, isEmpty);
    });

    test('submitOrder offline tetap tersimpan lokal', () async {
      remote.offline = true;

      await repository.submitOrder(sampleOrder());

      expect(local.orders, hasLength(1));
      expect(local.syncedOrders, isEmpty);
      expect(remote.receivedOrders, isEmpty);
    });
  });

  group('MenuRepository — error database', () {
    test('DatabaseException dari sync tidak diubah jadi offline', () async {
      local.failSyncWithDb = true;

      await expectLater(
        repository.syncMenus(),
        throwsA(isA<DatabaseException>()),
      );
    });
  });

  group('MenuRepository — tombstone pending_delete', () {
    test('hapus offline ditandai tombstone dan hilang dari cache', () async {
      local.menus['M-001'] = sampleMenu();
      remote.offline = true;

      await repository.deleteMenu('M-001');

      expect(await local.getMenus(), isEmpty);
      expect(await local.getPendingDeleteIds(), contains('M-001'));
    });

    test('sync memproses tombstone lebih dulu', () async {
      local.menus['M-001'] = sampleMenu();
      local.pendingDeletes.add('M-001');
      remote.menus['M-001'] = sampleMenu();

      final online = await repository.syncMenus();

      expect(online, isTrue);
      expect(remote.menus.containsKey('M-001'), isFalse);
      expect(local.menus.containsKey('M-001'), isFalse);
    });

    test('FK RESTRICT diterjemahkan jadi RepositoryException', () async {
      local.menus['M-001'] = sampleMenu();
      remote.menus['M-001'] = sampleMenu();
      local.failDeleteWithFk = true;

      await expectLater(
        repository.deleteMenu('M-001'),
        throwsA(isA<RepositoryException>()),
      );
      expect(local.pendingDeletes, contains('M-001'));
    });
  });
}
