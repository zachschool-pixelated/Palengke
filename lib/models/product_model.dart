/// Fresh produce, meat, seafood, or fruit item listed by a stallholder.
class ProductModel {
  const ProductModel({
    required this.id,
    required this.stallId,
    required this.name,
    required this.unitLabel,
    required this.pricePerUnit,
    required this.stockCount,
    required this.updatedAt,
    this.imageUrl,
  });

  final String id;
  final String stallId;
  final String name;

  /// e.g., "kg", "bundle", "500g pack"
  final String unitLabel;
  final double pricePerUnit;
  final int stockCount;
  final DateTime updatedAt;
  final String? imageUrl;

  bool get isAvailable => stockCount > 0;

  ProductModel copyWith({
    String? name,
    String? unitLabel,
    double? pricePerUnit,
    int? stockCount,
    DateTime? updatedAt,
    String? imageUrl,
  }) {
    return ProductModel(
      id: id,
      stallId: stallId,
      name: name ?? this.name,
      unitLabel: unitLabel ?? this.unitLabel,
      pricePerUnit: pricePerUnit ?? this.pricePerUnit,
      stockCount: stockCount ?? this.stockCount,
      updatedAt: updatedAt ?? this.updatedAt,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'stallId': stallId,
        'name': name,
        'unitLabel': unitLabel,
        'pricePerUnit': pricePerUnit,
        'stockCount': stockCount,
        'updatedAt': updatedAt.toIso8601String(),
        if (imageUrl != null) 'imageUrl': imageUrl,
      };

  factory ProductModel.fromJson(Map<String, dynamic> json) => ProductModel(
        id: json['id'] as String,
        stallId: json['stallId'] as String,
        name: json['name'] as String,
        unitLabel: json['unitLabel'] as String,
        pricePerUnit: (json['pricePerUnit'] as num).toDouble(),
        stockCount: (json['stockCount'] as num).toInt(),
        updatedAt: DateTime.parse(json['updatedAt'] as String),
        imageUrl: json['imageUrl'] as String?,
      );
}
