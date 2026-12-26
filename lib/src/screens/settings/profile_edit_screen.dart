import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/account.dart';
import '../../router/navigation_extensions.dart';
import '../../router/route_paths.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../utils/credential_rules.dart';
import '../../utils/error_handler.dart';
import '../../utils/image_crop_helper.dart';
import '../../view_models/account/account_view_model.dart';
import '../../widgets/app_loading.dart';
import '../../widgets/perch/perch.dart';
import '../../widgets/pressable_scale.dart';
import '../profile/profile_avatar.dart';
import 'settings_page.dart';

/// 이름과 사진 바꾸기 (Figma P1e).
class ProfileEditScreen extends ConsumerWidget {
  const ProfileEditScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final state = ref.watch(accountViewModelProvider);
    final account = state.valueOrNull;
    return SettingsPage(
      title: l10n.profileEdit_title,
      child: account != null
          ? _Form(account)
          : state.hasError
              ? SettingsLoadFailed(
                  message: l10n.profile_accountLoadFailed,
                  onRetry: () => ref.invalidate(accountViewModelProvider),
                )
              : AppLoading.fullPage(),
    );
  }
}

class _Form extends ConsumerStatefulWidget {
  const _Form(this.account);

  final Account account;

  @override
  ConsumerState<_Form> createState() => _FormState();
}

class _FormState extends ConsumerState<_Form> {
  late final _name = TextEditingController(text: widget.account.nickname);
  Uint8List? _photo;
  bool _saving = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto() async {
    final l10n = AppLocalizations.of(context);
    try {
      final file = await ImageCropHelper.pickAndCropImage(context);
      final bytes = await file?.readAsBytes();
      if (bytes != null && mounted) setState(() => _photo = bytes);
    } catch (_) {
      if (mounted) PerchToast.show(context, l10n.profileEdit_photoFailed);
    }
  }

  Future<void> _save() async {
    final l10n = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    setState(() => _saving = true);
    String? failed;
    try {
      if (_photo case final photo?) {
        failed = l10n.profileEdit_photoFailed;
        await ref
            .read(profilePhotoViewModelProvider(widget.account.id).notifier)
            .save(photo);
        failed = null;
      }
      if (_name.text.trim() != widget.account.nickname) {
        await ref
            .read(accountViewModelProvider.notifier)
            .saveNickname(_name.text);
      }
      if (!mounted) return;
      PerchToast.show(context, l10n.profileEdit_saved);
      context.popOrGo(RoutePaths.profile);
    } catch (e) {
      if (!mounted) return;
      PerchToast.show(context, failed ?? ErrorHandler.getUserMessage(e, l10n));
      setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.xl,
            vertical: AppSpacing.lg,
          ),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Semantics(
                  container: true,
                  button: true,
                  label: l10n.profileEdit_changePhoto,
                  excludeSemantics: true,
                  child: PressableScale(
                    onTap: _saving ? null : _pickPhoto,
                    child: Column(
                      children: [
                        ProfileAvatar(
                          account: widget.account,
                          size: 84,
                          picked: _photo,
                        ),
                        const SizedBox(height: AppSpacing.sm),
                        Text(
                          l10n.profileEdit_photo,
                          style: PerchText.caption
                              .copyWith(color: AppColors.textSecondary),
                        ),
                      ],
                    ),
                  ),
                ),
                Text(
                  l10n.profileEdit_photoNote,
                  textAlign: TextAlign.center,
                  style: PerchText.caption
                      .copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: AppSpacing.xl),
                PerchTextField(
                  controller: _name,
                  label: l10n.profileEdit_name,
                  maxLength: maxNameLength,
                  textInputAction: TextInputAction.done,
                  autofillHints: const [AutofillHints.nickname],
                ),
              ],
            ),
          ),
        ),
        SliverFillRemaining(
          hasScrollBody: false,
          child: Align(
            alignment: Alignment.bottomCenter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.lg,
                0,
                AppSpacing.lg,
                AppSpacing.xl,
              ),
              child: ValueListenableBuilder(
                valueListenable: _name,
                builder: (context, name, _) => PerchButton(
                  label: l10n.common_save,
                  onPressed:
                      _saving || name.text.trim().isEmpty ? null : _save,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
