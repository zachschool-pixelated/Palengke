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
    required this.businessDescription,
    required this.idProofPath,
    required this.stallProofPath,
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
  final String businessDescription;
  final String idProofPath;
  final String stallProofPath;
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
    'businessDescription': businessDescription,
    'idProofPath': idProofPath,
    'stallProofPath': stallProofPath,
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
      businessDescription: json['businessDescription'] as String,
      idProofPath: json['idProofPath'] as String,
      stallProofPath: json['stallProofPath'] as String,
      status: VendorApplicationStatus.values.byName(json['status'] as String),
      submittedAt: DateTime.parse(json['submittedAt'] as String),
      reviewNote: json['reviewNote'] as String?,
    );
  }
}
