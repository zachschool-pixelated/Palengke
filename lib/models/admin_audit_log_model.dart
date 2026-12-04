import 'package:cloud_firestore/cloud_firestore.dart';

class AdminAuditLogModel {
  const AdminAuditLogModel({
    required this.id,
    required this.action,
    required this.actorUid,
    required this.actorEmail,
    required this.targetType,
    required this.targetId,
    required this.targetName,
    required this.details,
    required this.createdAt,
  });

  final String id;
  final String action;
  final String actorUid;
  final String actorEmail;
  final String targetType;
  final String targetId;
  final String targetName;
  final String details;
  final DateTime createdAt;

  factory AdminAuditLogModel.fromJson(
    String id,
    Map<String, dynamic> json,
  ) {
    final createdAt = json['createdAt'];
    return AdminAuditLogModel(
      id: id,
      action: json['action'] as String,
      actorUid: json['actorUid'] as String,
      actorEmail: json['actorEmail'] as String? ?? '',
      targetType: json['targetType'] as String,
      targetId: json['targetId'] as String,
      targetName: json['targetName'] as String,
      details: json['details'] as String,
      createdAt: createdAt is Timestamp
          ? createdAt.toDate()
          : DateTime.parse(createdAt as String),
    );
  }
}
