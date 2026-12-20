import 'package:flutter_test/flutter_test.dart';
import 'package:kantinku/models/cart_item.dart';
import 'package:kantinku/models/menu_item.dart';
import 'package:kantinku/models/order_summary.dart';
import 'package:kantinku/models/stall.dart';
import 'package:kantinku/repositories/menu_repository.dart';

import 'helpers/fake_remote_api.dart';

MenuItem sampleMenu({String id = 'M-001', bool synced = true}) => MenuItem(
      id: id,
      name: 'Menu $id',
      category: 'Makanan',
      stallId: 'S-001',
      price: 15000,
      isSynced: synced,
      updatedAt: DateTime.utc(2026, 12, 20),
    );

OrderSummary sampleOrder() => OrderSummary(
      id: 'ORD-20261220-001',
      clientOrderId: 'client-001',
      totalItems: 1,
      totalPrice: 15000,
      paymentMethod: OrderSummary.paymentQris,
      paymentStatus: OrderSummary.statusQris,
      createdAt: DateTime.utc(2026, 12, 20, 4),
      items: [CartItem(menu: sampleMenu(), quantity: 1)],
    );

void main() {
  late FakeRemoteApiService remote;
  late MenuRepository repository;

  setUp(() {
    remote = FakeRemoteApiService();
    repository = MenuRepository(remote: remote);
  });

  group('MenuRepository (REST-only)', () {
    test('loadMenus mengambil data dari REST API', () async {
      remote.menus['M-001'] = sampleMenu();

      final menus = await repository.loadMenus();

      expect(menus, hasLength(1));
      expect(menus.first.name, 'Menu M-001');
    });

    test('syncMenus mengembalikan true saat online', () async {
      expect(await repository.syncMenus(), isTrue);
    });

    test('syncMenus mengembalikan false saat jaringan gagal', () async {
      remote.offline = true;

      expect(await repository.syncMenus(), isFalse);
    });

    test('CRUD menu diteruskan ke API', () async {
      await repository.createMenu(sampleMenu());
      expect(remote.menus, contains('M-001'));

      await repository.updateMenu(sampleMenu().copyWith(name: 'Diubah'));
      expect(remote.menus['M-001']?.name, 'Diubah');

      await repository.deleteMenu('M-001');
      expect(remote.menus, isEmpty);
    });

    test('CRUD lapak diteruskan ke API', () async {
      final stall = Stall(
        id: 'S-001',
        name: 'Lapak Bu Sari',
        updatedAt: DateTime.utc(2026, 12, 20),
      );
      await repository.createStall(stall);
      expect(remote.stalls, contains('S-001'));

      await repository.updateStall(stall.copyWith(name: 'Lapak Diubah'));
      expect(remote.stalls['S-001']?.name, 'Lapak Diubah');

      await repository.deleteStall('S-001');
      expect(remote.stalls, isEmpty);
    });

    test('submitOrder dan getOrders memakai REST API', () async {
      final order = sampleOrder();

      await repository.submitOrder(order);

      expect(remote.orders, hasLength(1));
      expect((await repository.getOrders()).first.id, order.id);
    });
  });
}
