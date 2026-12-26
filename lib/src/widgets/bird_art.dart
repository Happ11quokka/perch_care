import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../models/body_shape.dart';
import '../models/daily_record.dart';
import '../theme/durations.dart';

/// 한 종의 그림. 몸 그림은 모두 같은 200x260 틀이고 배경이 투명하다.
typedef _ArtSet = ({
  /// 첫 기록 전의 흐린 그림
  String faint,

  /// 마름부터 과체중까지
  List<String> steps,

  /// 3단계에서 반짝이와 움직임 선만 뺀 그림. 새의 모양은 같다. 다른 단계에는 반짝이가 없다.
  String calm,

  /// 기운 그림의 파일 이름 앞에 붙는 말
  String moodPrefix,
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
  moodPrefix: '',
);

/// 종별 그림의 파일 이름. 키는 `Pet.breedKey`(서버 품종 표의 영어 이름)이다. 그림이 생기면
/// 한 줄을 더한다. 왕관앵무와 여기 없는 종은 [_cockatiel]로 그린다.
const Map<String, String> _fileByBreed = {
  'Budgerigar': 'budgerigar',
  'Lovebird': 'lovebird',
  'Green-cheeked Conure': 'green_cheeked_conure',
  'Sun Conure': 'sun_conure',
  'Monk Parakeet': 'monk_parakeet',
  'Indian Ringneck': 'indian_ringneck',
  'Senegal Parrot': 'senegal_parrot',
  'Caique': 'caique',
  'African Grey': 'african_grey',
  'Eclectus': 'eclectus',
  'Alexandrine Parakeet': 'alexandrine_parakeet',
  "Bourke's Parakeet": 'bourkes_parakeet',
  'Lineolated Parakeet': 'lineolated_parakeet',
};

_ArtSet _artOf(String? breedKey) {
  final name = _fileByBreed[breedKey];
  if (name == null) return _cockatiel;
  final file = 'assets/images/bird/${name}_lv';
  return (
    faint: '${file}0.png',
    steps: [for (var step = 1; step <= 5; step++) '$file$step.png'],
    calm: '${file}3_calm.png',
    moodPrefix: '${name}_',
  );
}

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
    final art = _artOf(breedKey);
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

/// 그날의 기운을 그 종의 얼굴로 보인다.
class MoodArt extends StatelessWidget {
  const MoodArt({
    super.key,
    required this.breedKey,
    required this.mood,
    this.size,
    this.semanticLabel,
  });

  final String? breedKey;
  final Mood mood;

  /// 없으면 자리에 맞춘다.
  final double? size;

  /// 없으면 장식이다.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) => Image.asset(
        'assets/images/mood/${_artOf(breedKey).moodPrefix}${mood.value}.png',
        width: size,
        height: size,
        semanticLabel: semanticLabel,
        excludeFromSemantics: semanticLabel == null,
      );
}
