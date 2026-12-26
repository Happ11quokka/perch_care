import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../router/routes/auth_routes.dart';
import '../../utils/credential_rules.dart';
import '../../utils/error_handler.dart';
import '../../view_models/auth/auth_view_model.dart';
import '../../widgets/perch/perch.dart';
import '../first_use/terms_consent.dart';
import '../login/auth_page.dart';
import 'signup_code_screen.dart';

/// 처음 쓰는 이메일의 가입 (Figma E3). 약관에 동의하면(O4) 이메일로 코드를 보내고
/// [SignupCodeScreen]으로 넘어간다.
class SignupScreen extends ConsumerStatefulWidget {
  const SignupScreen({super.key, required this.email});

  final String email;

  @override
  ConsumerState<SignupScreen> createState() => _SignupScreenState();
}

class _SignupScreenState extends ConsumerState<SignupScreen> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  final _confirmFocus = FocusNode();
  String? _passwordError;
  String? _confirmError;

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    _confirmFocus.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (ref.read(authViewModelProvider).isLoading) return;
    final l10n = AppLocalizations.of(context);
    final password = _password.text;
    setState(() {
      _passwordError =
          isValidPassword(password) ? null : l10n.email_passwordRule;
      _confirmError = _confirm.text == password
          ? null
          : l10n.validation_passwordMismatch;
    });
    if (_passwordError != null || _confirmError != null) return;

    FocusScope.of(context).unfocus();
    final consent = await showTermsConsentSheet(context);
    if (consent == null || !mounted) return;
    try {
      await ref
          .read(authViewModelProvider.notifier)
          .sendSignupCode(widget.email, language: l10n.localeName);
      if (!mounted) return;
      context.push(
        signupCodePath,
        extra: SignupDraft(
          email: widget.email,
          password: password,
          consent: consent,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      showAuthError(
        context,
        ErrorHandler.getUserMessage(e, l10n, context: ErrorContext.signup),
      );
    }
  }

  void _clearErrors(String _) {
    if (_passwordError == null && _confirmError == null) return;
    setState(() => _passwordError = _confirmError = null);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final busy = ref.watch(authViewModelProvider).isLoading;
    return AuthPage(
      title: l10n.email_createPassword,
      subtitle: widget.email,
      actions: [
        PerchButton(
          label: l10n.signup_title,
          onPressed: busy ? null : _submit,
        ),
      ],
      children: [
        PerchTextField(
          controller: _password,
          label: l10n.input_password,
          errorText: _passwordError,
          obscureText: true,
          textInputAction: TextInputAction.next,
          autofillHints: const [AutofillHints.newPassword],
          onChanged: _clearErrors,
          onSubmitted: (_) => _confirmFocus.requestFocus(),
        ),
        WithPasswordRule(
          child: PerchTextField(
            controller: _confirm,
            focusNode: _confirmFocus,
            label: l10n.email_passwordAgain,
            errorText: _confirmError,
            obscureText: true,
            textInputAction: TextInputAction.done,
            autofillHints: const [AutofillHints.newPassword],
            onChanged: _clearErrors,
            onSubmitted: (_) => _submit(),
          ),
        ),
      ],
    );
  }
}
