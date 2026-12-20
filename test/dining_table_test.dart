import 'package:flutter_test/flutter_test.dart';
import 'package:kantinku/models/dining_table.dart';

void main() {
  test('fromJson ↔ toJson roundtrip', () {
    final json = {
      'id': 'T-03',
      'number': 'Meja 3',
      'capacity': 4,
      'isOccupied': 0,
    };
    final table = DiningTable.fromJson(json);

    expect(table.id, 'T-03');
    expect(table.isOccupied, isFalse);
    expect(table.toJson(), equals(json));
  });
}
