import 'package:biolens/core/models/user_model.dart';

abstract interface class AuthRepository {
  List<UserProfileModel> loadSeedAccounts();
}

class MockAuthRepository implements AuthRepository {
  const MockAuthRepository();

  @override
  List<UserProfileModel> loadSeedAccounts() => const [
    UserProfileModel(
      fullName: 'Randinu Perera',
      username: 'randinu',
      password: 'password123',
      email: 'randinu@example.com',
      age: '28',
      gender: 'Male',
      weight: '68',
    ),
    UserProfileModel(
      fullName: 'Kamala Perera',
      username: 'kamala_p',
      password: 'password123',
      email: 'kamala@example.com',
      age: '56',
      gender: 'Female',
      weight: '62',
    ),
    UserProfileModel(
      fullName: 'Sunil Perera',
      username: 'sunil_p',
      password: 'password123',
      email: 'sunil@example.com',
      age: '60',
      gender: 'Male',
      weight: '74',
    ),
    UserProfileModel(
      fullName: 'Nimal Perera',
      username: 'nimal_p',
      password: 'password123',
      email: 'nimal@example.com',
      age: '25',
      gender: 'Male',
      weight: '70',
    ),
    UserProfileModel(
      fullName: 'Seeya Perera',
      username: 'seeya_p',
      password: 'password123',
      email: 'seeya@example.com',
      age: '84',
      gender: 'Male',
      weight: '65',
    ),
    UserProfileModel(
      fullName: 'Dilini Senanayake',
      username: 'dilini_s',
      password: 'password123',
      email: 'dilini@example.com',
      age: '29',
      gender: 'Female',
      weight: '58',
    ),
    UserProfileModel(
      fullName: 'Anura Fernando',
      username: 'anura_f',
      password: 'password123',
      email: 'anura@example.com',
      age: '52',
      gender: 'Male',
      weight: '72',
    ),
    UserProfileModel(
      fullName: 'Kavindi Wickramasinghe',
      username: 'kavindi_w',
      password: 'password123',
      email: 'kavindi@example.com',
      age: '27',
      gender: 'Female',
      weight: '54',
    ),
    UserProfileModel(
      fullName: 'Kasun Jayawardena',
      username: 'kasun_j',
      password: 'password123',
      email: 'kasun@example.com',
      age: '31',
      gender: 'Male',
      weight: '75',
    ),
    UserProfileModel(
      fullName: 'Malkanthi Silva',
      username: 'malkanthi_s',
      password: 'password123',
      email: 'malkanthi@example.com',
      age: '58',
      gender: 'Female',
      weight: '60',
    ),
    UserProfileModel(
      fullName: 'Ruwan Silva',
      username: 'ruwan_s',
      password: 'password123',
      email: 'ruwan@example.com',
      age: '34',
      gender: 'Male',
      weight: '69',
    ),
  ];
}
