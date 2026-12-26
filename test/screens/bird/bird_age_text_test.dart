import 'package:flutter_test/flutter_test.dart';
import 'package:perch_care/l10n/app_localizations_ko.dart';
import 'package:perch_care/src/models/pet_birth.dart';
import 'package:perch_care/src/screens/profile/bird_age_text.dart';

/// 서버의 test_visit_summary.py `test_age_is_the_same_as_in_the_app`과 같은 표다.
const _ages = [
  ('day', '2026-12-23', '2026-12-23', '생후 0일'),
  ('day', '2026-09-19', '2026-09-19', '생후 95일'),
  ('day', '2026-09-14', '2026-09-14', '3개월'),
  ('day', '2025-12-24', '2025-12-24', '11개월'),
  ('day', '2025-06-23', '2025-06-23', '1살'),
  ('month', '2026-12-01', '2026-12-31', '1개월 미만'),
  ('month', '2026-04-01', '2026-04-30', '7개월'),
  ('approximate', '2025-12-23', '2026-12-23', '1살 이하'),
  ('approximate', '2023-12-23', '2025-12-23', '1~3살'),
  ('approximate', '2023-12-23', '2024-01-02', '2~3살'),
  ('approximate', '2023-12-23', '2023-12-23', '3살'),
  ('approximate', null, '2023-12-23', '3살 이상'),
];

void main() {
  for (final (precision, earliest, latest, expected) in _ages) {
    test('$precision $earliest~$latest은 $expected', () {
      final birth = PetBirth.fromPetJson({
        'birth_precision': precision,
        'birth_date': earliest,
        'birth_date_earliest': earliest,
        'birth_date_latest': latest,
      });
      expect(
        birdAgeText(AppLocalizationsKo(), birth, DateTime(2026, 12, 23)),
        expected,
      );
    });
  }

  test('아직 오지 않은 생일은 말하지 않는다', () {
    final birth = PetBirth.month(2027, 1);
    expect(birdAgeText(AppLocalizationsKo(), birth, DateTime(2026, 12, 23)),
        isNull);
  });
}
