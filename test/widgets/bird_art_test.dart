import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:perch_care/src/models/body_shape.dart';
import 'package:perch_care/src/models/daily_record.dart';
import 'package:perch_care/src/widgets/bird_art.dart';

/// 서버 품종 표의 영어 이름. 앱의 `Pet.breedKey`와 같다.
Set<String> _breeds() => {
      for (final match in RegExp(r"\('parrot', '((?:[^']|'')+)'").allMatches(
          File('backend/alembic/versions/010_add_breed_standards.py')
              .readAsStringSync()))
        match[1]!.replaceAll("''", "'"),
    };

/// 지금 그려진 그림의 파일.
String _shown() {
  final image = find.byType(Image).evaluate();
  if (image.isNotEmpty) {
    return ((image.first.widget as Image).image as AssetImage).assetName;
  }
  final svg = find.byType(SvgPicture).evaluate().first.widget as SvgPicture;
  return (svg.bytesLoader as SvgAssetLoader).assetName;
}

Future<String> _draw(WidgetTester tester, Widget art) async {
  await tester.pumpWidget(
    Directionality(
      key: UniqueKey(),
      textDirection: TextDirection.ltr,
      child: Center(child: art),
    ),
  );
  return _shown();
}

void main() {
  testWidgets('품종 표의 모든 종이 자기 그림으로 보인다', (tester) async {
    final breeds = _breeds();
    expect(breeds, hasLength(14));
    final normals = <String>{};
    for (final breed in breeds) {
      final files = [
        await _draw(tester, BirdArt(breedKey: breed, faint: true)),
        await _draw(tester, BirdArt(breedKey: breed, calm: true)),
        for (final step in BodyStep.values)
          await _draw(tester, BirdArt(breedKey: breed, step: step)),
        for (final mood in Mood.values)
          await _draw(tester, MoodArt(breedKey: breed, mood: mood)),
      ];
      expect(files.toSet(), hasLength(files.length), reason: breed);
      for (final file in files) {
        expect(File(file).existsSync(), isTrue, reason: '$breed: $file');
      }
      normals.add(await _draw(tester, BirdArt(breedKey: breed)));
    }
    expect(normals, hasLength(breeds.length));
  });

  testWidgets('표에 없는 종은 왕관앵무로 보인다', (tester) async {
    expect(await _draw(tester, const BirdArt(breedKey: null)),
        contains('cockatiel_lv3'));
  });
}
