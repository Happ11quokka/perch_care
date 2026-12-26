import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:perch_care/l10n/app_localizations.dart';
import 'package:perch_care/src/models/breed_standard.dart';
import 'package:perch_care/src/view_models/pet/breed_name.dart';

BreedStandard _breed(String name, String? variant) => BreedStandard.fromJson({
      'id': 'b',
      'display_name': name,
      'species_category': 'small',
      'breed_variant': variant,
      'weight_min_g': 30,
      'weight_ideal_min_g': 35,
      'weight_ideal_max_g': 45,
      'weight_max_g': 60,
    });

void main() {
  test('형태는 서버의 영어 대신 앱 언어로 적고, 일반형은 적지 않는다', () {
    final ko = lookupAppLocalizations(const Locale('ko'));
    final zh = lookupAppLocalizations(const Locale('zh'));
    expect(_breed('사랑앵무 (exhibition)', 'exhibition').nameIn(ko), '사랑앵무 (전시형)');
    expect(_breed('사랑앵무 (standard)', 'standard').nameIn(ko), '사랑앵무');
    expect(_breed('虎皮鹦鹉 (exhibition)', 'exhibition').nameIn(zh), '虎皮鹦鹉（展示型）');
    expect(_breed('왕관앵무', null).nameIn(ko), '왕관앵무');
  });
}
