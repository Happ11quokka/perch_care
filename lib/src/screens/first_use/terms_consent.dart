import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../data/terms_content.dart';
import '../../models/first_use.dart';
import '../../router/route_names.dart';
import '../../theme/colors.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/perch/perch.dart';

/// 약관 동의 시트를 띄운다 (Figma O4). 동의하지 않고 닫으면 null.
Future<TermsConsent?> showTermsConsentSheet(BuildContext context) {
  return showPerchBottomSheet<TermsConsent>(
    context,
    builder: (sheetContext) => TermsConsentSheet(
      onAgreed: (consent) => Navigator.pop(sheetContext, consent),
    ),
  );
}

/// 동의 시트의 항목. 나이 확인은 디자인에 없고, 읽을 글도 없다.
enum _Consent {
  age(null),
  terms(TermsType.termsOfService),
  privacy(TermsType.privacyPolicy),
  marketing(TermsType.marketing);

  const _Consent(this.document);

  final TermsType? document;
}

/// 약관 동의 시트의 내용. 필수 항목을 모두 골라야 [onAgreed]를 부를 수 있다.
class TermsConsentSheet extends StatefulWidget {
  const TermsConsentSheet({
    super.key,
    required this.onAgreed,
    this.changed = false,
  });

  /// 약관이 바뀌어 다시 묻는지. 필수 항목만 묻고 소식 수신은 지금 설정을 둔다.
  final bool changed;

  /// null이면 저장하는 중이라 누를 수 없다.
  final ValueChanged<TermsConsent>? onAgreed;

  @override
  State<TermsConsentSheet> createState() => _TermsConsentSheetState();
}

class _TermsConsentSheetState extends State<TermsConsentSheet> {
  static const _required = {_Consent.age, _Consent.terms, _Consent.privacy};

  final _agreed = <_Consent>{};

  Set<_Consent> get _items =>
      widget.changed ? _required : _Consent.values.toSet();

  bool get _allAgreed => _agreed.length == _items.length;

  void _toggleAll() => setState(
        () => _allAgreed ? _agreed.clear() : _agreed.addAll(_items),
      );

  void _toggle(_Consent item) => setState(
        () => _agreed.contains(item) ? _agreed.remove(item) : _agreed.add(item),
      );

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final onAgreed = widget.onAgreed;
    return PerchBottomSheet(
      title: widget.changed
          ? l10n.terms_changedTitle
          : l10n.terms_consentTitle,
      actions: [
        PerchButton(
          label: l10n.terms_agreeAndContinue,
          onPressed: onAgreed != null && _agreed.containsAll(_required)
              ? () => onAgreed(
                    TermsConsent(
                      marketing: widget.changed
                          ? null
                          : _agreed.contains(_Consent.marketing),
                    ),
                  )
              : null,
        ),
      ],
      child: Column(
        children: [
          DecoratedBox(
            decoration: const BoxDecoration(
              color: AppColors.surfaceSunken,
              borderRadius: AppRadius.radiusMd,
            ),
            child: _CheckRow(
              label: l10n.terms_agreeAll,
              style: PerchText.label,
              checked: _allAgreed,
              onTap: _toggleAll,
            ),
          ),
          for (final (item, label) in [
            (_Consent.age, l10n.terms_requiredAge),
            (_Consent.terms, l10n.terms_requiredTerms),
            (_Consent.privacy, l10n.terms_requiredPrivacy),
            if (!widget.changed)
              (_Consent.marketing, l10n.terms_optionalMarketing),
          ])
            Row(
              children: [
                Expanded(
                  child: _CheckRow(
                    label: label,
                    style: PerchText.bodyS,
                    checked: _agreed.contains(item),
                    onTap: () => _toggle(item),
                  ),
                ),
                if (item.document case final document?)
                  Semantics(
                    container: true,
                    button: true,
                    label: '${l10n.common_view}: $label',
                    excludeSemantics: true,
                    onTap: () => _open(document),
                    child: InkWell(
                      onTap: () => _open(document),
                      child: ConstrainedBox(
                        constraints:
                            const BoxConstraints(minWidth: 44, minHeight: 44),
                        child: Center(
                          widthFactor: 1,
                          heightFactor: 1,
                          child: Text(
                            l10n.common_view,
                            style: PerchText.caption
                                .copyWith(color: AppColors.textSecondary),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Text(
              l10n.terms_aiNote,
              style: PerchText.caption.copyWith(color: AppColors.textSecondary),
            ),
          ),
        ],
      ),
    );
  }

  void _open(TermsType type) =>
      context.pushNamed(RouteNames.termsDetailPublic, extra: type);
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({
    required this.label,
    required this.style,
    required this.checked,
    required this.onTap,
  });

  final String label;
  final TextStyle style;
  final bool checked;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      checked: checked,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadius.radiusMd,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 56),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md,
              vertical: AppSpacing.sm,
            ),
            child: Row(
              children: [
                PerchCheckCircle(selected: checked),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Text(
                    label,
                    style: style.copyWith(color: AppColors.textPrimary),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
