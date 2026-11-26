import 'package:biolens/core/models/doctor_share_model.dart';

abstract interface class DoctorShareRepository {
  List<DoctorSharePassModel> loadInitialPasses();
}

class MockDoctorShareRepository implements DoctorShareRepository {
  const MockDoctorShareRepository();

  @override
  List<DoctorSharePassModel> loadInitialPasses() => const [
    DoctorSharePassModel(
      id: 'PASS-01',
      token: 'TOKEN #BL-84A-992',
      reportsCount: 2,
      expiryText: 'Expires in 24 Hours',
      timeRemaining: 'Active — 42 mins remaining',
      isRevoked: false,
    ),
  ];
}
