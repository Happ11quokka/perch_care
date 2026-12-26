// 지도 SDK 없이, 고른 핀의 그림에 이름이 담긴 흰 알약이 붙는지 본다.
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:perch_care/src/screens/hospital/hospital_pin_image.dart';

import '../layout/layout_harness.dart';

void main() {
  const pin = Size(36, 46);

  setUpAll(setUpLayoutTests);

  testWidgets('이름은 핀 아래의 흰 알약 안에 있고, 길면 줄인다', (tester) async {
    Future<({Size size, int white, int dark})> draw(
      String name, {
      double scale = 1,
    }) async =>
        (await tester.runAsync(() async {
          final (:png, :size) = await namedPinImage(
            'assets/images/map/pin_selected.svg',
            pinSize: pin,
            name: name,
            textScaler: TextScaler.linear(scale),
            pixelRatio: 2,
          );
          final codec = await ui.instantiateImageCodec(png);
          final image = (await codec.getNextFrame()).image;
          expect(image.width, (size.width * 2).ceil());
          expect(image.height, (size.height * 2).ceil());
          final pixels = (await image.toByteData())!;
          var white = 0, dark = 0;
          for (var y = (pin.height * 2).ceil(); y < image.height; y++) {
            for (var x = 0; x < image.width; x++) {
              final rgba = pixels.getUint32((y * image.width + x) * 4);
              if (rgba == 0xFFFFFFFF) white++;
              if (rgba >> 24 < 0x60 && rgba & 0xFF == 0xFF) dark++;
            }
          }
          return (size: size, white: white, dark: dark);
        }))!;

    final short = await draw('새 병원');
    expect(short.dark, greaterThan(0)); // 글자
    expect(short.white, greaterThan(short.dark)); // 바탕
    final long = await draw('가나조류동물병원');
    expect(long.size.width, greaterThan(short.size.width));
    final longest = await draw('24시 서울종합동물의료센터 영등포타임스퀘어점', scale: 2);
    expect(longest.size.width, lessThan(260));
    expect(longest.size.height, greaterThan(long.size.height));
  });
}
