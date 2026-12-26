import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/repositories/shelter_repository.dart';
import 'package:perch_care/src/services/shelter/virtual_shelter.dart';

void main() {
  test('첫 체중을 본 것은 새와 날마다 따로, 앱을 다시 켜도 남는다', () async {
    SharedPreferences.setMockInitialValues({});
    final today = DateTime(2026, 12, 26);
    await ShelterRepositoryImpl(VirtualShelter())
        .rememberFirstWeight('p1', today);

    final reopened = ShelterRepositoryImpl(VirtualShelter());
    expect(await reopened.sawFirstWeight('p1', today), isTrue);
    expect(await reopened.sawFirstWeight('p2', today), isFalse);
    expect(await reopened.sawFirstWeight('p1', DateTime(2026, 12, 27)), isFalse);
  });
}
