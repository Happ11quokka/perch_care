import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/health_state.dart';
import '../../models/pet.dart';
import '../../models/registered_food.dart';
import '../../models/weight_history.dart';
import '../../providers/today_provider.dart';
import '../../router/bird_navigation.dart';
import '../../router/chat_navigation.dart';
import '../../router/route_names.dart';
import '../../router/visit_summary_navigation.dart';
import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/large_text.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../utils/korean_particle.dart';
import '../../view_models/angbaksa/bird_today_view_model.dart';
import '../../view_models/food/registered_foods_view_model.dart';
import '../../view_models/health_check/bird_photo_checks_view_model.dart';
import '../../view_models/pet/bird_profile_view_model.dart';
import '../../view_models/pet/bird_registration_view_model.dart';
import '../../view_models/pet/breed_name.dart';
import '../../view_models/pet/pet_list_view_model.dart';
import '../../widgets/app_loading.dart';
import '../../widgets/perch/perch.dart';
import '../food/nutrient_text.dart';
import '../hospital/emergency_sheet.dart';
import '../pet/registration/birth_answers.dart';
import '../profile/bird_age_text.dart';
import '../records/body_shape_panel.dart';
import '../settings/settings_page.dart';
import 'bird_avatar.dart';
import 'bird_page.dart';
import 'care_sheet.dart';
import 'photo_check_details.dart';
import 'recent_weight_chart.dart';

/// 새 프로필 (Figma B1). `openBirdProfile`로 연다.
///
/// [petId]의 새만 보여 주고, 앱이 보고 있는 새는 바꾸지 않는다.
class BirdProfileScreen extends ConsumerStatefulWidget {
  const BirdProfileScreen({super.key, required this.petId});

  final String petId;

  @override
  ConsumerState<BirdProfileScreen> createState() => _BirdProfileScreenState();
}

class _BirdProfileScreenState extends ConsumerState<BirdProfileScreen> {
  /// 지우는 중인 새. 목록에서 먼저 빠져도 화면이 바뀔 때까지 그대로 보여 준다.
  Pet? _deleting;

  Future<void> _openMenu(Pet bird) async {
    final choice = await showPerchBottomSheet<VoidCallback>(
      context,
      builder: (sheet) {
        final l10n = AppLocalizations.of(sheet);
        return PerchBottomSheet(
          title: bird.name,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: AppSpacing.sm,
            children: [
              PerchButton.secondary(
                label: l10n.birdProfile_edit,
                onPressed: () => Navigator.of(
                  sheet,
                ).pop(() => unawaited(openBirdEdit(context, bird.id))),
              ),
              PerchButton.secondary(
                label: l10n.birdProfile_delete,
                destructive: true,
                onPressed: () =>
                    Navigator.of(sheet).pop(() => unawaited(_delete(bird))),
              ),
              PerchButton.text(
                label: l10n.common_cancel,
                onPressed: () => Navigator.of(sheet).pop(),
              ),
            ],
          ),
        );
      },
    );
    if (mounted) choice?.call();
  }

  Future<void> _delete(Pet bird) async {
    final l10n = AppLocalizations.of(context);
    final name = _withObjectParticle(l10n, bird.name);
    final confirmed = await showPerchConfirmDialog(
      context,
      title: l10n.birdDelete_title(name),
      message: [
        l10n.birdDelete_message,
        l10n.birdDelete_streak,
        l10n.birdDelete_kept,
      ].join('\n\n'),
      confirmLabel: l10n.common_delete,
    );
    if (!confirmed || !mounted) return;
    setState(() => _deleting = bird);
    try {
      await ref.read(birdProfileViewModelProvider(bird.id).notifier).delete();
      if (!mounted) return;
      PerchToast.show(context, l10n.birdDelete_done(name));
      context.goNamed(RouteNames.records);
    } catch (_) {
      if (!mounted) return;
      setState(() => _deleting = null);
      PerchToast.show(
        context,
        l10n.birdDelete_failed,
        duration: AppDurations.snackBarDisplay,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final birds = ref.watch(petListViewModelProvider);
    final bird =
        _deleting ??
        birds.valueOrNull?.where((b) => b.id == widget.petId).firstOrNull;
    final busy = _deleting != null;

    return BirdPage(
      title: bird?.name ?? '',
      canLeave: !busy,
      trailing: bird == null
          ? null
          : IconButton(
              tooltip: l10n.birdProfile_more,
              constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
              onPressed: busy ? null : () => _openMenu(bird),
              icon: const PerchIcon(PerchIconData.more),
            ),
      child: busy || (bird == null && birds.isLoading)
          ? AppLoading.fullPage()
          : bird == null
          ? SettingsLoadFailed(
              message: birds.hasError
                  ? l10n.birdProfile_loadFailed
                  : l10n.birdProfile_noBird,
              onRetry: () => ref.invalidate(petListViewModelProvider),
            )
          : _Profile(
              bird: bird,
              sharesFoods: (birds.valueOrNull?.length ?? 0) > 1,
            ),
    );
  }
}

String _withObjectParticle(AppLocalizations l10n, String name) =>
    l10n.localeName == 'ko' ? withParticle(name, '을', '를') : name;

class _Profile extends ConsumerWidget {
  const _Profile({required this.bird, required this.sharesFoods});

  final Pet bird;
  final bool sharesFoods;

  Future<void> _deleteFood(
    BuildContext context,
    WidgetRef ref,
    RegisteredFood food,
  ) async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showPerchConfirmDialog(
      context,
      title: l10n.foodDelete_title(_withObjectParticle(l10n, food.name)),
      message: l10n.foodDelete_message,
      confirmLabel: l10n.common_delete,
    );
    if (!confirmed || !context.mounted) return;
    try {
      await ref.read(registeredFoodsViewModelProvider.notifier).delete(food.id);
      if (context.mounted) PerchToast.show(context, l10n.foodDelete_done);
    } catch (_) {
      if (!context.mounted) return;
      PerchToast.show(
        context,
        l10n.foodDelete_failed,
        duration: AppDurations.snackBarDisplay,
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final records = ref.watch(birdTodayViewModelProvider(bird.id)).valueOrNull;
    final weights = records?.weights ?? const WeightHistory();
    final foods = ref.watch(registeredFoodsViewModelProvider).valueOrNull;
    final adopted = bird.adoptionDate;

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.md,
        AppSpacing.lg,
        AppSpacing.huge,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xl,
        children: [
          _Head(bird, stage: records?.health?.growthStage),
          if (records != null)
            PerchCard(
              child: BodyShapePanel(
                pet: bird,
                weights: weights,
                health: records.health,
                todayMood: ref
                    .watch(birdMoodTodayProvider(bird.id))
                    .valueOrNull,
              ),
            ),
          BirdSection(
            title: l10n.birdProfile_records,
            rows: [
              if (records != null) ...[
                _Weight(petId: bird.id, weights: weights),
                _MonthDays(weights),
              ],
              _PhotoRow(bird.id),
              BirdLinkRow(
                label: l10n.report_vetSummary,
                onTap: () => openVisitSummary(context, petId: bird.id),
              ),
              BirdLinkRow(
                label: l10n.birdProfile_ask(bird.name),
                leading: const _AngbaksaFace(),
                onTap: () => openChat(context, birdIds: [bird.id]),
              ),
            ],
          ),
          if (foods != null && foods.isNotEmpty)
            BirdSection(
              title: l10n.birdProfile_foods,
              note: sharesFoods ? l10n.birdProfile_foodsShared : null,
              rows: [
                for (final food in foods)
                  _FoodRow(
                    food,
                    key: ValueKey(food.id),
                    onDelete: () => _deleteFood(context, ref, food),
                  ),
              ],
            ),
          BirdSection(
            title: l10n.birdProfile_info,
            rows: [
              _InfoRow(
                l10n.birdRegister_birthLabel,
                birthText(l10n, bird.birth) ??
                    birdAgeText(l10n, bird.birth, ref.watch(todayProvider)) ??
                    l10n.birdEdit_unknown,
              ),
              _InfoRow(
                l10n.birdRegister_adoptionTitle,
                adopted == null
                    ? l10n.birdRegister_adoptionNone
                    : DateFormat.yMMMMd(l10n.localeName).format(adopted),
              ),
              _CareRow(petId: bird.id, health: records?.health),
            ],
          ),
          PerchButton.secondary(
            label: l10n.birdProfile_edit,
            onPressed: () => openBirdEdit(context, bird.id),
          ),
        ],
      ),
    );
  }
}

/// 사진, 이름, 종 · 나이 · 성장 단계, 성별.
class _Head extends ConsumerWidget {
  const _Head(this.bird, {this.stage});

  final Pet bird;

  /// 이유 표시까지 넣은 단계. 모르면 나이로 정한 단계를 쓴다.
  final String? stage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final facts = [
      switch (BirdInfo.of(bird).species) {
        KnownBreed() => ref.watchBreedName(bird),
        TypedSpecies(:final name) => name,
        UnknownSpecies() => null,
      },
      birdAgeText(l10n, bird.birth, ref.watch(todayProvider)),
      switch (l10n.birdProfile_stage(stage ?? bird.currentGrowthStage ?? '')) {
        '' => null,
        final stage => stage,
      },
    ].nonNulls;
    return Row(
      spacing: AppSpacing.lg,
      children: [
        BirdAvatar(bird: bird),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                bird.name,
                style: PerchText.titleL.copyWith(color: AppColors.textPrimary),
              ),
              if (facts.isNotEmpty)
                Text(
                  facts.join(' · '),
                  style: PerchText.bodyS.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              Text(
                switch (bird.gender) {
                  'male' => l10n.pet_genderMale,
                  'female' => l10n.pet_genderFemale,
                  _ => l10n.birdProfile_genderUnknown,
                },
                style: PerchText.caption.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// 가장 최근 체중과 최근 7일의 변화. 좋고 나쁨은 말하지 않는다.
class _Weight extends ConsumerWidget {
  const _Weight({required this.petId, required this.weights});

  final String petId;
  final WeightHistory weights;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final today = ref.watch(todayProvider);
    final latest = weights.latest;
    final week = [
      for (var ago = 7; ago >= 0; ago--)
        if (weights.on(DateTime(today.year, today.month, today.day - ago))
            case final record?)
          (day: 7 - ago, weight: record.weight),
    ];
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          if (latest == null)
            Text(
              l10n.records_weightNone,
              style: PerchText.body.copyWith(color: AppColors.textPrimary),
            )
          else
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: AppSpacing.sm,
              children: [
                Text(
                  '${latest.weight.toStringAsFixed(1)}g',
                  style: PerchText.titleL.copyWith(
                    color: AppColors.textPrimary,
                  ),
                ),
                Text(
                  week.length > 1
                      ? _change(l10n, week.first.weight, week.last.weight)
                      : DateFormat.MMMd(l10n.localeName).format(latest.date),
                  style: PerchText.bodyS.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          if (week.length > 1) RecentWeightChart(week),
          Center(
            child: InlineAction(
              label: l10n.birdProfile_openRecords,
              showChevron: true,
              onTap: () => openBirdRecords(context, petId),
            ),
          ),
        ],
      ),
    );
  }

  /// 화면에 보이는 0.1g 단위로 빼야 숫자가 어긋나지 않는다.
  static String _change(AppLocalizations l10n, double from, double to) {
    final tenths = (to * 10).round() - (from * 10).round();
    if (tenths == 0) return l10n.birdProfile_weekSame;
    final sign = tenths > 0 ? '+' : '−';
    return l10n.birdProfile_weekChange(
      '$sign${(tenths.abs() / 10).toStringAsFixed(1)}',
    );
  }
}

/// 이번 달에 이 새의 체중을 잰 날 수.
///
/// 연속 기록은 새마다가 아니라 보호자의 것이라 여기 두지 않는다.
class _MonthDays extends ConsumerWidget {
  const _MonthDays(this.weights);

  final WeightHistory weights;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final days = {
      for (final record in weights.records)
        if (record.date.year == today.year && record.date.month == today.month)
          record.date.day,
    };
    return _TextRow(
      AppLocalizations.of(context).birdProfile_monthDays(days.length),
      quiet: true,
    );
  }
}

/// 최근 사진 결과 하나와 지난 결과로 가는 길.
class _PhotoRow extends ConsumerWidget {
  const _PhotoRow(this.petId);

  final String petId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final checks = ref.watch(birdPhotoChecksViewModelProvider(petId));
    final latest = checks.valueOrNull?.firstOrNull;
    if (latest == null) {
      // 못 받았으면 없다고 말하지 않는다. 목록 화면에서 다시 받을 수 있다.
      return checks.hasError
          ? BirdLinkRow(
              label: l10n.birdPhotos_title,
              onTap: () => openBirdPhotos(context, petId),
            )
          : _TextRow(
              l10n.birdProfile_photo,
              note: checks.hasValue ? l10n.birdProfile_photoNone : null,
            );
    }
    return ExpandableRow(
      title: l10n.birdProfile_photo,
      subtitle: photoCheckSummary(l10n, latest, ref.watch(todayProvider)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PhotoCheckDetails(
            record: latest,
            onAsk: () => openChatWithPhoto(
              context,
              birdId: petId,
              record: latest,
            ),
          ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            spacing: AppSpacing.lg,
            children: [
              InlineAction(
                label: l10n.birdProfile_photoAll,
                onTap: () => openBirdPhotos(context, petId, checkId: latest.id),
              ),
              const EmergencyButton(),
            ],
          ),
        ],
      ),
    );
  }
}

class _FoodRow extends StatelessWidget {
  const _FoodRow(this.food, {super.key, required this.onDelete});

  final RegisteredFood food;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final protein = food.nutrients[Nutrient.protein];
    return ExpandableRow(
      title: food.name,
      subtitle: protein == null
          ? l10n.foodKind(food.kind)
          : l10n.birdProfile_perGram(
              l10n.nutrient(Nutrient.protein),
              nutrientPerGram(Nutrient.protein, protein),
            ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.xs,
        children: [
          switch (food.nutrients.entries.toList()) {
            [] => Text(
              l10n.birdProfile_noNutrients,
              style: PerchText.bodyS.copyWith(color: AppColors.textSecondary),
            ),
            [final only] => Text(
              _nutrientLine(l10n, only),
              style: PerchText.bodyS.copyWith(color: AppColors.textPrimary),
            ),
            final many => _NutrientTable(many),
          },
          Align(
            alignment: Alignment.centerRight,
            child: InlineAction(
              label: l10n.common_delete,
              destructive: true,
              onTap: onDelete,
            ),
          ),
        ],
      ),
    );
  }
}

typedef _Amount = MapEntry<Nutrient, NutrientAmount>;

/// 성분 하나를 한 줄로: `조단백질 18% 이상 · 1g당 0.18g`.
String _nutrientLine(AppLocalizations l10n, _Amount amount) =>
    l10n.birdProfile_nutrientLine(
      l10n.nutrient(amount.key),
      l10n.nutrientLabel(amount.key, amount.value),
      nutrientPerGram(amount.key, amount.value),
    );

/// 성분 · 표기 · 1g당 (Figma "B1 · 사료 행 · 소형 펠릿"). 세 칸에 들어가지 않는 큰
/// 글씨에서는 성분마다 쌓는다. 화면 읽기는 성분마다 한 줄로 읽는다.
class _NutrientTable extends StatelessWidget {
  const _NutrientTable(this.amounts);

  final List<_Amount> amounts;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final stacked = usesTightText(context);
    final quiet = PerchText.caption.copyWith(color: AppColors.textSecondary);
    final perGramHead = Text(l10n.foodForm_columnPerGram, style: quiet);

    Widget row(_Amount amount) {
      final name = Text(
        l10n.nutrient(amount.key),
        style: PerchText.caption.copyWith(color: AppColors.textPrimary),
      );
      final label = Text(
        l10n.nutrientLabel(amount.key, amount.value),
        style: quiet,
      );
      final perGram = Text(
        nutrientPerGram(amount.key, amount.value),
        style: PerchText.label.copyWith(color: AppColors.textPrimary),
      );
      return stacked
          ? Padding(
              padding: const EdgeInsets.only(bottom: AppSpacing.sm),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  name,
                  label,
                  Wrap(
                    spacing: AppSpacing.sm,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [perGramHead, perGram],
                  ),
                ],
              ),
            )
          : ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 32),
              child: _columns(name, label, perGram),
            );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!stacked) ...[
          ExcludeSemantics(
            child: _columns(
              Text(l10n.foodForm_columnNutrient, style: quiet),
              Text(l10n.foodForm_columnLabel, style: quiet),
              perGramHead,
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          const Divider(
            height: 1,
            thickness: 1,
            color: AppColors.lineDefault,
          ),
        ],
        for (final amount in amounts)
          Semantics(
            container: true,
            label: _nutrientLine(l10n, amount),
            excludeSemantics: true,
            child: row(amount),
          ),
      ],
    );
  }

  static Widget _columns(Widget name, Widget label, Widget perGram) => Row(
    spacing: AppSpacing.sm,
    children: [
      Expanded(flex: 4, child: name),
      Expanded(
        flex: 4,
        child: Align(alignment: Alignment.centerRight, child: label),
      ),
      Expanded(
        flex: 3,
        child: Align(alignment: Alignment.centerRight, child: perGram),
      ),
    ],
  );
}

class _TextRow extends StatelessWidget {
  const _TextRow(this.text, {this.note, this.quiet = false});

  final String text;
  final String? note;

  /// 작은 회색 글씨로 적는다.
  final bool quiet;

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(minHeight: 56),
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
      alignment: Alignment.centerLeft,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            text,
            style: quiet
                ? PerchText.bodyS.copyWith(color: AppColors.textSecondary)
                : PerchText.body.copyWith(color: AppColors.textPrimary),
          ),
          if (note case final note?)
            Text(
              note,
              style: PerchText.caption.copyWith(color: AppColors.textSecondary),
            ),
        ],
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final stacked = usesLargeText(context);
    final name = Text(
      label,
      style: PerchText.bodyS.copyWith(color: AppColors.textSecondary),
    );
    final text = Text(
      value,
      textAlign: stacked ? TextAlign.start : TextAlign.end,
      style: PerchText.bodyS.copyWith(color: AppColors.textPrimary),
    );
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 56),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          child: stacked
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [name, text],
                )
              : Row(
                  spacing: AppSpacing.md,
                  children: [name, Expanded(child: text)],
                ),
        ),
      ),
    );
  }
}

/// 새의 상태와 진료를 표시하는 시트를 연다. 상태를 받지 못했으면 값을 비워 둔다.
class _CareRow extends StatelessWidget {
  const _CareRow({required this.petId, required this.health});

  final String petId;
  final HealthState? health;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final known = health?.isReceived ?? false;
    return BirdLinkRow(
      label: known
          ? '${l10n.care_title} · '
              '${careEndedQuestion(l10n, health) ?? careName(l10n, health!.care?.state)}'
          : l10n.care_title,
      onTap: () => showCareSheet(context, petId),
    );
  }
}

class _AngbaksaFace extends StatelessWidget {
  const _AngbaksaFace();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      alignment: Alignment.center,
      decoration: const BoxDecoration(
        borderRadius: AppRadius.radiusFull,
        gradient: AppColors.brandGradient,
      ),
      child: const PerchIcon(
        PerchIconData.angbaksaFace,
        size: 14,
        color: AppColors.onBrandPrimary,
      ),
    );
  }
}
