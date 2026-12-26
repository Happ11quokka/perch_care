import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../services/photo/server_photo.dart';
import '../../models/health_check_record.dart';
import '../../models/photo_check.dart';
import '../../theme/colors.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/perch/perch.dart';
import '../../widgets/photo_check_result_body.dart';
import 'bird_page.dart';

/// 서버가 사진을 지우는 때. 서버 `HEALTH_CHECK_IMAGE_RETENTION_DAYS`와 같다.
/// 화면의 문구는 birdPhotos_retention에 있다.
const Duration photoRetention = Duration(days: 30);

/// `12월 9일 · 배설물 · 살펴볼 점 있음`. 예전 AI의 결과는 날짜와 부위만 말한다.
String photoCheckSummary(
  AppLocalizations l10n,
  HealthCheckRecord record,
  DateTime today,
) {
  final date = record.checkedAt.toLocal();
  final format = date.year == today.year
      ? DateFormat.MMMd(l10n.localeName)
      : DateFormat.yMMMd(l10n.localeName);
  return [
    format.format(date),
    l10n.photo_targetName(PhotoTarget.of(record)?.key ?? ''),
    if (PhotoResultText.isReviewed(record.result))
      photoStatusStyle(l10n, record).$3,
  ].join(' · ');
}

/// 사진 결과 하나의 사진과 본 것 (Figma B1 "사진 확인" 펼침).
///
/// 원인이나 할 일은 보여 주지 않는다. 예전 AI가 쓴 글과 판정은 검토되지 않아서
/// 수의사 검토가 끝나 다른 화면이 열려도 여기서는 보이지 않는다.
class PhotoCheckDetails extends StatelessWidget {
  const PhotoCheckDetails({
    super.key,
    required this.record,
    this.large = false,
    this.onAsk,
    this.onDelete,
  });

  final HealthCheckRecord record;

  /// 사진을 넓게 보여 준다. 아니면 작은 사진을 글 옆에 둔다.
  final bool large;
  final VoidCallback? onAsk;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final reviewed = PhotoResultText.isReviewed(record.result);
    final observations = PhotoResultText.of(
      record,
      assertiveAllowed: false,
    ).observations;
    final target = PhotoTarget.of(record)?.key ?? '';
    final quiet = PerchText.caption.copyWith(color: AppColors.textSecondary);

    final text = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xs,
      children: [
        if (!large && record.imageUrl == null)
          Text(_missingReason(l10n, record, failed: false), style: quiet),
        if (reviewed) ...[
          Text(l10n.photo_checkedAs(target), style: quiet),
          Text(
            photoStatusStyle(l10n, record).$3,
            style: PerchText.label.copyWith(
              color: photoStatusStyle(l10n, record).$1,
            ),
          ),
          if (observations.isNotEmpty)
            Text(
              '${l10n.photo_seen}: ${observations.join(' ')}',
              style: PerchText.bodyS.copyWith(color: AppColors.textPrimary),
            ),
          if (PhotoResultText.statusOf(record) == 'normal')
            Text(l10n.photo_nothingNote, style: quiet),
          Text(l10n.photo_disclaimer, style: quiet),
        ] else
          Text(l10n.birdPhotos_oldResult, style: quiet),
      ],
    );
    final photo = _Photo(record: record, large: large);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (large) ...[
          photo,
          const SizedBox(height: AppSpacing.md),
          text,
        ] else
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.md,
            children: [
              photo,
              Expanded(child: text),
            ],
          ),
        if (onAsk != null || onDelete != null)
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.lg,
            children: [
              if (onAsk != null)
                InlineAction(label: l10n.birdPhotos_ask, onTap: onAsk),
              if (onDelete != null)
                InlineAction(
                  label: l10n.common_delete,
                  destructive: true,
                  onTap: onDelete,
                ),
            ],
          ),
      ],
    );
  }
}

/// 사진이 없는 까닭. 서버가 그사이 지웠으면 주소가 있어도 받지 못한다([failed]).
String _missingReason(
  AppLocalizations l10n,
  HealthCheckRecord record, {
  required bool failed,
}) {
  if (DateTime.now().difference(record.checkedAt) > photoRetention) {
    return l10n.birdPhotos_expired;
  }
  return failed ? l10n.birdPhotos_imageFailed : l10n.birdPhotos_notStored;
}

class _Photo extends StatelessWidget {
  const _Photo({required this.record, required this.large});

  final HealthCheckRecord record;
  final bool large;

  @override
  Widget build(BuildContext context) {
    final url = record.imageUrl;
    if (url == null) return _missing(context, failed: false);

    return ClipRRect(
      borderRadius: AppRadius.radiusMd,
      child: Image(
        image: ServerPhoto.sized(url, large ? 1080 : 168),
        width: large ? double.infinity : 56,
        height: large ? 220 : 56,
        fit: BoxFit.cover,
        semanticLabel: AppLocalizations.of(context).birdProfile_photo,
        errorBuilder: (context, _, _) => _missing(context, failed: true),
      ),
    );
  }

  Widget _missing(BuildContext context, {required bool failed}) {
    final reason = _missingReason(
      AppLocalizations.of(context),
      record,
      failed: failed,
    );
    if (large) {
      return Text(
        reason,
        style: PerchText.bodyS.copyWith(color: AppColors.textPrimary),
      );
    }
    return Semantics(
      label: failed ? reason : null,
      child: Container(
        width: 56,
        height: 56,
        alignment: Alignment.center,
        decoration: const BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: AppRadius.radiusMd,
        ),
        child: const PerchIcon(
          PerchIconData.camera,
          color: AppColors.textTertiary,
        ),
      ),
    );
  }
}
