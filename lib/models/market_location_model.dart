/// Geographic unit returned by the Philippine Standard Geographic Code (PSGC) API.
class MarketLocationModel {
  const MarketLocationModel({
    required this.code,
    required this.name,
  });

  final String code;
  final String name;

  factory MarketLocationModel.fromJson(Map<String, dynamic> json) {
    return MarketLocationModel(
      code: (json['code'] ?? '').toString(),
      name: (json['name'] ?? '').toString(),
    );
  }
}
