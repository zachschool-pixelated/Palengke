/// Geographic unit returned by the Philippine Standard Geographic Code (PSGC) API.
class MarketLocationModel {
  const MarketLocationModel({
    required this.code,
    required this.name,
  });

  final String code;
  final String name;

  Map<String, dynamic> toJson() => {'code': code, 'name': name};

  factory MarketLocationModel.fromJson(Map<String, dynamic> json) {
    final code = (json['code'] ?? '').toString().trim();
    final name = (json['name'] ?? '').toString().trim();
    if (code.isEmpty || name.isEmpty) {
      throw const FormatException('PSGC location is missing its code or name.');
    }
    return MarketLocationModel(
      code: code,
      name: name,
    );
  }
}
