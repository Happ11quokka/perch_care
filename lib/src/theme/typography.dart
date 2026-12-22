import 'package:flutter/material.dart';

/// 앱의 타이포그래피 스타일 정의
class AppTypography {
  AppTypography._();

  // Font Family
  // 제목: 32 혹은 24
  // 설명글, 버튼 속 내용: 16
  static const String fontFamily = 'Pretendard';

  // Headline Styles (제목)
  static const TextStyle h1 = TextStyle(
    fontSize: 32, // 큰 제목
    fontWeight: FontWeight.bold,
    height: 1.25,
    letterSpacing: -0.5,
  );

  static const TextStyle h2 = TextStyle(
    fontSize: 24, // 작은 제목
    fontWeight: FontWeight.bold,
    height: 1.35,
    letterSpacing: 0,
  );

  static const TextStyle h3 = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.bold,
    height: 1.4,
    letterSpacing: 0,
  );

  static const TextStyle h4 = TextStyle(
    fontSize: 20,
    fontWeight: FontWeight.w600,
    height: 1.4,
    letterSpacing: 0.25,
  );

  static const TextStyle h5 = TextStyle(
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 1.4,
    letterSpacing: 0,
  );

  static const TextStyle h6 = TextStyle(
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.5,
    letterSpacing: 0.15,
  );

  // Body Styles (설명글, 본문)
  static const TextStyle bodyLarge = TextStyle(
    fontSize: 16, // 설명글, 버튼 속 내용
    fontWeight: FontWeight.normal,
    height: 1.5,
    letterSpacing: 0.5,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.normal,
    height: 1.4,
    letterSpacing: 0.25,
  );

  static const TextStyle bodySmall = TextStyle(
    fontSize: 13, // 회원가입 등 중요성이 낮거나, 날짜처럼 반복적인 내용, 혹은 모든 사람들을 위한 정보가 아니라면
    fontWeight: FontWeight.normal,
    height: 1.35,
    letterSpacing: 0.4,
  );

  // Label Styles
  static const TextStyle labelLarge = TextStyle(
    fontSize: 14,
    fontWeight: FontWeight.w500,
    height: 1.4,
    letterSpacing: 0.1,
  );

  static const TextStyle labelMedium = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.w500,
    height: 1.35,
    letterSpacing: 0.5,
  );

  static const TextStyle labelSmall = TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.w500,
    height: 1.3,
    letterSpacing: 0.5,
  );

  // Button Style
  static const TextStyle button = TextStyle(
    fontSize: 16, // 버튼 속 내용
    fontWeight: FontWeight.w600,
    height: 1.15,
    letterSpacing: 0.5,
  );

  // Caption Style
  static const TextStyle caption = TextStyle(
    fontSize: 12,
    fontWeight: FontWeight.normal,
    height: 1.35,
    letterSpacing: 0.4,
  );

  // Overline Style
  static const TextStyle overline = TextStyle(
    fontSize: 10,
    fontWeight: FontWeight.normal,
    height: 1.6,
    letterSpacing: 1.5,
  );
}

/// 개편 디자인의 글자 스타일 (Figma `PERCH/…`).
///
/// 같은 이름의 [AppTypography] 스타일과 줄 높이·자간이 달라 따로 둔다.
/// Figma는 Noto Sans KR로 그려졌지만 토큰 표가 정한 원래 서체는 Pretendard이고,
/// Noto의 Medium은 Pretendard SemiBold(w600)에 해당한다.
/// 색은 넣지 않는다 — 기본 글자색(`#1A1A1A`)이거나 쓰는 곳에서 정한다.
class PerchText {
  PerchText._();

  /// 체중처럼 크게 보여 주는 숫자.
  static const TextStyle displayNum = TextStyle(
    fontFamily: AppTypography.fontFamily,
    fontSize: 40,
    fontWeight: FontWeight.w700,
    height: 1.4,
    letterSpacing: -0.4,
  );

  static const TextStyle titleL = TextStyle(
    fontFamily: AppTypography.fontFamily,
    fontSize: 24,
    fontWeight: FontWeight.w700,
    height: 1.4,
    letterSpacing: 0,
  );

  static const TextStyle titleM = TextStyle(
    fontFamily: AppTypography.fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w700,
    height: 1.4,
    letterSpacing: 0,
  );

  static const TextStyle titleS = TextStyle(
    fontFamily: AppTypography.fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    height: 1.4,
    letterSpacing: 0,
  );

  static const TextStyle body = TextStyle(
    fontFamily: AppTypography.fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w400,
    height: 1.5,
    letterSpacing: 0,
  );

  static const TextStyle bodyS = TextStyle(
    fontFamily: AppTypography.fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w400,
    height: 1.5,
    letterSpacing: 0,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: AppTypography.fontFamily,
    fontSize: 12,
    fontWeight: FontWeight.w400,
    height: 1.5,
    letterSpacing: 0,
  );

  static const TextStyle label = TextStyle(
    fontFamily: AppTypography.fontFamily,
    fontSize: 14,
    fontWeight: FontWeight.w600,
    height: 1.4,
    letterSpacing: 0,
  );

  static const TextStyle button = TextStyle(
    fontFamily: AppTypography.fontFamily,
    fontSize: 16,
    fontWeight: FontWeight.w600,
    height: 1.4,
    letterSpacing: 0,
  );

  /// 그래프 위 값.
  static const TextStyle chartValue = TextStyle(
    fontFamily: AppTypography.fontFamily,
    fontSize: 13,
    fontWeight: FontWeight.w600,
    height: 1.4,
    letterSpacing: 0,
  );

  /// 사료량 휠의 가운데 숫자.
  static const TextStyle pickerNumLg = TextStyle(
    fontFamily: AppTypography.fontFamily,
    fontSize: 34,
    fontWeight: FontWeight.w600,
    height: 42 / 34,
    letterSpacing: 0,
  );

  static const TextStyle pickerNumMd = TextStyle(
    fontFamily: AppTypography.fontFamily,
    fontSize: 22,
    fontWeight: FontWeight.w400,
    height: 28 / 22,
    letterSpacing: 0,
  );

  static const TextStyle pickerNumSm = TextStyle(
    fontFamily: AppTypography.fontFamily,
    fontSize: 18,
    fontWeight: FontWeight.w400,
    height: 24 / 18,
    letterSpacing: 0,
  );

  static const TextStyle pickerUnit = TextStyle(
    fontFamily: AppTypography.fontFamily,
    fontSize: 20,
    fontWeight: FontWeight.w400,
    height: 28 / 20,
    letterSpacing: 0,
  );
}
