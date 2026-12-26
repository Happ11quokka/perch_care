import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';

/// 네이버 지도에 넘길 그림. [pixelRatio]는 휴대폰 화면의 배율이다.
Future<Uint8List> mapImage(String asset, {required double pixelRatio}) async {
  final info = await vg.loadPicture(SvgAssetLoader(asset), null);
  try {
    return await _png(
      info.size,
      pixelRatio,
      (canvas) => canvas.drawPicture(info.picture),
    );
  } finally {
    info.picture.dispose();
  }
}

/// 고른 핀 아래에 두는 흰 알약 속의 병원 이름 (Figma "MapPin" 선택). 지도의 기본 글자는
/// 바탕이 없어 길 이름과 섞인다. 맨 위의 [AppSpacing.xs]는 핀과의 틈이라 비어 있다.
Future<({Uint8List png, Size size})> pinNameImage(
  String name, {
  required TextScaler textScaler,
  required double pixelRatio,
}) async {
  const gap = AppSpacing.xs;
  const padding =
      EdgeInsets.symmetric(horizontal: AppSpacing.md, vertical: AppSpacing.xs);
  final text = TextPainter(
    text: TextSpan(
      text: name,
      style: PerchText.caption.copyWith(color: AppColors.textPrimary),
    ),
    textDirection: TextDirection.ltr,
    textScaler: textScaler,
    locale: const Locale('ko'),
    // 온전한 이름은 지도 아래의 카드에 있다.
    maxLines: 1,
    ellipsis: '…',
  )..layout(maxWidth: 200);
  try {
    final pill = const Offset(0, gap) & padding.inflateSize(text.size);
    final size = Size(pill.width, pill.bottom);
    final png = await _png(size, pixelRatio, (canvas) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(pill, Radius.circular(pill.height / 2)),
        Paint()..color = AppColors.surfaceCard,
      );
      text.paint(canvas, pill.topLeft + padding.topLeft);
    });
    return (png: png, size: size);
  } finally {
    text.dispose();
  }
}

Future<Uint8List> _png(
  Size size,
  double pixelRatio,
  void Function(Canvas canvas) paint,
) async {
  final recorder = ui.PictureRecorder();
  paint(Canvas(recorder)..scale(pixelRatio));
  final picture = recorder.endRecording();
  final image = await picture.toImage(
    (size.width * pixelRatio).ceil(),
    (size.height * pixelRatio).ceil(),
  );
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  picture.dispose();
  image.dispose();
  return bytes!.buffer.asUint8List();
}
