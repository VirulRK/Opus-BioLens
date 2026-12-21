import 'package:flutter/foundation.dart';
import 'package:biolens/core/models/doctor_share_model.dart';

import '../data/doctor_share_repository.dart';

class DoctorShareState extends ChangeNotifier {
  final List<DoctorSharePassModel> _doctorPasses;

  DoctorShareState(DoctorShareRepository repository)
    : _doctorPasses = List<DoctorSharePassModel>.from(
        repository.loadInitialPasses(),
      );

  List<DoctorSharePassModel> get doctorPasses =>
      List.unmodifiable(_doctorPasses);

  void generateDoctorPass(
    int reportsCount,
    String duration, {
    List<String>? reportTitles,
    bool isUntilRevoked = false,
    String? doctorName,
  }) {
    final tokenNumber = 100 + _doctorPasses.length * 15;
    final passIndex = _doctorPasses.length + 1;
    final otpCode =
        'BL${tokenNumber % 89 + 10}-K${passIndex}X${(passIndex * 7) % 9}';
    final trimmedDoctor = doctorName?.trim();
    final hasDoctorName = trimmedDoctor != null && trimmedDoctor.isNotEmpty;

    final newPass = DoctorSharePassModel(
      id: 'PASS-0$passIndex',
      token: 'TOKEN #BL-$tokenNumber-771',
      reportsCount: reportsCount,
      expiryText: isUntilRevoked ? 'Until Revoked' : 'Expires in $duration',
      timeRemaining: isUntilRevoked
          ? 'Ongoing • 90-day review reminder'
          : 'Active — $duration remaining',
      isUntilRevoked: isUntilRevoked,
      doctorName: hasDoctorName ? trimmedDoctor : null,
      requiresFreshOtp: isUntilRevoked,
      shortUrl: 'biolens.lk/dr/BL-$tokenNumber',
      otp: otpCode.length == 8 ? otpCode : 'BL84-K9X2',
      reportTitles:
          reportTitles ??
          const [
            'Comprehensive Metabolic & Lipid Panel',
            'Fasting Blood Glucose & Full Blood Count',
          ],
    );
    _doctorPasses.insert(0, newPass);
    notifyListeners();
  }

  void revokeDoctorPass(String id) {
    final index = _doctorPasses.indexWhere((p) => p.id == id);
    if (index != -1) {
      _doctorPasses[index] = _doctorPasses[index].copyWith(isRevoked: true);
      notifyListeners();
    }
  }

  void updateDoctorPass(
    String id, {
    required int reportsCount,
    required String duration,
    required List<String> reportTitles,
    bool isUntilRevoked = false,
    String? doctorName,
  }) {
    final index = _doctorPasses.indexWhere((p) => p.id == id);
    if (index != -1) {
      final trimmedDoctor = doctorName?.trim();
      final hasDoctorName = trimmedDoctor != null && trimmedDoctor.isNotEmpty;
      _doctorPasses[index] = _doctorPasses[index].copyWith(
        reportsCount: reportsCount,
        expiryText: isUntilRevoked ? 'Until Revoked' : 'Expires in $duration',
        timeRemaining: isUntilRevoked
            ? 'Ongoing • 90-day review reminder'
            : 'Active — $duration remaining',
        isUntilRevoked: isUntilRevoked,
        doctorName: isUntilRevoked && hasDoctorName ? trimmedDoctor : null,
        clearDoctorName: !isUntilRevoked,
        requiresFreshOtp: isUntilRevoked,
        reportTitles: reportTitles,
        isRevoked: false,
      );
      notifyListeners();
    }
  }

  void reactivateDoctorPass(String id, String duration) {
    final index = _doctorPasses.indexWhere((p) => p.id == id);
    if (index != -1) {
      final isUntilRevoked = duration == 'Until Revoked';
      _doctorPasses[index] = _doctorPasses[index].copyWith(
        isRevoked: false,
        isUntilRevoked: isUntilRevoked,
        expiryText: isUntilRevoked ? 'Until Revoked' : 'Expires in $duration',
        timeRemaining: isUntilRevoked
            ? 'Ongoing • 90-day review reminder'
            : 'Active — $duration remaining',
        requiresFreshOtp: isUntilRevoked,
      );
      notifyListeners();
    }
  }
}
