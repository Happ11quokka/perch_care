import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../providers/today_provider.dart';
import '../../router/chat_navigation.dart';
import '../../services/storage/health_check_storage_service.dart';
import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/health_check/bird_photo_checks_view_model.dart';
import '../../widgets/app_loading.dart';
import '../../widgets/perch/perch.dart';
import '../hospital/emergency_sheet.dart';
import '../settings/settings_page.dart';
import 'bird_page.dart';
import 'photo_check_details.dart';

/// 새 하나의 지난 사진 결과. 보고 지운다. `openBirdPhotos`로 연다.
class BirdPhotosScreen extends ConsumerWidget {
  const BirdPhotosScreen({super.key, required this.petId, this.openCheckId});

  final String petId;

  /// 처음부터 펼쳐 둘 결과.
  final String? openCheckId;

  Future<void> _delete(
    BuildContext context,
    WidgetRef ref,
    HealthCheckRecord record,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showPerchConfirmDialog(
      context,
      title: l10n.birdPhotos_deleteTitle,
      message: l10n.birdPhotos_deleteMessage,
      confirmLabel: l10n.common_delete,
    );
    if (!confirmed || !context.mounted) return;
    try {
      await ref
          .read(birdPhotoChecksViewModelProvider(petId).notifier)
          .delete(record);
      if (context.mounted) PerchToast.show(context, l10n.birdPhotos_deleted);
    } catch (_) {
      if (!context.mounted) return;
      PerchToast.show(
        context,
        l10n.birdPhotos_deleteFailed,
        duration: AppDurations.snackBarDisplay,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(birdPhotoChecksViewModelProvider(petId));
    final today = ref.watch(todayProvider);
    final records = state.valueOrNull;
    final quiet = PerchText.bodyS.copyWith(color: AppColors.textSecondary);

    return BirdPage(
      title: l10n.birdPhotos_title,
      trailing: const Padding(
        padding: EdgeInsetsDirectional.only(end: AppSpacing.md),
        child: EmergencyButton(),
      ),
      child: records == null
          ? state.hasError
                ? SettingsLoadFailed(
                    message: l10n.birdPhotos_listFailed,
                    onRetry: () =>
                        ref.invalidate(birdPhotoChecksViewModelProvider(petId)),
                  )
                : AppLoading.fullPage()
          : ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                AppSpacing.sm,
                AppSpacing.lg,
                AppSpacing.xxl,
              ),
              children: [
                Text(
                  records.isEmpty
                      ? l10n.birdProfile_photoNone
                      : l10n.birdPhotos_retention,
                  style: quiet,
                ),
                const SizedBox(height: AppSpacing.lg),
                for (final record in records)
                  Padding(
                    key: ValueKey(record.id),
                    padding: const EdgeInsets.only(bottom: AppSpacing.sm),
                    child: PerchCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.lg,
                      ),
                      child: ExpandableRow(
                        title: photoCheckSummary(l10n, record, today),
                        initiallyOpen: record.id == openCheckId,
                        child: PhotoCheckDetails(
                          record: record,
                          large: true,
                          onAsk: () => openChatWithPhoto(
                            context,
                            birdId: petId,
                            record: record,
                          ),
                          onDelete: () => _delete(context, ref, record),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
    );
  }
}
