import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/account.dart';
import '../../theme/colors.dart';
import '../../theme/typography.dart';
import '../../view_models/account/account_view_model.dart';

/// 보호자 사진. 없으면 이름 첫 글자를 보인다.
class ProfileAvatar extends ConsumerWidget {
  const ProfileAvatar({
    super.key,
    required this.account,
    required this.size,
    this.picked,
  });

  final Account account;
  final double size;

  /// 골랐지만 아직 저장하지 않은 사진.
  final Uint8List? picked;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final photo = picked ??
        ref.watch(profilePhotoViewModelProvider(account.id)).valueOrNull;
    final name = account.nickname?.trim() ?? '';
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: AppColors.surfaceSunken,
          image: photo == null
              ? null
              : DecorationImage(image: MemoryImage(photo), fit: BoxFit.cover),
        ),
        child: photo != null || name.isEmpty
            ? null
            : Text(
                name.characters.first,
                // 정해진 크기의 원 안에 있어 글자 크기 설정을 따라 커지지 않는다.
                textScaler: TextScaler.noScaling,
                style: PerchText.titleM.copyWith(color: AppColors.textPrimary),
              ),
      ),
    );
  }
}
