import 'package:flutter_test/flutter_test.dart';
import 'package:kantinku/models/menu_item.dart';
import 'package:kantinku/providers/menu_provider.dart';
import 'package:kantinku/services/remote_api_service.dart';
import 'package:kantinku/models/stall.dart';

import 'helpers/fake_repository.dart';

MenuItem sample(
  String id, {
  String name = 'Menu',
  String category = 'Makanan',
  String stallId = '',
}) =>
    MenuItem(
      id: id,
      name: name,
      category: category,
      stallId: stallId,
      price: 15000,
      updatedAt: DateTime.utc(2026, 12, 14),
    );

void main() {
  late FakeMenuRepository repository;
  late MenuProvider provider;

  setUp(() {
    repository = FakeMenuRepository();
    repository.menus.addAll({
      'M-001': sample('M-001', name: 'Nasi Goreng Spesial'),
      'M-002': sample('M-002', name: 'Es Teh Manis', category: 'Minuman'),
      'M-003': sample('M-003', name: 'Pisang Goreng', category: 'Snack'),
    });
    provider = MenuProvider(repository);
  });

  group('MenuProvider', () {
    test('load menampilkan cache dan status ready', () async {
      await provider.load();

      expect(provider.status, MenuStatus.ready);
      expect(provider.allMenus, hasLength(3));
      expect(provider.menus, hasLength(3));
      expect(provider.isOffline, isFalse);
    });

    test('filter kategori berubah akurat', () async {
      await provider.load();

      provider.setCategory('Minuman');
      expect(provider.menus.map((e) => e.id), ['M-002']);

      provider.setCategory('Semua');
      expect(provider.menus, hasLength(3));
    });

    test('pencarian nama case-insensitive', () async {
      await provider.load();

      provider.setSearch('ES TEH');
      expect(provider.menus.map((e) => e.id), ['M-002']);
    });

    test('gagal jaringan menandai isOffline dan status error', () async {
      repository.fetchError = const ApiException('offline');

      await provider.load();

      expect(provider.isOffline, isTrue);
      expect(provider.menus, isEmpty);
      expect(provider.status, MenuStatus.error);
    });

    test('filter berdasarkan lapak berubah akurat', () async {
      repository.stalls.addAll([
        Stall(
          id: 'S-001',
          name: 'Lapak Bu Sari',
          updatedAt: DateTime.utc(2026, 12, 17),
        ),
        Stall(
          id: 'S-002',
          name: 'Lapak Pak Budi',
          updatedAt: DateTime.utc(2026, 12, 17),
        ),
      ]);
      repository.menus['M-001'] =
          sample('M-001', name: 'Nasi Goreng', stallId: 'S-001');
      repository.menus['M-002'] =
          sample('M-002', name: 'Es Teh', stallId: 'S-002');

      await provider.load();
      provider.setStall('S-002');

      expect(provider.menus.map((e) => e.id), ['M-002']);
    });

    test('error non-jaringan ditampilkan sebagai error, bukan offline',
        () async {
      repository.fetchError = Exception('server error');

      await provider.load();

      expect(provider.status, MenuStatus.error);
      expect(provider.errorMessage, contains('server error'));
      expect(provider.isOffline, isFalse);
    });

    test('data kosong dari REST menghasilkan status empty', () async {
      repository.menus.clear();

      await provider.load();

      expect(provider.status, MenuStatus.empty);
      expect(provider.menus, isEmpty);
    });

    test('add, edit, dan remove menu memperbarui daftar', () async {
      expect(await provider.addMenu(sample('M-004', name: 'Ayam Geprek')), isTrue);
      expect(provider.menus, hasLength(4));

      expect(
        await provider.editMenu(sample('M-004', name: 'Ayam Geprek Spesial')),
        isTrue,
      );
      expect(provider.menus.last.name, 'Ayam Geprek Spesial');

      expect(await provider.removeMenu('M-004'), isTrue);
      expect(provider.menus, hasLength(3));
    });
  });
}
