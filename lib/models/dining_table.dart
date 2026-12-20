import 'model_codec.dart';

/// Meja kantin yang bisa dipilih saat checkout.
class DiningTable {
  final String id;
  final String number;
  final int capacity;
  final bool isOccupied;

  const DiningTable({
    required this.id,
    required this.number,
    required this.capacity,
    this.isOccupied = false,
  });

  factory DiningTable.fromJson(Map<String, dynamic> json) {
    return DiningTable(
      id: ModelCodec.string(json['id'], 'id'),
      number: ModelCodec.string(json['number'], 'number'),
      capacity: ModelCodec.integer(json['capacity'] ?? 2, 'capacity'),
      isOccupied: ModelCodec.boolean(
        json['isOccupied'] ?? json['is_occupied'] ?? 0,
        'isOccupied',
      ),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'number': number,
        'capacity': capacity,
        'isOccupied': isOccupied ? 1 : 0,
      };

  @override
  String toString() => 'DiningTable($id: $number, occupied: $isOccupied)';
}
