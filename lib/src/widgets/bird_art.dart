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

  /// 3단계에서 반짝이와 움직임 선만 뺀 그림. 새의 모양은 같다. 다른 단계에는 반짝이가 없다.
  String calm,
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
  calm: 'assets/images/bird/cockatiel_lv3_calm.svg',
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
    this.calm = false,
    this.width = 200,
  });

  final String? breedKey;

  /// 단계를 모르면 null. 기본 그림(3단계)으로 그린다.
  final BodyStep? step;

  /// 첫 체중을 기록하기 전.
  final bool faint;

  /// 살펴볼 것이 있어 반짝이지 않는다. 체형을 말하는 것이 아니라 새의 모양은 그대로다.
  final bool calm;
  final double width;

  @override
  Widget build(BuildContext context) {
    final art = _artByBreed[breedKey] ?? _cockatiel;
    final shown = step ?? BodyStep.justRight;
    final path = faint
        ? art.faint
        : calm && shown == BodyStep.justRight
            ? art.calm
            : art.steps[shown.index];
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
