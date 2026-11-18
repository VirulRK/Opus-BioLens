enum AccessRole {
  self,
  viewOnly,
  privileged,
  dependent,
}

class BiomarkerData {
  final String name;
  final double value;
  final String unit;
  final double refMin;
  final double refMax;
  final String refIntervalText;
  final bool isHigh;
  final bool isLow;

  BiomarkerData({
    required this.name,
    required this.value,
    required this.unit,
    required this.refMin,
    required this.refMax,
    required this.refIntervalText,
    this.isHigh = false,
    this.isLow = false,
  });

  bool get isNormal => !isHigh && !isLow;
}

class HistoricalTrendPoint {
  final String label;
  final double value;
  final String date;

  HistoricalTrendPoint({
    required this.label,
    required this.value,
    required this.date,
  });
}

class LabReportModel {
  final String id;
  final String title;
  final String labName;
  final String date;
  final String source; // 'Lab Delivered' | 'Manual Upload'
  final int abnormalCount;
  final int totalBiomarkers;
  final List<BiomarkerData> biomarkers;
  final List<String> aiSummaryBullets;

  LabReportModel({
    required this.id,
    required this.title,
    required this.labName,
    required this.date,
    required this.source,
    required this.abnormalCount,
    required this.totalBiomarkers,
    required this.biomarkers,
    required this.aiSummaryBullets,
  });
}

class HealthGoalModel {
  String biomarkerName;
  double startValue;
  double currentValue;
  double targetValue;
  String targetDate;
  String unit;

  HealthGoalModel({
    required this.biomarkerName,
    required this.startValue,
    required this.currentValue,
    required this.targetValue,
    required this.targetDate,
    required this.unit,
  });

  double get progressFraction {
    double totalDelta = (startValue - targetValue).abs();
    if (totalDelta == 0) return 1.0;
    double achievedDelta = (startValue - currentValue).abs();
    return (achievedDelta / totalDelta).clamp(0.0, 1.0);
  }

  int get progressPercent => (progressFraction * 100).round();
}

class DoctorSharePassModel {
  final String id;
  final String token;
  final int reportsCount;
  final String expiryText;
  String timeRemaining;
  bool isRevoked;

  DoctorSharePassModel({
    required this.id,
    required this.token,
    required this.reportsCount,
    required this.expiryText,
    required this.timeRemaining,
    this.isRevoked = false,
  });
}

class FamilyProfileModel {
  final String id;
  String name;
  final String relationship;
  final AccessRole role;
  String? dob;
  String? gender;

  FamilyProfileModel({
    required this.id,
    required this.name,
    required this.relationship,
    required this.role,
    this.dob,
    this.gender,
  });
}

class SupportTicketModel {
  final String id;
  final String subject;
  final String query;
  final bool isResolved;
  final String? adminReply;
  int? userRating;

  SupportTicketModel({
    required this.id,
    required this.subject,
    required this.query,
    this.isResolved = true,
    this.adminReply,
    this.userRating,
  });
}

class ChatMessageModel {
  final bool isUser;
  final String text;
  final String? contextReport;
  final List<String>? comparisonBullets;
  final String? mealTip;
  final bool hasDisclaimer;

  ChatMessageModel({
    required this.isUser,
    required this.text,
    this.contextReport,
    this.comparisonBullets,
    this.mealTip,
    this.hasDisclaimer = true,
  });
}

class UserProfileModel {
  String fullName;
  String username;
  String password;
  String email;
  String age;
  String gender;
  String weight;
  String? profileImage; // image URL, preset key, or custom asset

  UserProfileModel({
    required this.fullName,
    required this.username,
    required this.password,
    this.email = "randinu@example.com",
    this.age = "28",
    this.gender = "Male",
    this.weight = "68",
    this.profileImage,
  });

  String get initials {
    final parts = fullName.trim().split(' ');
    if (parts.isEmpty) return 'BL';
    if (parts.length == 1) return parts[0].isNotEmpty ? parts[0][0].toUpperCase() : 'BL';
    return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
  }
}
