import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:share_plus/share_plus.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/pet.dart';
import '../../models/visit_summary.dart';
import '../../router/hospital_navigation.dart';
import '../../router/navigation_extensions.dart';
import '../../router/route_paths.dart';
import '../../theme/colors.dart';
import '../../theme/large_text.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/export/record_export_view_model.dart';
import '../../view_models/pet/active_pet_view_model.dart';
import '../../view_models/pet/pet_list_view_model.dart';
import '../../view_models/visit_summary/visit_summary_view_model.dart';
import '../../widgets/app_loading.dart';
import '../../widgets/perch/perch.dart';
import '../../widgets/record_chart.dart';
import '../export/record_export_sheet.dart';
import '../hospital/hospital_parts.dart';

/// 병원 방문 요약 (Figma R5). 오늘 기록이 없어도 열린다. `openVisitSummary`로 연다.
class VisitSummaryScreen extends ConsumerStatefulWidget {
  const VisitSummaryScreen({super.key, this.petId});

  /// null이면 활성 새로 열고, 여러 마리면 고를 수 있다.
  final String? petId;

  @override
  ConsumerState<VisitSummaryScreen> createState() => _VisitSummaryScreenState();
}

class _VisitSummaryScreenState extends ConsumerState<VisitSummaryScreen> {
  String? _pickedPetId;
  bool _sharing = false;

  Future<void> _share(BuildContext button, String petId) async {
    final l10n = AppLocalizations.of(context);
    final viewModel = ref.read(visitSummaryViewModelProvider(petId).notifier);
    final name =
        ref.read(visitSummaryViewModelProvider(petId)).requireValue.summary.birdName;
    // iPad의 공유 창은 버튼에 붙는다.
    final box = button.findRenderObject() as RenderBox?;
    final origin =
        box == null ? null : box.localToGlobal(Offset.zero) & box.size;

    setState(() => _sharing = true);
    try {
      final url = await viewModel.createLink();
      if (!mounted) return;
      await Share.share(
        '${l10n.visitSummary_shareText(name)}\n$url',
        sharePositionOrigin: origin,
      );
    } catch (e) {
      if (kDebugMode) debugPrint('[VisitSummary] share failed: $e');
      if (mounted) PerchToast.show(context, l10n.report_shareFailed);
    } finally {
      if (mounted) setState(() => _sharing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final active = ref.watch(activePetViewModelProvider);
    final petId = _pickedPetId ?? widget.petId ?? active.valueOrNull?.id;
    final birds = widget.petId == null
        ? ref.watch(petListViewModelProvider).valueOrNull ?? const <Pet>[]
        : const <Pet>[];

    final state =
        petId == null ? null : ref.watch(visitSummaryViewModelProvider(petId));

    final shareNotice = Text(
      l10n.visitSummary_shareNotice,
      style: PerchText.caption.copyWith(color: AppColors.textSecondary),
    );
    // 글자가 크면 안내 글이 요약의 자리를 다 차지해, 요약의 끝에서 함께 넘긴다.
    final noticeInSummary = usesTightText(context);

    final Widget body;
    if (petId == null) {
      body = active.isLoading
          ? AppLoading.fullPage()
          : _Message(
              active.hasError ? l10n.error_loadPet : l10n.records_noBird,
              onRetry: active.hasError
                  ? () => ref.invalidate(activePetViewModelProvider)
                  : null,
            );
    } else {
      body = state!.when(
        // 다시 받지 못해도 보여 주던 요약은 남긴다.
        skipLoadingOnReload: true,
        skipError: true,
        loading: AppLoading.fullPage,
        error: (_, _) => _Message(
          l10n.visitSummary_loadFailed,
          onRetry: () => ref.invalidate(visitSummaryViewModelProvider(petId)),
        ),
        data: (data) => _Summary(
          data,
          notice: noticeInSummary ? shareNotice : null,
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Header(petId: petId),
            if (birds.length > 1)
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
                child: Row(
                  spacing: 6,
                  children: [
                    for (final bird in birds)
                      BirdChip(
                        name: bird.name,
                        selected: bird.id == petId,
                        onTap: _sharing
                            ? null
                            : () => setState(() => _pickedPetId = bird.id),
                      ),
                  ],
                ),
              ),
            Expanded(child: body),
            // 무엇이 얼마나 보이는지 읽고 나서 누르도록 버튼 바로 위에 둔다.
            if (petId != null && state!.hasValue)
              Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.md,
                  AppSpacing.lg,
                  AppSpacing.md,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.md,
                  children: [
                    if (!noticeInSummary) shareNotice,
                    Builder(
                      builder: (button) => PerchButton(
                        label: l10n.report_vetShareButton,
                        icon: const PerchIcon(
                          PerchIconData.share,
                          color: AppColors.onBrandPrimary,
                        ),
                        onPressed:
                            _sharing ? null : () => _share(button, petId),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.petId});

  /// 내려받을 새. 아직 모르면 null.
  final String? petId;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Row(
        children: [
          const SizedBox(width: AppSpacing.xs),
          IconButton(
            tooltip: l10n.a11y_goBack,
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            onPressed: () => context.popOrGo(RoutePaths.records),
            icon: const PerchIcon(PerchIconData.back),
          ),
          Expanded(
            child: PerchBarTitle(l10n.report_vetSummary),
          ),
          IconButton(
            tooltip: l10n.export_title,
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
            onPressed: petId == null
                ? null
                : () => showRecordExportSheet(
                      context,
                      petId: petId,
                      period: ExportPeriod.last30Days,
                    ),
            icon: const PerchIcon(PerchIconData.download),
          ),
          const SizedBox(width: AppSpacing.xs),
        ],
      ),
    );
  }
}

class _Message extends StatelessWidget {
  const _Message(this.text, {this.onRetry});

  final String text;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          spacing: AppSpacing.lg,
          children: [
            Text(
              text,
              textAlign: TextAlign.center,
              style: PerchText.body.copyWith(color: AppColors.textPrimary),
            ),
            if (onRetry != null)
              IntrinsicWidth(
                child: PerchButton.secondary(
                  label: AppLocalizations.of(context).hc_retry,
                  size: PerchButtonSize.medium,
                  onPressed: onRetry,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

final _titleStyle = PerchText.titleS.copyWith(color: AppColors.textPrimary);
final _labelStyle = PerchText.label.copyWith(color: AppColors.textPrimary);
final _bodyStyle = PerchText.bodyS.copyWith(color: AppColors.textPrimary);
final _quietStyle = PerchText.caption.copyWith(color: AppColors.textSecondary);

String _shortDate(DateTime d) => '${d.month}/${d.day}';

class _Summary extends StatelessWidget {
  const _Summary(this.data, {this.notice});

  final VisitSummaryState data;

  /// 맨 끝에 두는 공유 안내.
  final Widget? notice;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final (:summary, :unsent) = data;
    return ListView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.lg,
      ),
      children: [
        PerchCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.xs,
            children: [
              Text(summary.birdName, style: _titleStyle),
              Text(summary.birdFacts.join(' · '), style: _quietStyle),
              Text(
                l10n.visitSummary_period(
                  DateFormat.MMMd(l10n.localeName).format(summary.end),
                ),
                style: _quietStyle,
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        PerchCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.md,
            children: [
              if (summary.weights.isEmpty) ...[
                Text(l10n.visitSummary_weightTitle, style: _labelStyle),
                Text(l10n.visitSummary_weightNone, style: _bodyStyle),
              ] else
                ..._weights(l10n, summary),
              if (unsent > 0)
                Text(l10n.visitSummary_unsent(unsent), style: _quietStyle),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        _RecordCard(
          title: l10n.visitSummary_photosTitle,
          note: summary.photoChecks.isEmpty
              ? null
              : '${l10n.photo_disclaimer} ${l10n.visitSummary_photosNote}',
          empty: l10n.visitSummary_photosNone,
          entries: [
            for (final check in summary.photoChecks)
              (check.date, [check.target, ...check.lines]),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        _RecordCard(
          title: l10n.visitSummary_memosTitle,
          count: summary.memos.isEmpty
              ? null
              : l10n.visitSummary_memosCount(summary.memos.length),
          empty: l10n.visitSummary_memosNone,
          entries: [
            for (final memo in summary.memos)
              (
                memo.date,
                [
                  if (memo.mood case final mood?) l10n.visitSummary_mood(mood),
                  ?memo.memo,
                ],
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.lg),
        HospitalLinkRow(
          label: l10n.hospital_find,
          onTap: () => openHospitalSearch(context),
        ),
        if (notice case final notice?) ...[
          const SizedBox(height: AppSpacing.lg),
          notice,
        ],
      ],
    );
  }

  List<Widget> _weights(AppLocalizations l10n, VisitSummary summary) {
    final days = summary.weights;
    final values = [for (final d in days) d.weight]..sort();
    final first = days.first;
    final last = days.last;
    String grams(double weight) => weight.toStringAsFixed(1);
    // 화면에 보이는 0.1g 단위로 빼야 숫자가 어긋나지 않는다.
    final tenths = (last.weight * 10).round() - (first.weight * 10).round();
    final sign = switch (tenths.sign) { 1 => '+', -1 => '−', _ => '' };

    return [
      // 큰 글씨나 좁은 화면에서는 두 줄로 나뉜다.
      Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: AppSpacing.md,
        runSpacing: AppSpacing.xs,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: AppSpacing.xs,
            children: [
              Text(l10n.visitSummary_weightTitle, style: _labelStyle),
              Text(
                l10n.visitSummary_weightRange(
                  grams(values.first),
                  grams(values.last),
                ),
                style: _quietStyle,
              ),
            ],
          ),
          Wrap(
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: AppSpacing.xs,
            children: [
              Text(
                '${grams(last.weight)}g',
                style: PerchText.titleM.copyWith(color: AppColors.textPrimary),
              ),
              if (days.length > 1)
                Text(
                  l10n.visitSummary_weightChange(
                    _shortDate(first.date),
                    '$sign${(tenths.abs() / 10).toStringAsFixed(1)}',
                  ),
                  style: _quietStyle,
                ),
            ],
          ),
        ],
      ),
      RecordChart(
        days: {for (final d in days) d.date: d.weight},
        start: summary.start,
        end: summary.end,
        selected: days.last.date,
        unit: (weight) => '${weight.toStringAsFixed(1)}g',
        drawLine: days.length >= 3,
        // 공유 링크의 그래프와 같다. 잰 날은 점으로 보인다.
        joinWithin: summary.end.difference(summary.start).inDays + 1,
      ),
      RecordedDaysText(
        days: days.length,
        sentence: l10n.visitSummary_weightDays,
      ),
      if (days.any((d) => d.measurementCount > 1))
        Text(l10n.visitSummary_dailyRule, style: _quietStyle),
    ];
  }
}

/// 날짜와 글이 줄줄이 있는 카드 (사진, 메모).
class _RecordCard extends StatelessWidget {
  const _RecordCard({
    required this.title,
    required this.empty,
    required this.entries,
    this.count,
    this.note,
  });

  final String title;
  final String empty;
  final List<(DateTime, List<String>)> entries;
  final String? count;
  final String? note;

  @override
  Widget build(BuildContext context) {
    return PerchCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [
          Row(
            children: [
              Expanded(child: Text(title, style: _quietStyle)),
              if (count case final count?) Text(count, style: _quietStyle),
            ],
          ),
          if (entries.isEmpty) Text(empty, style: _bodyStyle),
          for (final (i, (date, lines)) in entries.indexed) ...[
            if (i > 0)
              const Divider(
                height: 1,
                thickness: 1,
                color: AppColors.surfaceDivider,
              ),
            MergeSemantics(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                spacing: AppSpacing.md,
                children: [
                  Text(_shortDate(date), style: _quietStyle),
                  Expanded(child: Text(lines.join('\n'), style: _bodyStyle)),
                ],
              ),
            ),
          ],
          if (note case final note?) Text(note, style: _quietStyle),
        ],
      ),
    );
  }
}
