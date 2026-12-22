import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../router/route_names.dart';
import '../../utils/credential_rules.dart';
import '../../utils/error_handler.dart';
import '../../view_models/auth/auth_view_model.dart';
import '../../widgets/perch/perch.dart';
import 'auth_page.dart';

/// 이메일 첫 화면 (Figma E1). 이메일만 받고 로그인과 가입 중 어디로 갈지는 앱이 정한다.
class EmailLoginScreen extends ConsumerStatefulWidget {
  const EmailLoginScreen({super.key});

  @override
  ConsumerState<EmailLoginScreen> createState() => _EmailLoginScreenState();
}

class _EmailLoginScreenState extends ConsumerState<EmailLoginScreen> {
  final _email = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _email.dispose();
    super.dispose();
  }

  Future<void> _continue() async {
    if (ref.read(authViewModelProvider).isLoading) return;
    final l10n = AppLocalizations.of(context);
    final email = _email.text.trim();
    if (!isValidEmail(email)) {
      setState(
        () => _error = email.isEmpty
            ? l10n.validation_enterEmail
            : l10n.validation_invalidEmail,
      );
      return;
    }
    FocusScope.of(context).unfocus();
    try {
      final registered = await ref
          .read(authViewModelProvider.notifier)
          .isEmailRegistered(email);
      if (!mounted) return;
      context.pushNamed(
        registered ? RouteNames.emailPassword : RouteNames.signup,
        extra: email,
      );
    } catch (e) {
      if (!mounted) return;
      showAuthError(context, ErrorHandler.getUserMessage(e, l10n));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final busy = ref.watch(authViewModelProvider).isLoading;
    return AuthPage(
      title: l10n.login_continueEmail,
      actions: [
        PerchButton(
          label: l10n.email_continue,
          onPressed: busy ? null : _continue,
        ),
      ],
      children: [
        PerchTextField(
          controller: _email,
          label: l10n.input_email,
          hint: l10n.input_email_hint,
          errorText: _error,
          keyboardType: TextInputType.emailAddress,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.email],
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          onSubmitted: (_) => _continue(),
        ),
      ],
    );
  }
}
