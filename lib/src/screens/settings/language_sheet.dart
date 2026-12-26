import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../providers/locale_provider.dart';
import '../../theme/colors.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/perch/perch.dart';

/// 언어 고르기 (Figma S11). 고르면 바로 바뀌고 닫힌다.
///
/// 앱의 언어만 바꾸면 된다. 서버의 알림 언어는 `UserLocaleSync`가 따라 바꾼다.
Future<void> showLanguageSheet(BuildContext context) =>
    showPerchBottomSheet(context, builder: (_) => const _LanguageSheet());

/// 지금 고른 언어의 이름.
String languageName(AppLocalizations l10n, Locale? locale) => locale == null
    ? l10n.settings_languageDevice
    : LocaleProvider.getDisplayName(locale.languageCode);

class _LanguageSheet extends ConsumerWidget {
  const _LanguageSheet();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final current = ref.watch(localeNotifierProvider);
    return PerchBottomSheet(
      title: l10n.profile_languageSelect,
      child: Column(
        spacing: AppSpacing.sm,
        children: [
          for (final locale in [null, ...LocaleProvider.supportedLocales])
            _LanguageRow(
              label: languageName(l10n, locale),
              selected: locale == current,
              onTap: () {
                ref.read(localeNotifierProvider.notifier).setLocale(locale);
                Navigator.of(context).pop();
              },
            ),
        ],
      ),
    );
  }
}

class _LanguageRow extends StatelessWidget {
  const _LanguageRow({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      button: true,
      selected: selected,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 56),
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          decoration: BoxDecoration(
            borderRadius: AppRadius.radiusMd,
            color: selected ? AppColors.surfaceSunken : null,
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: (selected ? PerchText.label : PerchText.bodyS)
                      .copyWith(color: AppColors.textPrimary),
                ),
              ),
              if (selected) const PerchIcon(PerchIconData.check, size: 14),
            ],
          ),
        ),
      ),
    );
  }
}
