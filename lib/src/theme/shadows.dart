import 'package:flutter/material.dart';

/// 앱의 그림자 효과 정의
class AppShadows {
  AppShadows._();

  /// Figma PERCH/elevation-soft — 토스트처럼 떠 있는 작은 요소.
  static const List<BoxShadow> soft = [
    BoxShadow(
      color: Color(0x0A000000), // 4% opacity
      offset: Offset(0, 1),
      blurRadius: 2,
    ),
    BoxShadow(
      color: Color(0x0A000000), // 4% opacity
      offset: Offset(0, 2),
      blurRadius: 6,
    ),
  ];
}
