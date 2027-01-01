enum AccessRole { self, viewOnly, privileged, dependent }

class UserProfileModel {
  final String fullName;
  final String username;
  final String password;
  final String email;
  final String age;
  final String gender;
  final String weight;
  final String? profileImage;

  const UserProfileModel({
    required this.fullName,
    required this.username,
    required this.password,
    this.email = 'randinu@example.com',
    this.age = '28',
    this.gender = 'Male',
    this.weight = '68',
    this.profileImage,
  });

  /// Returns up to two uppercase initials safely, handling consecutive spaces.
  String get initials {
    final parts = fullName
        .trim()
        .split(RegExp(r'\s+'))
        .where((part) => part.isNotEmpty)
        .toList();
    if (parts.isEmpty) return 'BL';
    if (parts.length == 1) {
      return parts[0][0].toUpperCase();
    }
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }

  UserProfileModel copyWith({
    String? fullName,
    String? username,
    String? password,
    String? email,
    String? age,
    String? gender,
    String? weight,
    String? profileImage,
    bool clearProfileImage = false,
  }) {
    return UserProfileModel(
      fullName: fullName ?? this.fullName,
      username: username ?? this.username,
      password: password ?? this.password,
      email: email ?? this.email,
      age: age ?? this.age,
      gender: gender ?? this.gender,
      weight: weight ?? this.weight,
      profileImage: clearProfileImage
          ? null
          : (profileImage ?? this.profileImage),
    );
  }

  factory UserProfileModel.fromJson(Map<String, dynamic> json) {
    return UserProfileModel(
      fullName: json['fullName'] as String? ?? '',
      username: json['username'] as String? ?? '',
      password: json['password'] as String? ?? '',
      email: json['email'] as String? ?? '',
      age: json['age']?.toString() ?? '25',
      gender: json['gender'] as String? ?? 'Not Specified',
      weight: json['weight']?.toString() ?? '65',
      profileImage: json['profileImage'] as String?,
    );
  }

  Map<String, dynamic> toJson() => {
    'fullName': fullName,
    'username': username,
    'email': email,
    'age': age,
    'gender': gender,
    'weight': weight,
    'profileImage': profileImage,
  };
}
