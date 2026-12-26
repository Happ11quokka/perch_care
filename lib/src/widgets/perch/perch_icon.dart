import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../theme/colors.dart';

/// Figma "Icon · …" 선 아이콘. 새 아이콘은 `assets/images/icons/`에 넣고
/// 여기에 이름을 더한다.
enum PerchIconData {
  check('check', 16),

  /// 새 칩의 "오늘 기록" 표시용 작은 체크.
  checkSmall('check_small', 12),
  plus('plus', 16),
  more('more', 24),
  clock('clock', 12),
  bell('bell', 22),
  settings('settings', 22),
  back('back', 24),
  close('close', 20),
  chevronRight('chevron_right', 16),
  chevronDown('chevron_down', 16),
  monthPrev('month_prev', 16),
  monthNext('month_next', 16),
  lock('lock', 24),

  /// 캘린더 분할 버튼의 자물쇠.
  lockSmall('lock_small', 12),
  feather('feather', 24),

  // 큰 그림을 줄이면 선이 가늘어진다. 작게 쓸 때는 그 크기로 그린 그림을 쓴다.
  featherSmall('feather_small', 18),
  featherTiny('feather_tiny', 14),
  birdThumb('bird_thumb', 28),
  birdSmall('bird_small', 18),
  birdTiny('bird_tiny', 13),
  profile('profile', 24),
  camera('camera', 24),
  cameraSmall('camera_small', 18),
  history('history', 20),
  send('send', 16),

  /// 질문 한도 안내의 달력.
  limit('limit', 40),
  shelter('shelter', 24),
  wifi('wifi', 18),
  share('share', 18),
  download('download', 24),
  search('search', 18),
  addFriend('add_friend', 16),
  poke('poke', 15),
  cheer('cheer', 15),
  greeting('greeting', 15),
  phone('phone', 16),
  directions('directions', 16),
  copy('copy', 16),

  /// "위급해요" 버튼의 느낌표.
  emergency('emergency', 14),
  map('map', 24),
  angbaksaFace('angbaksa_face', 16.2857);

  const PerchIconData(this._file, this._size);

  final String _file;
  final double _size;
}

/// 장식용 아이콘. 뜻이 필요한 곳에서는 감싸는 위젯이 `Semantics`를 준다.
class PerchIcon extends StatelessWidget {
  const PerchIcon(this.icon, {super.key, this.size, this.color});

  final PerchIconData icon;

  /// 생략하면 아이콘이 그려진 원래 크기.
  final double? size;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return SvgPicture.asset(
      'assets/images/icons/${icon._file}.svg',
      width: size ?? icon._size,
      height: size ?? icon._size,
      excludeFromSemantics: true,
      colorFilter: ColorFilter.mode(
        color ?? AppColors.textPrimary,
        BlendMode.srcIn,
      ),
    );
  }
}
