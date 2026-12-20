import 'dart:developer' as developer;

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';
import 'package:synchronized/synchronized.dart';

import '../models/menu_item.dart';
import '../models/order_summary.dart';
import '../models/stall.dart';

/// Cache lokal SQLite: tabel menus, orders, dan order_items.
class LocalDbService {
  static const String dbName = 'kantinku.db';
  static const int dbVersion = 3;

  final Database? _injected;
  Database? _opened;

  /// Semua operasi tulis diserialisasi agar transaksi tidak bertumpuk.
  final Lock _writeLock = Lock();

  LocalDbService({Database? database}) : _injected = database;

  Future<T> _write<T>(Future<T> Function() action) =>
      _writeLock.synchronized(action);

  /// Update kalau already ada, insert kalau belum.
  /// Tidak memakai REPLACE karena itu menghapus baris dan memicu FK RESTRICT.
  Future<void> _upsertRow(
    String table,
    String id,
    Map<String, Object?> row,
  ) async {
    final db = await database;
    final existing = await db.query(
      table,
      columns: ['id'],
      where: 'id = ?',
      whereArgs: [id],
      limit: 1,
    );
    if (existing.isEmpty) {
      await db.insert(table, row);
    } else {
      await db.update(table, row, where: 'id = ?', whereArgs: [id]);
    }
  }

  Future<Database> get database async {
    final existing = _opened ?? _injected;
    if (existing != null) return existing;
    _opened = await _open();
    return _opened!;
  }

  Future<Database> _open() async {
    final path = p.join(await getDatabasesPath(), dbName);
    return openDatabase(
      path,
      version: dbVersion,
      onConfigure: (db) async {
        // Tanpa ini, ON DELETE CASCADE / RESTRICT tidak ditegakkan SQLite.
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, _) async => _createTables(db),
      onUpgrade: (db, oldVersion, _) async {
        developer.log('Upgrade DB $oldVersion -> $dbVersion', name: 'LocalDbService');
        // Perubahan skema: tabel stalls baru + menus.stall_id.
        await db.execute('DROP TABLE IF EXISTS order_items');
        await db.execute('DROP TABLE IF EXISTS orders');
        await db.execute('DROP TABLE IF EXISTS menus');
        await db.execute('DROP TABLE IF EXISTS stalls');
        await _createTables(db);
      },
    );
  }

  Future<void> _createTables(Database db) async {
    await db.execute('''
      CREATE TABLE stalls (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        owner_name TEXT,
        location TEXT,
        is_available INTEGER NOT NULL DEFAULT 1,
        is_synced INTEGER NOT NULL DEFAULT 0,
        pending_delete INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE menus (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        stall_id TEXT NOT NULL DEFAULT '' REFERENCES stalls(id) ON DELETE RESTRICT,
        price INTEGER NOT NULL,
        description TEXT,
        image_url TEXT,
        rating REAL NOT NULL DEFAULT 4.8,
        review_count INTEGER NOT NULL DEFAULT 0,
        review_preview_1 TEXT,
        review_preview_2 TEXT,
        is_available INTEGER NOT NULL DEFAULT 1,
        is_synced INTEGER NOT NULL DEFAULT 0,
        pending_delete INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE orders (
        id TEXT PRIMARY KEY,
        client_order_id TEXT,
        customer_name TEXT,
        total_items INTEGER NOT NULL,
        total_price INTEGER NOT NULL,
        payment_method TEXT NOT NULL,
        payment_status TEXT NOT NULL,
        is_synced INTEGER NOT NULL DEFAULT 0,
        created_at TEXT NOT NULL
      )
    ''');
    await db.execute('''
      CREATE TABLE order_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        order_id TEXT NOT NULL,
        menu_id TEXT NOT NULL,
        menu_name TEXT NOT NULL,
        unit_price INTEGER NOT NULL,
        quantity INTEGER NOT NULL,
        subtotal INTEGER NOT NULL,
        note TEXT,
        FOREIGN KEY (order_id) REFERENCES orders(id) ON DELETE CASCADE,
        FOREIGN KEY (menu_id) REFERENCES menus(id) ON DELETE RESTRICT
      )
    ''');
  }

  Future<void> init() async {
    await database;
  }

  Future<List<MenuItem>> getMenus() async {
    final db = await database;
    final rows = await db.query(
      'menus',
      where: 'pending_delete = 0',
      orderBy: 'name ASC',
    );
    return rows.map(MenuItem.fromMap).toList();
  }

  Future<MenuItem?> getMenu(String id) async {
    final db = await database;
    final rows = await db.query('menus', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return MenuItem.fromMap(rows.first);
  }

  Future<void> upsertMenus(List<MenuItem> menus) async {
    if (menus.isEmpty) return;
    await _write(() async {
      // Update/insert per-baris; hindari REPLACE yang menghapus parent dan
      // melanggar FK RESTRICT dari order_items.
      for (final menu in menus) {
        final row = menu.toMap()
          ..['is_synced'] = 1
          ..['pending_delete'] = 0;
        await _upsertRow('menus', menu.id, row);
      }
    });
  }

  Future<void> insertMenu(MenuItem menu) async {
    await _write(() async {
      final db = await database;
      final row = menu.toMap()
        ..['is_synced'] = 0
        ..['pending_delete'] = 0;
      await db.insert('menus', row);
    });
  }

  Future<void> updateMenu(MenuItem menu) async {
    await _write(() async {
      final db = await database;
      final row = menu.toMap()..['is_synced'] = 0;
      await db.update('menus', row, where: 'id = ?', whereArgs: [menu.id]);
    });
  }

  Future<void> deleteMenu(String id) async {
    await _write(() async {
      final db = await database;
      await db.delete('menus', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<void> markMenuSynced(String id) async {
    await _write(() async {
      final db = await database;
      await db.update(
        'menus',
        {'is_synced': 1, 'pending_delete': 0},
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  Future<List<MenuItem>> getPendingMenus() async {
    final db = await database;
    final rows = await db.query(
      'menus',
      where: 'pending_delete = 0 AND is_synced = 0',
      orderBy: 'updated_at ASC',
    );
    return rows.map(MenuItem.fromMap).toList();
  }

  Future<List<String>> getPendingDeleteIds() async {
    final db = await database;
    final rows = await db.query(
      'menus',
      columns: ['id'],
      where: 'pending_delete = 1',
    );
    return rows.map((row) => row['id'] as String).toList();
  }

  Future<void> markPendingDelete(String id) async {
    await _write(() async {
      final db = await database;
      await db.update(
        'menus',
        {'pending_delete': 1, 'is_synced': 0},
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  Future<void> saveOrder(OrderSummary order) async {
    await _write(() async {
      final db = await database;
      // Ditulis berurutan di dalam lock; tidak memakai db.transaction agar
      // tidak terjadi BEGIN bertumpuk saat sinkronisasi berjalan bersamaan.
      await db.insert('orders', order.toMap());
      for (final item in order.toItemMaps()) {
        await db.insert('order_items', item);
      }
    });
  }

  Future<void> markOrderSynced(String id) async {
    await _write(() async {
      final db = await database;
      await db.update('orders', {'is_synced': 1}, where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<List<OrderSummary>> getOrders() async {
    final db = await database;
    final orderRows = await db.query('orders', orderBy: 'created_at DESC');
    if (orderRows.isEmpty) return [];

    final ids = orderRows.map((row) => row['id'] as String).toList();
    final placeholders = List.filled(ids.length, '?').join(', ');
    final itemRows = await db.query(
      'order_items',
      where: 'order_id IN ($placeholders)',
      whereArgs: ids,
      orderBy: 'id ASC',
    );

    final byOrder = <String, List<Map<String, Object?>>>{};
    for (final row in itemRows) {
      final orderId = row['order_id'] as String;
      (byOrder[orderId] ??= []).add(row);
    }
    return orderRows
        .map((row) => OrderSummary.fromMap(row, byOrder[row['id']] ?? const []))
        .toList();
  }

  Future<OrderSummary?> getOrder(String id) async {
    final db = await database;
    final rows = await db.query('orders', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    final items = await db.query(
      'order_items',
      where: 'order_id = ?',
      whereArgs: [id],
      orderBy: 'id ASC',
    );
    return OrderSummary.fromMap(rows.first, items);
  }

  // --- Lapak ---

  Future<List<Stall>> getStalls() async {
    final db = await database;
    final rows = await db.query(
      'stalls',
      where: 'pending_delete = 0',
      orderBy: 'name ASC',
    );
    return rows.map(Stall.fromMap).toList();
  }

  Future<Stall?> getStall(String id) async {
    final db = await database;
    final rows = await db.query('stalls', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return Stall.fromMap(rows.first);
  }

  Future<void> upsertStalls(List<Stall> stalls) async {
    if (stalls.isEmpty) return;
    await _write(() async {
      for (final stall in stalls) {
        final row = stall.toMap()
          ..['is_synced'] = 1
          ..['pending_delete'] = 0;
        await _upsertRow('stalls', stall.id, row);
      }
    });
  }

  Future<void> insertStall(Stall stall) async {
    await _write(() async {
      final db = await database;
      final row = stall.toMap()
        ..['is_synced'] = 0
        ..['pending_delete'] = 0;
      await db.insert('stalls', row);
    });
  }

  Future<void> updateStall(Stall stall) async {
    await _write(() async {
      final db = await database;
      final row = stall.toMap()..['is_synced'] = 0;
      await db.update('stalls', row, where: 'id = ?', whereArgs: [stall.id]);
    });
  }

  Future<void> deleteStall(String id) async {
    await _write(() async {
      final db = await database;
      await db.delete('stalls', where: 'id = ?', whereArgs: [id]);
    });
  }

  Future<void> markStallSynced(String id) async {
    await _write(() async {
      final db = await database;
      await db.update(
        'stalls',
        {'is_synced': 1, 'pending_delete': 0},
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }

  Future<List<Stall>> getPendingStalls() async {
    final db = await database;
    final rows = await db.query(
      'stalls',
      where: 'pending_delete = 0 AND is_synced = 0',
      orderBy: 'updated_at ASC',
    );
    return rows.map(Stall.fromMap).toList();
  }

  Future<List<String>> getPendingStallDeleteIds() async {
    final db = await database;
    final rows = await db.query(
      'stalls',
      columns: ['id'],
      where: 'pending_delete = 1',
    );
    return rows.map((row) => row['id'] as String).toList();
  }

  Future<void> markStallPendingDelete(String id) async {
    await _write(() async {
      final db = await database;
      await db.update(
        'stalls',
        {'pending_delete': 1, 'is_synced': 0},
        where: 'id = ?',
        whereArgs: [id],
      );
    });
  }
}
