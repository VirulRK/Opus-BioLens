import 'package:biolens/core/models/family_model.dart';
import 'package:biolens/core/models/user_model.dart';

abstract interface class FamilyRepository {
  List<FamilyProfileModel> loadInitialProfiles();
  String? loadInitialPendingRequest();
}

class MockFamilyRepository implements FamilyRepository {
  const MockFamilyRepository();

  @override
  List<FamilyProfileModel> loadInitialProfiles() => const [
    FamilyProfileModel(
      id: 'FAM-01',
      name: 'Kamala Perera',
      relationship: 'Mother',
      role: AccessRole.privileged,
      username: 'kamala_p',
      iHaveAccess: false,
      hasAccessToMe: true,
    ),
    FamilyProfileModel(
      id: 'FAM-02',
      name: 'Sunil Perera',
      relationship: 'Father',
      role: AccessRole.viewOnly,
      username: 'sunil_p',
      iHaveAccess: false,
      hasAccessToMe: true,
    ),
    FamilyProfileModel(
      id: 'FAM-03',
      name: 'Seeya Perera',
      relationship: 'Grandfather',
      role: AccessRole.viewOnly,
      dob: '1942-07-19',
      gender: 'Male',
      username: 'seeya_p',
      iHaveAccess: true,
      hasAccessToMe: false,
    ),
  ];

  @override
  String? loadInitialPendingRequest() => 'Nimal Perera';
}
