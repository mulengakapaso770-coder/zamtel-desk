import 'package:cloud_firestore/cloud_firestore.dart';

enum UserRole { subscriber, agent, admin }

extension UserRoleX on UserRole {
  String get value => name;
  String get label => switch (this) {
        UserRole.subscriber => 'Subscriber',
        UserRole.agent => 'Support Agent',
        UserRole.admin => 'Administrator',
      };
  String get description => switch (this) {
        UserRole.subscriber => 'Can log and track their own complaints only.',
        UserRole.agent => 'Can manage, assign and resolve all tickets.',
        UserRole.admin => 'Full access including analytics and user management.',
      };
  static UserRole parse(String? v) => UserRole.values
      .firstWhere((r) => r.name == v, orElse: () => UserRole.subscriber);
}

class UserModel {
  final String uid;
  final String email;
  final String fullName;
  final String phoneNumber;
  final UserRole role;
  final String? fcmToken;
  final DateTime? createdAt;
  final bool onDuty;
  final bool agentRequested;
  final double? lat;
  final double? lng;
  final DateTime? locationUpdatedAt;

  const UserModel({
    required this.uid,
    required this.email,
    this.fullName = '',
    this.phoneNumber = '',
    this.role = UserRole.subscriber,
    this.fcmToken,
    this.createdAt,
    this.onDuty = false,
    this.agentRequested = false,
    this.lat,
    this.lng,
    this.locationUpdatedAt,
  });

  bool get isStaff => role == UserRole.agent || role == UserRole.admin;
  bool get isAdmin => role == UserRole.admin;
  bool get isAgent => role == UserRole.agent;

  /// Also reads the original app's fields (phone, isOnDuty, lat/lng,
  /// lastLocationAt). This app's own fields win when both exist.
  factory UserModel.fromFirestore(DocumentSnapshot<Map<String, dynamic>> doc) {
    final d = doc.data() ?? {};
    final gp = d['location'];
    DateTime? ts(dynamic v) => v is Timestamp ? v.toDate() : null;
    final phone = d['phoneNumber'];
    return UserModel(
      uid: doc.id,
      email: d['email'] ?? '',
      fullName: d['fullName'] ?? '',
      phoneNumber: (phone is String && phone.isNotEmpty) ? phone : (d['phone'] ?? ''),
      role: UserRoleX.parse(d['role']),
      fcmToken: d['fcmToken'],
      createdAt: ts(d['createdAt']),
      onDuty: d.containsKey('onDuty') ? d['onDuty'] == true : d['isOnDuty'] == true,
      agentRequested: d['agentRequested'] == true,
      lat: gp is GeoPoint ? gp.latitude : (d['lat'] as num?)?.toDouble(),
      lng: gp is GeoPoint ? gp.longitude : (d['lng'] as num?)?.toDouble(),
      locationUpdatedAt: ts(d['locationUpdatedAt']) ?? ts(d['lastLocationAt']),
    );
  }

  Map<String, dynamic> toMap() => {
        'email': email,
        'fullName': fullName,
        'phoneNumber': phoneNumber,
        'role': role.value,
        'fcmToken': fcmToken,
        'onDuty': onDuty,
        'agentRequested': agentRequested,
        'createdAt': FieldValue.serverTimestamp(),
      };

  UserModel copyWith({String? fullName, String? phoneNumber, UserRole? role, bool? onDuty}) =>
      UserModel(
        uid: uid,
        email: email,
        fullName: fullName ?? this.fullName,
        phoneNumber: phoneNumber ?? this.phoneNumber,
        role: role ?? this.role,
        fcmToken: fcmToken,
        createdAt: createdAt,
        onDuty: onDuty ?? this.onDuty,
        agentRequested: agentRequested,
        lat: lat,
        lng: lng,
        locationUpdatedAt: locationUpdatedAt,
      );
}
