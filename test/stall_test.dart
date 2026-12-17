import 'package:flutter_test/flutter_test.dart';
import 'package:kantinku/models/stall.dart';

void main() {
  Map<String, Object?> sampleMap() => {
        'id': 'S-001',
        'name': 'Lapak Bu Sari',
        'owner_name': 'Bu Sari',
        'location': 'Lapak 1',
        'is_available': 1,
        'is_synced': 0,
        'updated_at': '2026-12-17T08:00:00.000Z',
      };

  Map<String, dynamic> sampleJson() => {
        'id': 'S-001',
        'name': 'Lapak Bu Sari',
        'ownerName': 'Bu Sari',
        'location': 'Lapak 1',
        'isAvailable': 1,
        'isSynced': 0,
        'updatedAt': '2026-12-17T08:00:00.000Z',
      };

  group('Stall', () {
    test('fromMap ↔ toMap roundtrip', () {
      expect(Stall.fromMap(sampleMap()).toMap(), equals(sampleMap()));
    });

    test('fromJson ↔ toJson roundtrip', () {
      expect(Stall.fromJson(sampleJson()).toJson(), equals(sampleJson()));
    });

    test('field opsional boleh null', () {
      final map = sampleMap()
        ..remove('owner_name')
        ..remove('location');
      final stall = Stall.fromMap(map);
      expect(stall.ownerName, isNull);
      expect(stall.location, isNull);
      expect(stall.isAvailable, isTrue);
    });
  });
}
