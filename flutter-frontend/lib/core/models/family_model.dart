import 'user_model.dart';

enum FamilyInviteType { inviteToMyProfile, requestTheirProfile }

class FamilyProfileModel {
  final String id;
  final String name;
  final String relationship;
  final String? myRelationshipToThem;
  final AccessRole role;
  final String? dob;
  final String? gender;
  final String? username;
  final String? bloodType;
  final String? notes;
  final bool iHaveAccess;
  final bool hasAccessToMe;

  const FamilyProfileModel({
    required this.id,
    required this.name,
    required this.relationship,
    this.myRelationshipToThem,
    required this.role,
    this.dob,
    this.gender,
    this.username,
    this.bloodType,
    this.notes,
    this.iHaveAccess = false,
    this.hasAccessToMe = true,
  });

  FamilyProfileModel copyWith({
    String? id,
    String? name,
    String? relationship,
    String? myRelationshipToThem,
    AccessRole? role,
    String? dob,
    String? gender,
    String? username,
    String? bloodType,
    String? notes,
    bool? iHaveAccess,
    bool? hasAccessToMe,
  }) {
    return FamilyProfileModel(
      id: id ?? this.id,
      name: name ?? this.name,
      relationship: relationship ?? this.relationship,
      myRelationshipToThem: myRelationshipToThem ?? this.myRelationshipToThem,
      role: role ?? this.role,
      dob: dob ?? this.dob,
      gender: gender ?? this.gender,
      username: username ?? this.username,
      bloodType: bloodType ?? this.bloodType,
      notes: notes ?? this.notes,
      iHaveAccess: iHaveAccess ?? this.iHaveAccess,
      hasAccessToMe: hasAccessToMe ?? this.hasAccessToMe,
    );
  }

  factory FamilyProfileModel.fromJson(Map<String, dynamic> json) {
    return FamilyProfileModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      relationship: json['relationship'] as String? ?? '',
      myRelationshipToThem: json['myRelationshipToThem'] as String?,
      role: AccessRole.values.firstWhere(
        (r) => r.name == json['role'],
        orElse: () => AccessRole.viewOnly,
      ),
      dob: json['dob'] as String?,
      gender: json['gender'] as String?,
      username: json['username'] as String?,
      bloodType: json['bloodType'] as String?,
      notes: json['notes'] as String?,
      iHaveAccess: json['iHaveAccess'] as bool? ?? false,
      hasAccessToMe: json['hasAccessToMe'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'relationship': relationship,
    'myRelationshipToThem': myRelationshipToThem,
    'role': role.name,
    'dob': dob,
    'gender': gender,
    'username': username,
    'bloodType': bloodType,
    'notes': notes,
    'iHaveAccess': iHaveAccess,
    'hasAccessToMe': hasAccessToMe,
  };
}

class FamilyInviteModel {
  final String id;
  final String username;
  final String fullName;
  final FamilyInviteType inviteType;
  final String theirRelationshipToMe;
  final String myRelationshipToThem;
  final AccessRole role;
  final String sentTime;
  final bool isPending;

  const FamilyInviteModel({
    required this.id,
    required this.username,
    required this.fullName,
    this.inviteType = FamilyInviteType.inviteToMyProfile,
    required this.theirRelationshipToMe,
    required this.myRelationshipToThem,
    required this.role,
    this.sentTime = 'Just now',
    this.isPending = true,
  });

  String get relationship => theirRelationshipToMe;
  bool get isInviteToMyProfile =>
      inviteType == FamilyInviteType.inviteToMyProfile;
  bool get isRequestTheirProfile =>
      inviteType == FamilyInviteType.requestTheirProfile;

  FamilyInviteModel copyWith({
    String? id,
    String? username,
    String? fullName,
    FamilyInviteType? inviteType,
    String? theirRelationshipToMe,
    String? myRelationshipToThem,
    AccessRole? role,
    String? sentTime,
    bool? isPending,
  }) {
    return FamilyInviteModel(
      id: id ?? this.id,
      username: username ?? this.username,
      fullName: fullName ?? this.fullName,
      inviteType: inviteType ?? this.inviteType,
      theirRelationshipToMe:
          theirRelationshipToMe ?? this.theirRelationshipToMe,
      myRelationshipToThem: myRelationshipToThem ?? this.myRelationshipToThem,
      role: role ?? this.role,
      sentTime: sentTime ?? this.sentTime,
      isPending: isPending ?? this.isPending,
    );
  }

  factory FamilyInviteModel.fromJson(Map<String, dynamic> json) {
    return FamilyInviteModel(
      id: json['id'] as String? ?? '',
      username: json['username'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      inviteType: FamilyInviteType.values.firstWhere(
        (t) => t.name == json['inviteType'],
        orElse: () => FamilyInviteType.inviteToMyProfile,
      ),
      theirRelationshipToMe: json['theirRelationshipToMe'] as String? ?? '',
      myRelationshipToThem: json['myRelationshipToThem'] as String? ?? '',
      role: AccessRole.values.firstWhere(
        (r) => r.name == json['role'],
        orElse: () => AccessRole.viewOnly,
      ),
      sentTime: json['sentTime'] as String? ?? 'Just now',
      isPending: json['isPending'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'username': username,
    'fullName': fullName,
    'inviteType': inviteType.name,
    'theirRelationshipToMe': theirRelationshipToMe,
    'myRelationshipToThem': myRelationshipToThem,
    'role': role.name,
    'sentTime': sentTime,
    'isPending': isPending,
  };
}
