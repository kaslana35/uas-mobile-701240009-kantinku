import 'model_codec.dart';

/// Entitas menu: cache SQLite (snake_case) dan payload REST API (camelCase).
class MenuItem {
  final String id;
  final String name;
  final String category; // 'Makanan' | 'Minuman' | 'Snack'
  final String stallId; // id lapak pemilik menu
  final int price;
  final String? description;
  final String? imageUrl;
  final double rating;
  final int reviewCount;
  final String? reviewPreview1;
  final String? reviewPreview2;
  final bool isAvailable;
  final bool isSynced;
  final DateTime updatedAt;

  const MenuItem({
    required this.id,
    required this.name,
    required this.category,
    this.stallId = '',
    required this.price,
    this.description,
    this.imageUrl,
    this.rating = 4.8,
    this.reviewCount = 0,
    this.reviewPreview1,
    this.reviewPreview2,
    this.isAvailable = true,
    this.isSynced = false,
    required this.updatedAt,
  });

  factory MenuItem.fromMap(Map<String, Object?> map) {
    return MenuItem(
      id: ModelCodec.string(map['id'], 'id'),
      name: ModelCodec.string(map['name'], 'name'),
      category: ModelCodec.string(map['category'], 'category'),
      stallId: ModelCodec.nullableString(map['stall_id']) ?? '',
      price: ModelCodec.integer(map['price'], 'price'),
      description: ModelCodec.nullableString(map['description']),
      imageUrl: ModelCodec.nullableString(map['image_url']),
      rating: ModelCodec.real(map['rating'] ?? 4.8, 'rating'),
      reviewCount: ModelCodec.integer(map['review_count'] ?? 0, 'review_count'),
      reviewPreview1: ModelCodec.nullableString(map['review_preview_1']),
      reviewPreview2: ModelCodec.nullableString(map['review_preview_2']),
      isAvailable: ModelCodec.boolean(map['is_available'] ?? 1, 'is_available'),
      isSynced: ModelCodec.boolean(map['is_synced'] ?? 0, 'is_synced'),
      updatedAt: ModelCodec.dateTime(map['updated_at'], 'updated_at'),
    );
  }

  Map<String, Object?> toMap() => {
        'id': id,
        'name': name,
        'category': category,
        'stall_id': stallId,
        'price': price,
        'description': description,
        'image_url': imageUrl,
        'rating': rating,
        'review_count': reviewCount,
        'review_preview_1': reviewPreview1,
        'review_preview_2': reviewPreview2,
        'is_available': isAvailable ? 1 : 0,
        'is_synced': isSynced ? 1 : 0,
        'updated_at': updatedAt.toIso8601String(),
      };

  factory MenuItem.fromJson(Map<String, dynamic> json) {
    return MenuItem(
      id: ModelCodec.string(json['id'], 'id'),
      name: ModelCodec.string(json['name'], 'name'),
      category: ModelCodec.string(json['category'], 'category'),
      stallId: ModelCodec.nullableString(json['stallId'] ?? json['stall_id']) ?? '',
      price: ModelCodec.integer(json['price'], 'price'),
      description: ModelCodec.nullableString(json['description']),
      imageUrl: ModelCodec.nullableString(json['imageUrl'] ?? json['image_url']),
      rating: ModelCodec.real(json['rating'] ?? 4.8, 'rating'),
      reviewCount: ModelCodec.integer(json['reviewCount'] ?? 0, 'reviewCount'),
      reviewPreview1: ModelCodec.nullableString(
        json['reviewPreview1'] ?? json['review_preview_1'],
      ),
      reviewPreview2: ModelCodec.nullableString(
        json['reviewPreview2'] ?? json['review_preview_2'],
      ),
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
        'category': category,
        'stallId': stallId,
        'price': price,
        'description': description,
        'imageUrl': imageUrl,
        'rating': rating,
        'reviewCount': reviewCount,
        'reviewPreview1': reviewPreview1,
        'reviewPreview2': reviewPreview2,
        'isAvailable': isAvailable ? 1 : 0,
        'isSynced': isSynced ? 1 : 0,
        'updatedAt': updatedAt.toIso8601String(),
      };

  /// Parameter null berarti "pertahankan nilai saat ini".
  MenuItem copyWith({
    String? id,
    String? name,
    String? category,
    String? stallId,
    int? price,
    String? description,
    String? imageUrl,
    double? rating,
    int? reviewCount,
    String? reviewPreview1,
    String? reviewPreview2,
    bool? isAvailable,
    bool? isSynced,
    DateTime? updatedAt,
  }) {
    return MenuItem(
      id: id ?? this.id,
      name: name ?? this.name,
      category: category ?? this.category,
      stallId: stallId ?? this.stallId,
      price: price ?? this.price,
      description: description ?? this.description,
      imageUrl: imageUrl ?? this.imageUrl,
      rating: rating ?? this.rating,
      reviewCount: reviewCount ?? this.reviewCount,
      reviewPreview1: reviewPreview1 ?? this.reviewPreview1,
      reviewPreview2: reviewPreview2 ?? this.reviewPreview2,
      isAvailable: isAvailable ?? this.isAvailable,
      isSynced: isSynced ?? this.isSynced,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  String toString() => 'MenuItem($id: $name, $price)';
}
