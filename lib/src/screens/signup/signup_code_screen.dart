import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/first_use.dart';
import '../../services/api/api_client.dart';
import '../../utils/error_handler.dart';
import '../../view_models/auth/auth_view_model.dart';
import '../../widgets/perch/perch.dart';
import '../login/auth_code_field.dart';
import '../login/auth_page.dart';

/// 코드를 확인하기 전까지 들고 있는 가입 내용. 계정은 아직 없다.
class SignupDraft {
  const SignupDraft({
    required this.email,
    required this.password,
    required this.consent,
  });

  final String email;
  final String password;
  final TermsConsent consent;
}

/// 가입할 이메일로 받은 6자리 코드를 확인한다. 코드가 맞으면 계정이 만들어지고 로그인된다.
///
/// 코드는 이 화면을 열기 전에 보낸다.
class SignupCodeScreen extends ConsumerStatefulWidget {
  const SignupCodeScreen({super.key, required this.draft});

  final SignupDraft draft;

  @override
  ConsumerState<SignupCodeScreen> createState() => _SignupCodeScreenState();
}

class _SignupCodeScreenState extends ConsumerState<SignupCodeScreen> {
  final _code = TextEditingController();
  String? _codeError;

  @override
  void dispose() {
    _code.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (ref.read(authViewModelProvider).isLoading) return;
    final l10n = AppLocalizations.of(context);
    if (_code.text.length != AuthCodeField.length) {
      setState(() => _codeError = l10n.reset_codeRequired);
      return;
    }
    FocusScope.of(context).unfocus();
    try {
      final outcome =
          await ref.read(authViewModelProvider.notifier).signUpWithEmail(
                email: widget.draft.email,
                password: widget.draft.password,
                code: _code.text,
                consent: widget.draft.consent,
              );
      if (mounted) goAfterLogin(context, outcome);
    } catch (e) {
      if (!mounted) return;
      final message =
          ErrorHandler.getUserMessage(e, l10n, context: ErrorContext.signup);
      if (e is ApiException && e.statusCode == 400) {
        setState(() => _codeError = message);
      } else {
        showAuthError(context, message);
      }
    }
  }

  Future<void> _resend() async {
    final l10n = AppLocalizations.of(context);
    try {
      await ref
          .read(authViewModelProvider.notifier)
          .sendSignupCode(widget.draft.email, language: l10n.localeName);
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
        ErrorHandler.getUserMessage(e, l10n, context: ErrorContext.signup),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final busy = ref.watch(authViewModelProvider).isLoading;
    return AuthPage(
      title: l10n.signup_confirmEmail,
      canLeave: !busy,
      subtitle: l10n.reset_codeSent(widget.draft.email),
      actions: [
        PerchButton(
          label: l10n.signup_title,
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
          onChanged: (_) {
            if (_codeError != null) setState(() => _codeError = null);
          },
        ),
      ],
    );
  }
}
