import 'model_codec.dart';

/// Entitas lapak di dalam kantin. Satu menu dimiliki oleh satu lapak.
class Stall {
  final String id;
  final String name;
  final String? ownerName;
  final String? location;
  final bool isAvailable;
  final bool isSynced;
  final DateTime updatedAt;

  const Stall({
    required this.id,
    required this.name,
    this.ownerName,
    this.location,
    this.isAvailable = true,
    this.isSynced = false,
    required this.updatedAt,
  });

  factory Stall.fromMap(Map<String, Object?> map) {
    return Stall(
      id: ModelCodec.string(map['id'], 'id'),
      name: ModelCodec.string(map['name'], 'name'),
      ownerName: ModelCodec.nullableString(map['owner_name']),
      location: ModelCodec.nullableString(map['location']),
      isAvailable: ModelCodec.boolean(map['is_available'] ?? 1, 'is_available'),
      isSynced: ModelCodec.boolean(map['is_synced'] ?? 0, 'is_synced'),
      updatedAt: ModelCodec.dateTime(map['updated_at'], 'updated_at'),
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'owner_name': ownerName,
        'location': location,
        'is_available': isAvailable ? 1 : 0,
        'is_synced': isSynced ? 1 : 0,
        'updated_at': updatedAt.toIso8601String(),
      };

  factory Stall.fromJson(Map<String, dynamic> json) {
    return Stall(
      id: ModelCodec.string(json['id'], 'id'),
      name: ModelCodec.string(json['name'], 'name'),
      ownerName:
          ModelCodec.nullableString(json['ownerName'] ?? json['owner_name']),
      location: ModelCodec.nullableString(json['location']),
      isAvailable: ModelCodec.boolean(
        json['isAvailable'] ?? json['is_available'] ?? 1,
        'isAvailable',
      ),
      isSynced: ModelCodec.boolean(
        json['isSynced'] ?? json['is_synced'] ?? 0,
        'isSynced',
      ),
      updatedAt: ModelCodec.dateTime(
        json['updatedAt'] ?? json['updated_at'],
        'updatedAt',
      ),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'ownerName': ownerName,
        'location': location,
        'isAvailable': isAvailable ? 1 : 0,
        'isSynced': isSynced ? 1 : 0,
        'updatedAt': updatedAt.toIso8601String(),
      };

  Stall copyWith({
    String? id,
    String? name,
    String? ownerName,
    String? location,
    bool? isAvailable,
    bool? isSynced,
    DateTime? updatedAt,
  }) {
    return Stall(
      id: id ?? this.id,
      name: name ?? this.name,
      ownerName: ownerName ?? this.ownerName,
      location: location ?? this.location,
      isAvailable: isAvailable ?? this.isAvailable,
      isSynced: isSynced ?? this.isSynced,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() => 'Stall($id: $name)';
}
