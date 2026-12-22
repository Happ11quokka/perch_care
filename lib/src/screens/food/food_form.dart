import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/registered_food.dart';
import '../../theme/colors.dart';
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
    required this.onSave,
  });

  final FoodDraft? initial;

  /// 성분 카드의 제목과 표 아래 안내.
  final String nutrientsTitle;
  final String? nutrientsNote;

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
        // 읽어 온 값이면 그 표기의 방향을 지킨다.
        final read = widget.initial?.nutrients[nutrient];
        _nutrients[nutrient] = NutrientAmount(
          value,
          read == null ? nutrient.usualBound : read.bound,
        );
      }
    });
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
          _columns(
            name: Text(l10n.foodForm_columnNutrient, style: caption),
            label: Text(l10n.foodForm_columnLabel, style: caption),
            perGram: Text(l10n.foodForm_columnPerGram, style: caption),
          ),
          const SizedBox(height: AppSpacing.sm),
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
              wrong: wrong,
              onChanged: (value) => _setNutrient(nutrient, value),
            ),
            perGram: Text(
              amount == null || wrong
                  ? '—'
                  : nutrientPerGram(nutrient, amount),
              style: PerchText.bodyS.copyWith(
                color: amount == null || wrong
                    ? AppColors.textTertiary
                    : AppColors.textPrimary,
              ),
            ),
          ),
        ),
        if (wrong)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.sm),
            child: Text(
              _wrongMessage(l10n, nutrient),
              style: PerchText.caption.copyWith(
                color: AppColors.statusDangerText,
              ),
            ),
          ),
      ],
    );
  }

  /// 성분 · 표기 · 1g당. 디자인의 폭 96 · 126 · 88을 화면에 맞춰 나눈다.
  Widget _columns({
    required Widget name,
    required Widget label,
    required Widget perGram,
  }) {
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

/// 봉지에 적힌 값 하나. 쓰는 동안은 숫자만, 끝나면 `18% 이상`처럼 보인다.
class _LabelValueField extends StatefulWidget {
  const _LabelValueField({
    required this.nutrient,
    required this.amount,
    required this.wrong,
    required this.onChanged,
  });

  final Nutrient nutrient;
  final NutrientAmount? amount;
  final bool wrong;
  final ValueChanged<double?> onChanged;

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
    _focus.addListener(_showForFocus);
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
            vertical: AppSpacing.sm,
          ),
          hintText: l10n.foodForm_example(
            l10n.nutrientLabel(
              widget.nutrient,
              NutrientAmount(
                _examples[widget.nutrient]!,
                widget.nutrient.usualBound,
              ),
            ),
          ),
          hintStyle: PerchText.bodyS.copyWith(color: AppColors.textSecondary),
          hintMaxLines: 1,
          enabledBorder: resting,
          focusedBorder: border(
            widget.wrong ? AppColors.statusDanger : AppColors.textPrimary,
          ),
        ),
      ),
    );
  }
}
