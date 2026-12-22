import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/pet.dart';
import '../../theme/colors.dart';
import '../../theme/typography.dart';
import '../../view_models/pet/bird_profile_view_model.dart';

/// 새 사진. 없으면 이름 첫 글자를 보인다.
class BirdAvatar extends ConsumerWidget {
  const BirdAvatar({super.key, required this.bird, this.picked});

  static const double _size = 72;

  final Pet bird;

  /// 골랐지만 아직 저장하지 않은 사진.
  final Uint8List? picked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photo =
        picked ?? ref.watch(birdPhotoViewModelProvider(bird.id)).valueOrNull;
    return ExcludeSemantics(
      child: Container(
        width: _size,
        height: _size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.surfaceSunken,
          image: photo == null
              ? null
              : DecorationImage(image: MemoryImage(photo), fit: BoxFit.cover),
        ),
        child: photo != null
            ? null
            : Text(
                bird.name.characters.firstOrNull ?? '',
                // 정해진 크기의 원 안에 있어 글자 크기 설정을 따라 커지지 않는다.
                textScaler: TextScaler.noScaling,
                style: PerchText.titleL.copyWith(color: AppColors.textPrimary),
              ),
      ),
    );
  }
}
