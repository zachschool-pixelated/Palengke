/// Market section categories in the daily stall board.
enum MarketSection {
  vegetables('Vegetables'),
  meat('Meat'),
  seafood('Seafood'),
  fruits('Fruits');

  const MarketSection(this.label);
  final String label;
}

/// Wet market vendor stall entity.
class StallModel {
  const StallModel({
    required this.id,
    required this.vendorId,
    required this.name,
    required this.section,
    required this.marketName,
    required this.city,
    required this.barangay,
    this.region = '',
    this.province = '',
    this.regionCode = '',
    this.provinceCode = '',
    this.cityCode = '',
    this.barangayCode = '',
    this.imageUrl,
    this.imageStoragePath,
    this.imageAssetPath,
    this.isPriorityFeatured = false,
    this.isOpen = true,
  });

  final String id;
  final String vendorId;
  final String name;
  final MarketSection section;
  final String marketName;
  final String city;
  final String barangay;
  final String region;
  final String province;
  final String regionCode;
  final String provinceCode;
  final String cityCode;
  final String barangayCode;
  final String? imageUrl;
  final String? imageStoragePath;
  final String? imageAssetPath;

  /// True when the vendor is subscribed to the ₱100/month priority placement plan.
  final bool isPriorityFeatured;
  final bool isOpen;

  Map<String, dynamic> toJson() => {
        'id': id,
        'vendorId': vendorId,
        'name': name,
        'section': section.name,
        'marketName': marketName,
        'city': city,
        'barangay': barangay,
        if (region.isNotEmpty) 'region': region,
        if (province.isNotEmpty) 'province': province,
        if (regionCode.isNotEmpty) 'regionCode': regionCode,
        if (provinceCode.isNotEmpty) 'provinceCode': provinceCode,
        if (cityCode.isNotEmpty) 'cityCode': cityCode,
        if (barangayCode.isNotEmpty) 'barangayCode': barangayCode,
        if (imageUrl != null) 'imageUrl': imageUrl,
        if (imageStoragePath != null) 'imageStoragePath': imageStoragePath,
        'isPriorityFeatured': isPriorityFeatured,
        'isOpen': isOpen,
      };

  factory StallModel.fromJson(Map<String, dynamic> json) => StallModel(
        id: json['id'] as String,
        vendorId: json['vendorId'] as String,
        name: json['name'] as String,
        section: MarketSection.values.byName(json['section'] as String),
        marketName: json['marketName'] as String,
        city: json['city'] as String,
        barangay: json['barangay'] as String,
        region: json['region'] as String? ?? '',
        province: json['province'] as String? ?? '',
        regionCode: json['regionCode'] as String? ?? '',
        provinceCode: json['provinceCode'] as String? ?? '',
        cityCode: json['cityCode'] as String? ?? '',
        barangayCode: json['barangayCode'] as String? ?? '',
        imageUrl: json['imageUrl'] as String?,
        imageStoragePath: json['imageStoragePath'] as String?,
        isPriorityFeatured: (json['isPriorityFeatured'] as bool?) ?? false,
        isOpen: (json['isOpen'] as bool?) ?? true,
      );
}
