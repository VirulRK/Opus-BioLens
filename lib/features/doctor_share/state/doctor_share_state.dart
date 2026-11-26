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
  }) {
    final tokenNumber = 100 + _doctorPasses.length * 15;
    final passIndex = _doctorPasses.length + 1;
    final otpCode =
        'BL${tokenNumber % 89 + 10}-K${passIndex}X${(passIndex * 7) % 9}';
    final newPass = DoctorSharePassModel(
      id: 'PASS-0$passIndex',
      token: 'TOKEN #BL-$tokenNumber-771',
      reportsCount: reportsCount,
      expiryText: 'Expires in $duration',
      timeRemaining: 'Active — $duration remaining',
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
  }) {
    final index = _doctorPasses.indexWhere((p) => p.id == id);
    if (index != -1) {
      _doctorPasses[index] = _doctorPasses[index].copyWith(
        reportsCount: reportsCount,
        expiryText: 'Expires in $duration',
        timeRemaining: 'Active — $duration remaining',
        reportTitles: reportTitles,
        isRevoked: false,
      );
      notifyListeners();
    }
  }

  void reactivateDoctorPass(String id, String duration) {
    final index = _doctorPasses.indexWhere((p) => p.id == id);
    if (index != -1) {
      _doctorPasses[index] = _doctorPasses[index].copyWith(
        isRevoked: false,
        timeRemaining: 'Active — $duration remaining',
      );
      notifyListeners();
    }
  }
}
