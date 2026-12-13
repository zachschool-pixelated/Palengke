import 'stall_model.dart';

enum VendorApplicationStatus { pending, approved, rejected }

class VendorApplicationModel {
  const VendorApplicationModel({
    required this.id,
    required this.applicantId,
    required this.applicantName,
    required this.email,
    required this.phoneNumber,
    required this.stallName,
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
    required this.businessDescription,
    required this.status,
    required this.submittedAt,
    this.reviewNote,
  });

  final String id;
  final String applicantId;
  final String applicantName;
  final String email;
  final String phoneNumber;
  final String stallName;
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
  final String businessDescription;
  final VendorApplicationStatus status;
  final DateTime submittedAt;
  final String? reviewNote;

  Map<String, dynamic> toJson() => {
    'applicantId': applicantId,
    'applicantName': applicantName,
    'email': email,
    'phoneNumber': phoneNumber,
    'stallName': stallName,
    'section': section.name,
    'marketName': marketName,
    'city': city,
    'barangay': barangay,
    'region': region,
    'province': province,
    'regionCode': regionCode,
    'provinceCode': provinceCode,
    'cityCode': cityCode,
    'barangayCode': barangayCode,
    'businessDescription': businessDescription,
    'status': status.name,
    'submittedAt': submittedAt.toIso8601String(),
    if (reviewNote != null) 'reviewNote': reviewNote,
  };

  factory VendorApplicationModel.fromJson(
    String id,
    Map<String, dynamic> json,
  ) {
    return VendorApplicationModel(
      id: id,
      applicantId: json['applicantId'] as String,
      applicantName: json['applicantName'] as String,
      email: json['email'] as String,
      phoneNumber: json['phoneNumber'] as String,
      stallName: json['stallName'] as String,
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
      businessDescription: json['businessDescription'] as String,
      status: VendorApplicationStatus.values.byName(json['status'] as String),
      submittedAt: DateTime.parse(json['submittedAt'] as String),
      reviewNote: json['reviewNote'] as String?,
    );
  }
}
