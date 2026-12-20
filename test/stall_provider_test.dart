import 'package:flutter_test/flutter_test.dart';
import 'package:kantinku/models/stall.dart';
import 'package:kantinku/providers/stall_provider.dart';
import 'package:kantinku/services/remote_api_service.dart';

import 'helpers/fake_repository.dart';

Stall sample(String id, String name) => Stall(
      id: id,
      name: name,
      ownerName: 'Owner $id',
      location: 'Lapak $id',
      updatedAt: DateTime.utc(2026, 12, 20),
    );

void main() {
  late FakeMenuRepository repository;
  late StallProvider provider;

  setUp(() {
    repository = FakeMenuRepository();
    provider = StallProvider(repository);
  });

  group('StallProvider', () {
    test('load menampilkan daftar lapak dari cache', () async {
      repository.stalls.addAll([sample('S-001', 'Lapak Bu Sari')]);

      await provider.load();

      expect(provider.stalls, hasLength(1));
      expect(provider.stalls.first.name, 'Lapak Bu Sari');
      expect(provider.isOffline, isFalse);
    });

    test('gagal jaringan menandai isOffline', () async {
      repository.fetchError = const ApiException('offline');

      await provider.load();

      expect(provider.isOffline, isTrue);
      expect(provider.stalls, isEmpty);
      expect(provider.errorMessage, contains('offline'));
    });

    test('CRUD lapak memperbarui daftar', () async {
      expect(await provider.addStall(sample('S-002', 'Lapak Baru')), isTrue);
      expect(provider.stalls.map((e) => e.id), ['S-002']);

      expect(
        await provider.editStall(sample('S-002', 'Lapak Diubah')),
        isTrue,
      );
      expect(provider.stalls.first.name, 'Lapak Diubah');

      expect(await provider.removeStall('S-002'), isTrue);
      expect(provider.stalls, isEmpty);
    });
  });
}
