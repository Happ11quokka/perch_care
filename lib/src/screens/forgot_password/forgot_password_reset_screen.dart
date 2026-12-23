import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../repositories/auth_repository.dart';
import '../../router/route_paths.dart';
import '../../theme/colors.dart';
import '../../theme/typography.dart';
import '../../utils/credential_rules.dart';
import '../../utils/error_handler.dart';
import '../../view_models/auth/auth_view_model.dart';
import '../../widgets/perch/perch.dart';
import '../login/auth_code_field.dart';
import '../login/auth_page.dart';

/// 메일로 받은 6자리 코드로 비밀번호를 다시 만든다 (Figma E4).
///
/// 코드는 이 화면을 열기 전에 보낸다. 바꾸고 나면 true로 닫힌다.
class ForgotPasswordResetScreen extends ConsumerStatefulWidget {
  const ForgotPasswordResetScreen({super.key, required this.email});

  final String email;

  @override
  ConsumerState<ForgotPasswordResetScreen> createState() =>
      _ForgotPasswordResetScreenState();
}

class _ForgotPasswordResetScreenState
    extends ConsumerState<ForgotPasswordResetScreen> {
  final _code = TextEditingController();
  final _password = TextEditingController();
  final _passwordFocus = FocusNode();
  String? _codeError;
  String? _passwordError;

  @override
  void dispose() {
    _code.dispose();
    _password.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (ref.read(authViewModelProvider).isLoading) return;
    final l10n = AppLocalizations.of(context);
    setState(() {
      _codeError = _code.text.length == AuthCodeField.length
          ? null
          : l10n.reset_codeRequired;
      _passwordError =
          isValidPassword(_password.text) ? null : l10n.email_passwordRule;
    });
    if (_codeError != null || _passwordError != null) return;

    FocusScope.of(context).unfocus();
    try {
      await ref.read(authViewModelProvider.notifier).resetPassword(
            email: widget.email,
            code: _code.text,
            newPassword: _password.text,
          );
      if (!mounted) return;
      PerchToast.show(context, l10n.snackbar_passwordChanged);
      if (context.canPop()) {
        context.pop(true);
      } else {
        context.go(RoutePaths.login);
      }
    } on WrongCode {
      if (mounted) setState(() => _codeError = l10n.error_invalidCode);
    } catch (e) {
      if (!mounted) return;
      showAuthError(
        context,
        ErrorHandler.getUserMessage(
          e,
          l10n,
          context: ErrorContext.forgotPassword,
        ),
      );
    }
  }

  Future<void> _resend() async {
    final l10n = AppLocalizations.of(context);
    try {
      await ref
          .read(authViewModelProvider.notifier)
          .sendResetCode(widget.email);
      if (!mounted) return;
      setState(() {
        _code.clear();
        _codeError = null;
      });
      PerchToast.show(context, l10n.snackbar_codeResent);
    } catch (e) {
      if (!mounted) return;
      showAuthError(
        context,
        ErrorHandler.getUserMessage(
          e,
          l10n,
          context: ErrorContext.forgotPassword,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final busy = ref.watch(authViewModelProvider).isLoading;
    return AuthPage(
      title: l10n.reset_title,
      canLeave: !busy,
      subtitle: l10n.reset_codeSent(widget.email),
      actions: [
        PerchButton(
          label: l10n.reset_submit,
          onPressed: busy ? null : _submit,
        ),
        PerchButton.text(
          label: l10n.reset_resend,
          onPressed: busy ? null : _resend,
        ),
      ],
      children: [
        AuthCodeField(
          controller: _code,
          label: l10n.reset_codeLabel,
          errorText: _codeError,
          onChanged: (code) {
            if (_codeError != null) setState(() => _codeError = null);
            if (code.length == AuthCodeField.length) _passwordFocus.requestFocus();
          },
        ),
        WithPasswordRule(
          child: PerchTextField(
            controller: _password,
            focusNode: _passwordFocus,
            label: l10n.input_newPassword,
            errorText: _passwordError,
            obscureText: true,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.newPassword],
            onChanged: (_) {
              if (_passwordError != null) setState(() => _passwordError = null);
            },
            onSubmitted: (_) => _submit(),
          ),
        ),
        Text(
          l10n.reset_linkAgain,
          style: PerchText.caption.copyWith(color: AppColors.textSecondary),
        ),
      ],
    );
  }
}
