import 'dart:math' as math;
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

/// 고른 핀과 그 아래 흰 알약 속의 병원 이름 (Figma "MapPin" 선택). 지도의 기본 글자는 바탕이
/// 없어 길 이름과 섞이므로 한 그림으로 만든다. 핀은 그림의 맨 위 가운데에 [pinSize]로 있다.
Future<({Uint8List png, Size size})> namedPinImage(
  String asset, {
  required Size pinSize,
  required String name,
  required TextScaler textScaler,
  required double pixelRatio,
}) async {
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
  final info = await vg.loadPicture(SvgAssetLoader(asset), null);
  try {
    final label = padding.inflateSize(text.size);
    final size = Size(
      math.max(pinSize.width, label.width),
      pinSize.height + AppSpacing.xs + label.height,
    );
    final box = Offset((size.width - label.width) / 2, size.height - label.height) &
        label;
    final png = await _png(size, pixelRatio, (canvas) {
      canvas
        ..save()
        ..translate((size.width - pinSize.width) / 2, 0)
        ..scale(
          pinSize.width / info.size.width,
          pinSize.height / info.size.height,
        )
        ..drawPicture(info.picture)
        ..restore()
        ..drawRRect(
          RRect.fromRectAndRadius(box, Radius.circular(label.height / 2)),
          Paint()..color = AppColors.surfaceCard,
        );
      text.paint(canvas, box.topLeft + padding.topLeft);
    });
    return (png: png, size: size);
  } finally {
    info.picture.dispose();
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
