import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/body_shape.dart';
import '../theme/durations.dart';

/// 한 종의 그림. 모두 같은 200x260 틀이고 배경이 투명하다.
typedef _ArtSet = ({
  /// 첫 기록 전의 흐린 그림
  String faint,

  /// 마름부터 과체중까지
  List<String> steps,
});

const _ArtSet _cockatiel = (
  faint: 'assets/images/bird/cockatiel_lv0.svg',
  steps: [
    'assets/images/bird/cockatiel_lv1.png',
    'assets/images/bird/cockatiel_lv2.png',
    'assets/images/bird/cockatiel_lv3.svg',
    'assets/images/bird/cockatiel_lv4.png',
    'assets/images/bird/cockatiel_lv5.png',
  ],
);

/// 종별 그림. 키는 `Pet.breedKey`. 그림이 생기면 한 줄을 더하면 된다.
/// 여기 없는 종은 당분간 왕관앵무로 그린다.
const Map<String, _ArtSet> _artByBreed = {'Cockatiel': _cockatiel};

/// 체형에 맞는 새 그림. 장식이므로 뜻은 옆의 글이나 감싸는 위젯이 전한다.
class BirdArt extends StatelessWidget {
  const BirdArt({
    super.key,
    required this.breedKey,
    this.step,
    this.faint = false,
    this.width = 200,
  });

  final String? breedKey;

  /// 단계를 모르면 null. 기본 그림(3단계)으로 그린다.
  final BodyStep? step;

  /// 첫 체중을 기록하기 전.
  final bool faint;
  final double width;

  @override
  Widget build(BuildContext context) {
    final art = _artByBreed[breedKey] ?? _cockatiel;
    final path =
        faint ? art.faint : art.steps[(step ?? BodyStep.justRight).index];
    final height = width * 260 / 200;
    return ExcludeSemantics(
      child: AnimatedSwitcher(
        duration: AppDurations.of(context, AppDurations.normal),
        child: path.endsWith('.svg')
            ? SvgPicture.asset(
                path,
                key: ValueKey(path),
                width: width,
                height: height,
              )
            : Image.asset(
                path,
                key: ValueKey(path),
                width: width,
                height: height,
                fit: BoxFit.contain,
              ),
      ),
    );
  }
}
