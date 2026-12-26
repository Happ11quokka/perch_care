import 'package:flutter/material.dart';

/// 앱의 색상 팔레트 정의
class AppColors {
  AppColors._();

  // Brand Colors (메인 브랜드 컬러)
  static const Color brandPrimary = Color(0xFFFF9A42); // #FF9A42
  static const Color onBrandPrimary = Color(0xFFFFFFFF);

  // Primary Colors
  static const Color primary = brandPrimary;

  // Secondary Colors (주황색 버튼, 그래픽, 포인트 컬러)
  static const Color secondary = brandPrimary;
  static const Color onSecondary = Color(0xFFFFFFFF);

  // Surface Colors
  static const Color surface = Color(0xFFFFFFFF);

  // Error Colors
  static const Color error = Color(0xFFFF572D);
  static const Color onError = Color(0xFFFFFFFF);

  // Grayscale (제목, 타이틀: 거의 검은색 / 읽을 필요가 있는 글들: 중간 회색 / 비활성화, 혹은 중요도가 가장 낮은 문구: 밝은 회색)
  static const Color nearBlack = Color(0xFF1A1A1A); // 거의 검은색 (Near Black)
  static const Color mediumGray = Color(0xFF6B6B6B); // 중간 회색 (Medium Gray)
  static const Color lightGray = Color(0xFFBDBDBD); // 밝은 회색 (Light Gray)

  // Standard Colors
  static const Color black = Color(0xFF000000);
  static const Color white = Color(0xFFFFFFFF);

  // Additional Grayscale
  static const Color gray50 = Color(0xFFFAFAFA);
  static const Color gray100 = Color(0xFFF5F5F5);
  static const Color gray200 = Color(0xFFEEEEEE);
  static const Color gray350 = Color(0xFFD0D0D0);
  static const Color gray500 = Color(0xFF9E9E9E);

  // Warm Tones
  /// 테두리·아이콘 등 **비텍스트** 요소용 웜 그레이. 흰 배경 대비 3.09:1로
  /// UI 컴포넌트 기준(3:1)은 만족하지만 본문 텍스트 기준(4.5:1)에는 미달한다.
  /// 텍스트에는 [textSecondary]를 사용한다.
  static const Color warmGray = Color(0xFF97928A);

  /// 보조·설명·플레이스홀더 **텍스트**용 웜 그레이. [warmGray]의 색조를 유지한
  /// 채 명도만 낮춰, 앱에서 실제로 쓰는 밝은 배경 전체에서 WCAG AA 본문
  /// 기준(4.5:1)을 만족한다 — white 5.23 · gray50 5.01 · gray100 4.79 ·
  /// gray200 4.50 · brandLight 4.86.
  static const Color textSecondary = Color(0xFF706C64);

  /// 밝은 배경 위 **브랜드 색 텍스트**용 딥 오렌지. [brandPrimary]를 텍스트에
  /// 쓰면 흰 배경 대비 2.11:1로 큰 글자 기준(3:1)조차 미달한다. 색조를 유지한
  /// 채 명도를 낮춰 white 5.28 · gray100 4.84 · gray200 4.55를 확보했다.
  ///
  /// 채움(버튼 배경)에는 [brandPrimary]를 그대로 쓴다 — 브랜드 색은 유지한다.
  static const Color brandTextOnLight = Color(0xFFAE5100);

  // Brand Variants
  static const Color brandLight = Color(0xFFFFF5ED);
  static const Color brandDark = Color(0xFFFF7C2A);

  // Semantic Colors
  static const Color danger = Color(0xFFE53935);

  // Semantic Dark Variants (SnackBar, Text)
  static const Color dangerDeep = Color(0xFFC62828);

  /// 카드와 시트. 테두리·그림자 없이 [surfacePage] 바탕과 명도로 구분한다.
  static const Color surfaceCard = surface; // #FFFFFF

  /// 화면 바탕.
  static const Color surfacePage = Color(0xFFF8F7F5);

  /// 들어간 면 — 비선택 칩, 보조 버튼, 시트 위 입력란.
  static const Color surfaceSunken = Color(0xFFF2F1EE);
  static const Color surfaceDivider = Color(0xFFECEAE6);
  static const Color lineDefault = Color(0xFFE6E4E0);

  static const Color textPrimary = nearBlack; // #1A1A1A

  /// "안정" 상태 점과 장식용. 흰 배경 대비 2.68:1이라 읽어야 하는 글에는
  /// [textSecondary]를 쓴다.
  static const Color textTertiary = gray500; // #9E9E9E
  static const Color textDisabled = lightGray; // #BDBDBD

  /// 상태색은 점·글자·테두리에만 쓰고 면을 칠하지 않는다.
  /// 디자인의 #8F6D0B는 [surfaceSunken] 위에서 4.26:1이라 조금 어둡게 했다.
  static const Color statusCaution = Color(0xFF87670A);
  static const Color statusDanger = danger; // #E53935

  /// 위험을 뜻하는 **글자**(지우기, 오류 문구).
  static const Color statusDangerText = dangerDeep; // #C62828

  /// 시트·확인 창 뒤 어둠막 — textPrimary 28%.
  static const Color scrim = Color(0x471A1A1A);

  /// 주 버튼과 선택된 날짜.
  static const LinearGradient brandGradient = LinearGradient(
    colors: [brandPrimary, brandDark],
  );

  /// [brandGradient]의 세로 방향 (지도 핀).
  static const LinearGradient brandGradientVertical = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [brandPrimary, brandDark],
  );

  /// 그래프에서 고른 날의 알약. 지도 핀과 반대로 위가 진하다.
  static const LinearGradient chartPillGradient = LinearGradient(
    begin: Alignment.topCenter,
    end: Alignment.bottomCenter,
    colors: [brandDark, brandPrimary],
  );
}
