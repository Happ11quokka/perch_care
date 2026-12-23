import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/registered_food.dart';
import '../../theme/colors.dart';
import '../../theme/large_text.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/perch/perch.dart';
import 'nutrient_text.dart';

/// 사료 이름, 종류, 성분 8개를 적는 양식 (Figma FD4, FD7의 본문).
///
/// 직접 입력은 비운 채로, 성분표를 읽은 뒤에는 [initial]을 채워서 연다. 저장을 누르면
/// 고친 값을 [onSave]에 준다. 끝날 때까지 다시 누를 수 없다.
class FoodForm extends StatefulWidget {
  const FoodForm({
    super.key,
    this.initial,
    required this.nutrientsTitle,
    this.nutrientsNote,
    this.emptyHint,
    this.notes = const [],
    required this.onSave,
  });

  final FoodDraft? initial;

  /// 성분 카드의 제목과 표 아래 안내.
  final String nutrientsTitle;
  final String? nutrientsNote;

  /// 빈 성분 칸에 보일 글. 없으면 흔한 표기를 예로 보여 준다.
  final String? emptyHint;

  /// 저장 버튼 위의 안내.
  final List<String> notes;

  final Future<void> Function(FoodDraft draft) onSave;

  @override
  State<FoodForm> createState() => _FoodFormState();
}

class _FoodFormState extends State<FoodForm> {
  /// 화면에 보이는 글자 수. 서버는 200자까지 받는다.
  static const int _maxNameLength = 40;

  late final _name = TextEditingController(text: widget.initial?.name);
  late FoodKind _kind = widget.initial?.kind ?? FoodKind.pellet;
  late final Map<Nutrient, NutrientAmount> _nutrients = {
    ...?widget.initial?.nutrients,
  };

  /// 칸마다 이상인지 이하인지. 읽어 온 값은 그 표기를, 나머지는 보통 적는 쪽을 쓴다.
  late final Map<Nutrient, NutrientBound?> _bounds = {
    for (final nutrient in Nutrient.values)
      nutrient: switch (_nutrients[nutrient]) {
        final read? => read.bound,
        null => nutrient.usualBound,
      },
  };

  bool _nameMissing = false;
  bool _saving = false;

  bool _isWrong(Nutrient nutrient) =>
      (_nutrients[nutrient]?.value ?? 0) > nutrient.maxValue;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _setNutrient(Nutrient nutrient, double? value) {
    setState(() {
      if (value == null) {
        _nutrients.remove(nutrient);
      } else {
        _nutrients[nutrient] = NutrientAmount(value, _bounds[nutrient]);
      }
    });
  }

  /// 이상 → 이하 → 표시 없음 순서로 바꾼다.
  void _changeBound(Nutrient nutrient) {
    setState(() {
      _bounds[nutrient] = switch (_bounds[nutrient]) {
        NutrientBound.min => NutrientBound.max,
        NutrientBound.max => null,
        null => NutrientBound.min,
      };
    });
    _setNutrient(nutrient, _nutrients[nutrient]?.value);
  }

  Future<void> _save() async {
    FocusScope.of(context).unfocus();
    final name = _name.text.trim();
    setState(() => _nameMissing = name.isEmpty);
    final wrong = Nutrient.values.where(_isWrong);
    if (name.isEmpty || wrong.isNotEmpty) {
      final l10n = AppLocalizations.of(context);
      PerchToast.show(
        context,
        name.isEmpty
            ? l10n.foodForm_nameRequired
            : _wrongMessage(l10n, wrong.first),
        duration: const Duration(seconds: 3),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.onSave((name: name, kind: _kind, nutrients: {..._nutrients}));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  String _wrongMessage(AppLocalizations l10n, Nutrient nutrient) =>
      nutrient == Nutrient.energy
          ? l10n.foodForm_energyTooBig
          : l10n.foodForm_percentTooBig(l10n.nutrient(nutrient));

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return GestureDetector(
      excludeFromSemantics: true,
      onTap: () => FocusScope.of(context).unfocus(),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.md,
          AppSpacing.lg,
          AppSpacing.xxxl,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.xl,
          children: [
            PerchTextField(
              controller: _name,
              label: l10n.foodForm_name,
              hint: l10n.foodForm_nameHint,
              errorText: _nameMissing ? l10n.foodForm_nameRequired : null,
              maxLength: _maxNameLength,
              onSheet: true,
              textInputAction: TextInputAction.next,
              onChanged: (_) {
                if (_nameMissing) setState(() => _nameMissing = false);
              },
            ),
            Semantics(
              container: true,
              explicitChildNodes: true,
              label: l10n.foodForm_kind,
              child: Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.xs,
                children: [
                  for (final kind in FoodKind.values)
                    PerchChip(
                      label: l10n.foodKind(kind),
                      selected: kind == _kind,
                      onTap: () => setState(() => _kind = kind),
                    ),
                ],
              ),
            ),
            _buildNutrients(l10n),
            if (widget.notes.isNotEmpty)
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: AppSpacing.xs,
                children: [
                  for (final note in widget.notes)
                    Text(
                      note,
                      style: PerchText.caption
                          .copyWith(color: AppColors.textSecondary),
                    ),
                ],
              ),
            PerchButton(
              label: l10n.common_save,
              onPressed: _saving ? null : _save,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNutrients(AppLocalizations l10n) {
    final caption = PerchText.caption.copyWith(color: AppColors.textSecondary);
    return PerchCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              widget.nutrientsTitle,
              style: PerchText.titleS.copyWith(color: AppColors.textPrimary),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          if (!usesTightText(context)) ...[
            _columns(
              name: Text(l10n.foodForm_columnNutrient, style: caption),
              label: Text(l10n.foodForm_columnLabel, style: caption),
              perGram: Text(l10n.foodForm_columnPerGram, style: caption),
            ),
            const SizedBox(height: AppSpacing.sm),
          ],
          const Divider(height: 1, color: AppColors.surfaceDivider),
          const SizedBox(height: AppSpacing.xs),
          for (final nutrient in Nutrient.values) _buildRow(l10n, nutrient),
          if (widget.nutrientsNote case final note?) ...[
            const SizedBox(height: AppSpacing.sm),
            Text(note, style: caption),
          ],
        ],
      ),
    );
  }

  Widget _buildRow(AppLocalizations l10n, Nutrient nutrient) {
    final amount = _nutrients[nutrient];
    final wrong = _isWrong(nutrient);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: _columns(
            name: ExcludeSemantics(
              child: Text(
                l10n.nutrient(nutrient),
                style: PerchText.bodyS.copyWith(color: AppColors.textPrimary),
              ),
            ),
            label: _LabelValueField(
              nutrient: nutrient,
              amount: amount,
              bound: _bounds[nutrient],
              wrong: wrong,
              emptyHint: widget.emptyHint,
              onChanged: (value) => _setNutrient(nutrient, value),
              onChangeBound: () => _changeBound(nutrient),
            ),
            perGram: Text(
              amount == null || wrong
                  ? '—'
                  : nutrientPerGram(nutrient, amount),
              style: PerchText.bodyS.copyWith(
                color: amount == null || wrong
                    ? AppColors.textSecondary
                    : AppColors.textPrimary,
              ),
            ),
          ),
        ),
        if (wrong)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Semantics(
              liveRegion: true,
              child: Text(
                _wrongMessage(l10n, nutrient),
                style: PerchText.caption.copyWith(
                  color: AppColors.statusDangerText,
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// 성분 · 표기 · 1g당. 디자인의 폭 96 · 126 · 88을 화면에 맞춰 나눈다.
  /// 큰 글씨에서는 세 칸에 들어가지 않아 위아래로 쌓는다.
  Widget _columns({
    required Widget name,
    required Widget label,
    required Widget perGram,
  }) {
    if (usesTightText(context)) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: AppSpacing.xs,
          children: [
            name,
            label,
            Wrap(
              spacing: AppSpacing.sm,
              children: [
                Text(
                  AppLocalizations.of(context).foodForm_columnPerGram,
                  style: PerchText.bodyS
                      .copyWith(color: AppColors.textSecondary),
                ),
                perGram,
              ],
            ),
          ],
        ),
      );
    }
    return Row(
      spacing: AppSpacing.sm,
      children: [
        Expanded(flex: 96, child: name),
        Expanded(flex: 126, child: label),
        Expanded(
          flex: 88,
          child: Align(alignment: AlignmentDirectional.centerEnd, child: perGram),
        ),
      ],
    );
  }
}

/// 봉지에 적힌 값 하나. 쓰는 동안은 숫자와 이상·이하 버튼, 끝나면 `18% 이상`처럼 보인다.
class _LabelValueField extends StatefulWidget {
  const _LabelValueField({
    required this.nutrient,
    required this.amount,
    required this.bound,
    required this.wrong,
    required this.emptyHint,
    required this.onChanged,
    required this.onChangeBound,
  });

  final Nutrient nutrient;
  final NutrientAmount? amount;
  final NutrientBound? bound;
  final bool wrong;
  final String? emptyHint;
  final ValueChanged<double?> onChanged;
  final VoidCallback onChangeBound;

  @override
  State<_LabelValueField> createState() => _LabelValueFieldState();
}

class _LabelValueFieldState extends State<_LabelValueField> {
  final _text = TextEditingController();
  final _focus = FocusNode();

  /// 자리 표시로 보여 줄 흔한 표기 (Figma FD7).
  static const Map<Nutrient, double> _examples = {
    Nutrient.protein: 18,
    Nutrient.fat: 6,
    Nutrient.fiber: 4,
    Nutrient.ash: 7,
    Nutrient.calcium: 0.8,
    Nutrient.phosphorus: 0.6,
    Nutrient.moisture: 10,
    Nutrient.energy: 3.5,
  };

  @override
  void initState() {
    super.initState();
    _focus.addListener(_onFocusChange);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_focus.hasFocus) _showForFocus();
  }

  @override
  void didUpdateWidget(_LabelValueField oldWidget) {
    super.didUpdateWidget(oldWidget);
    // 칸을 떠난 뒤에 값이 도착해도 비어 보이지 않게 한다.
    if (!_focus.hasFocus) _showForFocus();
  }

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _onFocusChange() {
    _showForFocus();
    setState(() {}); // 이상·이하 버튼은 쓰는 동안만 보인다.
  }

  void _showForFocus() {
    final amount = widget.amount;
    _text.text = amount == null
        ? ''
        : _focus.hasFocus
            ? trimmedNumber(amount.value, 3)
            : AppLocalizations.of(context)
                .nutrientLabel(widget.nutrient, amount);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    OutlineInputBorder border(Color color) => OutlineInputBorder(
          borderRadius: AppRadius.radiusSm,
          borderSide: BorderSide(color: color),
        );
    final resting = border(
      widget.wrong ? AppColors.statusDanger : AppColors.surfaceSunken,
    );
    return Semantics(
      label: l10n.nutrient(widget.nutrient),
      child: TextField(
        controller: _text,
        focusNode: _focus,
        keyboardType: const TextInputType.numberWithOptions(decimal: true),
        textInputAction: TextInputAction.next,
        inputFormatters: [
          FilteringTextInputFormatter.allow(RegExp(r'^\d{0,4}([.,]\d{0,3})?')),
        ],
        onChanged: (text) =>
            widget.onChanged(double.tryParse(text.replaceAll(',', '.'))),
        cursorColor: AppColors.textPrimary,
        style: PerchText.bodyS.copyWith(color: AppColors.textPrimary),
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: AppColors.surfaceSunken,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 10,
            vertical: 11.5,
          ),
          // 쓰는 동안은 이상·이하 버튼이 자리를 차지해 숫자만 보여 준다.
          hintText: _focus.hasFocus
              ? trimmedNumber(_examples[widget.nutrient]!, 3)
              : widget.emptyHint ??
                  l10n.foodForm_example(
                l10n.nutrientLabel(
                  widget.nutrient,
                  NutrientAmount(
                    _examples[widget.nutrient]!,
                    widget.nutrient.usualBound,
                  ),
                ),
              ),
          hintStyle: PerchText.bodyS.copyWith(color: AppColors.textSecondary),
          hintMaxLines: 2,
          suffixIconConstraints:
              const BoxConstraints(minWidth: 44, minHeight: 44),
          suffixIcon: _focus.hasFocus ? _buildBound(l10n) : null,
          enabledBorder: resting,
          focusedBorder: border(
            widget.wrong ? AppColors.statusDanger : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildBound(AppLocalizations l10n) {
    final text = switch (widget.bound) {
      NutrientBound.min => l10n.foodForm_boundMin,
      NutrientBound.max => l10n.foodForm_boundMax,
      null => l10n.foodForm_boundNone,
    };
    return Semantics(
      button: true,
      label: l10n.foodForm_changeBound,
      value: text,
      excludeSemantics: true,
      onTap: widget.onChangeBound,
      child: InkWell(
        // 누르는 동안 칸이 초점을 잃으면 버튼이 사라진다.
        canRequestFocus: false,
        borderRadius: AppRadius.radiusSm,
        onTap: widget.onChangeBound,
        child: Center(
          widthFactor: 1,
          heightFactor: 1,
          child: Text(
            text,
            style: PerchText.label.copyWith(
              color: AppColors.textPrimary,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
      ),
    );
  }
}
