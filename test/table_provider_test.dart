import 'package:flutter_test/flutter_test.dart';
import 'package:kantinku/models/dining_table.dart';
import 'package:kantinku/providers/table_provider.dart';

import 'helpers/fake_remote_api.dart';

DiningTable table(String id, bool occupied) => DiningTable(
      id: id,
      number: 'Meja $id',
      capacity: 4,
      isOccupied: occupied,
    );

void main() {
  late FakeRemoteApiService remote;
  late TableProvider provider;

  setUp(() {
    remote = FakeRemoteApiService();
    provider = TableProvider(remote);
  });

  group('TableProvider', () {
    test('load memisah meja kosong & terisi', () async {
      remote.tables.addAll({
        'T-01': table('T-01', false),
        'T-02': table('T-02', true),
      });

      await provider.load();

      expect(provider.tables, hasLength(2));
      expect(provider.availableTables.map((e) => e.id), ['T-01']);
    });

    test('occupy menandai meja terisi', () async {
      remote.tables['T-01'] = table('T-01', false);
      await provider.load();

      await provider.occupy('T-01');

      expect(provider.availableTables, isEmpty);
      expect(provider.tables.first.isOccupied, isTrue);
    });

    test('gagal jaringan menandai isOffline', () async {
      remote.offline = true;

      await provider.load();

      expect(provider.isOffline, isTrue);
      expect(provider.tables, isEmpty);
    });
  });
}
