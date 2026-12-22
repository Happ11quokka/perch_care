import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../config/environment.dart';
import '../../models/consultation.dart';
import '../../theme/colors.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/perch/perch.dart';
import '../bird/photo_check_details.dart';

/// `12월 9일`, 올해가 아니면 해까지.
String attachedDay(AppLocalizations l10n, DateTime day) =>
    (day.year == DateTime.now().year
            ? DateFormat.MMMd(l10n.localeName)
            : DateFormat.yMMMd(l10n.localeName))
        .format(day);

/// 다음 질문에 붙일 것. 입력 칸 위에 보이고, 보내기 전에 뺄 수 있다.
class PendingAttachments extends StatelessWidget {
  const PendingAttachments({
    super.key,
    this.photo,
    this.photoBird,
    this.day,
    required this.onRemovePhoto,
    required this.onRemoveDay,
  });

  final AttachedPhoto? photo;

  /// 두 마리와 이야기할 때만 준다.
  final String? photoBird;
  final DateTime? day;
  final VoidCallback onRemovePhoto;
  final VoidCallback onRemoveDay;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ColoredBox(
      color: AppColors.surfaceCard,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.sm,
          AppSpacing.lg,
          0,
        ),
        child: Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: [
            if (photo case final photo?)
              _Attached(
                label: [
                  ?photoBird,
                  l10n.dayDetail_photoOf(l10n.photo_targetName(photo.target)),
                ].join(' · '),
                onRemove: onRemovePhoto,
              ),
            if (day case final day?)
              _Attached(
                label: l10n.angbaksa_aboutDay(attachedDay(l10n, day)),
                onRemove: onRemoveDay,
              ),
          ],
        ),
      ),
    );
  }
}

class _Attached extends StatelessWidget {
  const _Attached({required this.label, required this.onRemove});

  final String label;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: AppColors.surfaceSunken,
        borderRadius: AppRadius.radiusXxl,
      ),
      padding: const EdgeInsetsDirectional.only(start: AppSpacing.md),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Flexible(
            child: Text(
              label,
              style: PerchText.caption.copyWith(color: AppColors.textPrimary),
            ),
          ),
          IconButton(
            tooltip: AppLocalizations.of(context).angbaksa_detach,
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            onPressed: onRemove,
            icon: const PerchIcon(
              PerchIconData.close,
              size: 16,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}

/// 질문에 붙인 사진 결과 (Figma H7): 사진과 부위, 사진에서 본 것.
class PhotoBubble extends StatelessWidget {
  const PhotoBubble({super.key, required this.photo, required this.twoBirds});

  final AttachedPhoto photo;
  final bool twoBirds;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final quiet = PerchText.caption.copyWith(color: AppColors.textSecondary);
    if (photo.deleted) {
      return Align(
        alignment: AlignmentDirectional.centerEnd,
        child: Text(l10n.angbaksa_photoDeleted, style: quiet),
      );
    }

    Widget missing(String reason) => Container(
          width: 188,
          constraints: const BoxConstraints(minHeight: 56),
          alignment: Alignment.center,
          padding: const EdgeInsets.all(AppSpacing.md),
          color: AppColors.surfaceSunken,
          child: Text(reason, textAlign: TextAlign.center, style: quiet),
        );
    final date = photo.date;
    final url = photo.imageUrl;
    final bird = twoBirds ? photo.birdName : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 6,
      children: [
        ClipRRect(
          borderRadius: AppRadius.radiusLg,
          child: url == null
              ? missing(
                  date != null &&
                          DateTime.now().difference(date) > photoRetention
                      ? l10n.birdPhotos_expired
                      : l10n.birdPhotos_notStored,
                )
              : Image.network(
                  Environment.resolveImageUrl(url),
                  width: 188,
                  height: 140,
                  cacheWidth: 564,
                  fit: BoxFit.cover,
                  semanticLabel:
                      l10n.dayDetail_photoOf(l10n.photo_targetName(photo.target)),
                  errorBuilder: (_, _, _) =>
                      missing(l10n.birdPhotos_imageFailed),
                ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: 6,
          ),
          decoration: const BoxDecoration(
            color: AppColors.surfaceSunken,
            borderRadius: AppRadius.radiusXxl,
          ),
          child: Text(
            [?bird, l10n.photo_checkedAs(photo.target)].join(' · '),
            style: quiet,
          ),
        ),
        for (final line in photo.lines)
          Text(line, textAlign: TextAlign.end, style: quiet),
      ],
    );
  }
}
