enum UserRole { buyer, vendor }

/// Authenticated user account supporting mobile phone OTP sign-in.
class UserModel {
  const UserModel({
    required this.id,
    required this.name,
    required this.phoneNumber,
    required this.role,
    this.stallId,
  });

  final String id;
  final String name;
  final String phoneNumber;
  final UserRole role;
  final String? stallId;

  bool get isVendor => role == UserRole.vendor;

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'phoneNumber': phoneNumber,
        'role': role.name,
        'stallId': stallId,
      };

  factory UserModel.fromJson(Map<String, dynamic> json) => UserModel(
        id: json['id'] as String,
        name: json['name'] as String,
        phoneNumber: json['phoneNumber'] as String,
        role: UserRole.values.byName(json['role'] as String),
        stallId: json['stallId'] as String?,
      );
}
