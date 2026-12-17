import 'package:flutter_test/flutter_test.dart';
import 'package:kantinku/models/menu_item.dart';

void main() {
  Map<String, Object?> sampleMap() => {
        'id': 'M-001',
        'name': 'Nasi Goreng Spesial',
        'category': 'Makanan',
        'stall_id': 'S-001',
        'price': 15000,
        'description': 'Nasi goreng favorit kampus.',
        'image_url': 'assets/images/nasi_goreng.png',
        'rating': 4.8,
        'review_count': 24,
        'review_preview_1': 'Porsinya besar.',
        'review_preview_2': 'Pedasnya pas.',
        'is_available': 1,
        'is_synced': 0,
        'updated_at': '2026-12-12T08:00:00.000Z',
      };

  Map<String, dynamic> sampleJson() => {
        'id': 'M-001',
        'name': 'Nasi Goreng Spesial',
        'category': 'Makanan',
        'stallId': 'S-001',
        'price': 15000,
        'description': 'Nasi goreng favorit kampus.',
        'imageUrl': 'assets/images/nasi_goreng.png',
        'rating': 4.8,
        'reviewCount': 24,
        'reviewPreview1': 'Porsinya besar.',
        'reviewPreview2': 'Pedasnya pas.',
        'isAvailable': 1,
        'isSynced': 0,
        'updatedAt': '2026-12-12T08:00:00.000Z',
      };

  group('MenuItem', () {
    test('fromMap membaca snake_case dan mengonversi 0/1 menjadi bool', () {
      final item = MenuItem.fromMap(sampleMap());

      expect(item.id, 'M-001');
      expect(item.price, 15000);
      expect(item.rating, 4.8);
      expect(item.reviewCount, 24);
      expect(item.reviewPreview1, 'Porsinya besar.');
      expect(item.isAvailable, isTrue);
      expect(item.isSynced, isFalse);
      expect(item.updatedAt, DateTime.utc(2026, 12, 12, 8));
    });

    test('toMap ↔ fromMap roundtrip tanpa kehilangan data', () {
      expect(MenuItem.fromMap(sampleMap()).toMap(), equals(sampleMap()));
    });

    test('fromJson ↔ toJson roundtrip memakai camelCase', () {
      final item = MenuItem.fromJson(sampleJson());

      expect(item.imageUrl, 'assets/images/nasi_goreng.png');
      expect(item.reviewCount, 24);
      expect(item.toJson(), equals(sampleJson()));
    });

    test('field opsional boleh null', () {
      final map = sampleMap()
        ..remove('description')
        ..remove('review_preview_1')
        ..remove('review_preview_2')
        ..remove('review_count')
        ..remove('rating');
      final item = MenuItem.fromMap(map);

      expect(item.description, isNull);
      expect(item.reviewPreview1, isNull);
      expect(item.reviewPreview2, isNull);
      expect(item.rating, 4.8);
      expect(item.reviewCount, 0);
    });

    test('field wajib yang hilang melempar FormatException', () {
      final map = sampleMap()..remove('name');
      expect(() => MenuItem.fromMap(map), throwsFormatException);
    });

    test('copyWith mengubah field tertentu saja', () {
      final item = MenuItem.fromMap(sampleMap()).copyWith(price: 17000);
      expect(item.price, 17000);
      expect(item.name, 'Nasi Goreng Spesial');
      expect(item.id, 'M-001');
    });
  });
}
