import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/pet.dart';
import '../../models/record_export.dart';
import '../../providers/today_provider.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../utils/error_handler.dart';
import '../../view_models/export/record_export_view_model.dart';
import '../../view_models/pet/pet_list_view_model.dart';
import '../../widgets/bird_date_picker_sheet.dart';
import '../../widgets/perch/perch.dart';

/// 기록을 엑셀이나 CSV로 내보내는 시트 (Figma S5). [petId]가 없으면 활성 새로 연다.
Future<void> showRecordExportSheet(
  BuildContext context, {
  String? petId,
  ExportPeriod period = ExportPeriod.all,
}) =>
    showPerchBottomSheet<void>(
      context,
      builder: (_) => _RecordExportSheet((petId: petId, period: period)),
    );

class _RecordExportSheet extends ConsumerStatefulWidget {
  const _RecordExportSheet(this.start);

  final RecordExportStart start;

  @override
  ConsumerState<_RecordExportSheet> createState() => _RecordExportSheetState();
}

class _RecordExportSheetState extends ConsumerState<_RecordExportSheet> {
  static const _longToast = Duration(seconds: 3);

  /// 파일을 만들고 공유 창이 닫힐 때까지. 그동안 다시 누를 수 없다.
  bool _busy = false;

  late final _provider = recordExportViewModelProvider(widget.start);

  Future<void> _create(BuildContext button) async {
    final l10n = AppLocalizations.of(context);
    final viewModel = ref.read(_provider.notifier);
    final format = ref.read(_provider).format;
    setState(() => _busy = true);
    try {
      final unsent = await viewModel.sendUnsent();
      if (!mounted) return;
      if (unsent > 0) {
        final goOn = await showPerchConfirmDialog(
          context,
          title: l10n.export_unsentTitle,
          message: l10n.export_unsentMessage(unsent),
          confirmLabel: l10n.export_unsentConfirm,
          destructive: false,
        );
        if (!goOn || !mounted) return;
      }

      final handedOver = await viewModel.export((file) async {
        if (!mounted || !button.mounted) return false;
        PerchToast.show(
          context,
          l10n.export_created(format.name),
          duration: _longToast,
        );
        final result = await _share(button, file, format);
        return result.status != ShareResultStatus.dismissed;
      });
      if (mounted && handedOver) Navigator.of(context).pop();
    } catch (e) {
      if (kDebugMode) debugPrint('[RecordExport] $e');
      if (!mounted) return;
      PerchToast.show(
        context,
        switch (e) {
          NoRecordsToExport() => l10n.export_none,
          TooManyRecordsToExport() => l10n.export_tooMany,
          _ => ErrorHandler.getUserMessage(e, l10n),
        },
        duration: _longToast,
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<ShareResult> _share(
    BuildContext button,
    File file,
    ExportFormat format,
  ) {
    // iPad의 공유 창은 버튼에 붙는다.
    final box = button.findRenderObject() as RenderBox?;
    return Share.shareXFiles(
      [XFile(file.path, mimeType: format.mimeType)],
      sharePositionOrigin:
          box == null ? null : box.localToGlobal(Offset.zero) & box.size,
    );
  }

  Future<void> _pickDay({
    required String title,
    required DateTime day,
    required DateTime first,
    required DateTime last,
    required ValueChanged<DateTime> onPicked,
  }) async {
    final picked = await showBirdDatePicker(
      context,
      title: title,
      first: first,
      last: last,
      initial: (year: day.year, month: day.month, day: day.day),
    );
    if (picked == null || !mounted) return;
    onPicked(DateTime(picked.year, picked.month, picked.day!));
  }

  /// "전체" 칩. 고른 새와 항목의 첫 기록일을 모두 알 때만 기간을 붙인다.
  String _allPeriod(AppLocalizations l10n, RecordExportState state) {
    // 끈 항목도 지켜본다. 다시 켤 때 또 받지 않는다.
    final firsts = [
      for (final id in state.petIds)
        for (final item in ExportItem.values)
          if (ref.watch(firstRecordDayProvider((petId: id, item: item)))
              case final first when state.items.contains(item))
            first,
    ];
    final days = [for (final first in firsts) ?first.valueOrNull];
    if (days.isEmpty || firsts.any((first) => !first.hasValue)) {
      return l10n.export_periodAll;
    }
    final start = days.reduce((a, b) => a.isBefore(b) ? a : b);
    final today = ref.watch(todayProvider);
    final (from, to) = start.year == today.year
        ? (DateFormat('M/d'), DateFormat('M/d'))
        // 한국어의 yMd는 "2025. 11. 10."이라 "~"로 이으면 읽기 어렵다. 큰 글씨에서 한 줄에
        // 들어가지 않으면 "~" 뒤에서 줄이 바뀐다.
        : l10n.localeName == 'ko'
            ? (DateFormat('y.M.d'), DateFormat('\u200By.M.d'))
            : (
                DateFormat.yMd(l10n.localeName),
                DateFormat.yMd(l10n.localeName),
              );
    return l10n.export_periodAllDates(
      l10n.graph_dates(from.format(start), to.format(today)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(_provider);
    final viewModel = ref.read(_provider.notifier);
    final birds = ref.watch(petListViewModelProvider).valueOrNull;
    final date = DateFormat.yMMMd(l10n.localeName);

    PerchChip chip(String label, bool selected, VoidCallback onTap) =>
        PerchChip(
          label: label,
          selected: selected,
          onSheet: true,
          onTap: _busy ? null : onTap,
        );

    return PerchBottomSheet(
      title: l10n.export_title,
      actions: [
        Builder(
          builder: (button) => PerchButton(
            label: _busy ? l10n.export_creating : l10n.export_create,
            onPressed:
                _busy || !state.canCreate ? null : () => _create(button),
          ),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: AppSpacing.md,
        children: [
          _Choices(
            title: l10n.export_birds,
            chips: [
              for (final bird in birds ?? const <Pet>[])
                chip(
                  bird.name,
                  state.petIds.contains(bird.id),
                  () => viewModel.toggleBird(bird.id),
                ),
            ],
          ),
          if (birds != null && birds.isEmpty)
            Text(
              l10n.records_noBird,
              style: PerchText.bodyS.copyWith(color: AppColors.textPrimary),
            ),
          _Choices(
            title: l10n.export_period,
            chips: [
              for (final (period, label) in [
                (ExportPeriod.all, _allPeriod(l10n, state)),
                (ExportPeriod.last30Days, l10n.export_period30),
                (ExportPeriod.custom, l10n.export_periodCustom),
              ])
                chip(
                  label,
                  state.period == period,
                  () => viewModel.setPeriod(period),
                ),
            ],
          ),
          if (state.period == ExportPeriod.custom)
            Row(
              spacing: AppSpacing.sm,
              children: [
                _DayButton(
                  label: l10n.export_start,
                  value: date.format(state.customStart),
                  onTap: _busy
                      ? null
                      : () => _pickDay(
                            title: l10n.export_start,
                            day: state.customStart,
                            first: DateTime(2000),
                            last: state.customEnd,
                            onPicked: viewModel.setCustomStart,
                          ),
                ),
                _DayButton(
                  label: l10n.export_end,
                  value: date.format(state.customEnd),
                  onTap: _busy
                      ? null
                      : () => _pickDay(
                            title: l10n.export_end,
                            day: state.customEnd,
                            first: state.customStart,
                            last: ref.read(todayProvider),
                            onPicked: viewModel.setCustomEnd,
                          ),
                ),
              ],
            ),
          _Choices(
            title: l10n.export_items,
            chips: [
              for (final (item, label) in [
                (ExportItem.weight, l10n.dayDetail_weight),
                (ExportItem.food, l10n.dayDetail_food),
                (ExportItem.memo, l10n.dayDetail_memo),
                (ExportItem.photo, l10n.export_photo),
              ])
                chip(
                  label,
                  state.items.contains(item),
                  () => viewModel.toggleItem(item),
                ),
            ],
          ),
          _Choices(
            title: l10n.export_format,
            chips: [
              for (final (format, label) in [
                (ExportFormat.xlsx, l10n.export_xlsx),
                (ExportFormat.csv, 'CSV'),
              ])
                chip(
                  label,
                  state.format == format,
                  () => viewModel.setFormat(format),
                ),
            ],
          ),
          Text(
            l10n.export_rowNote,
            style: PerchText.caption.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

class _Choices extends StatelessWidget {
  const _Choices({required this.title, required this.chips});

  final String title;
  final List<Widget> chips;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: AppSpacing.xs,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: PerchText.label.copyWith(color: AppColors.textSecondary),
          ),
        ),
        Wrap(
          spacing: AppSpacing.sm,
          runSpacing: AppSpacing.xs,
          children: chips,
        ),
      ],
    );
  }
}

/// 직접 고른 기간의 하루. 누르면 날짜 휠이 열린다.
class _DayButton extends StatelessWidget {
  const _DayButton({
    required this.label,
    required this.value,
    required this.onTap,
  });

  final String label;
  final String value;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.xs,
          children: [
            Text(
              label,
              style:
                  PerchText.caption.copyWith(color: AppColors.textSecondary),
            ),
            PerchButton.secondary(
              label: value,
              size: PerchButtonSize.small,
              onPressed: onTap,
            ),
          ],
        ),
      ),
    );
  }
}
