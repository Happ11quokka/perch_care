import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../repositories/auth_repository.dart';
import '../../router/route_names.dart';
import '../../services/api/api_client.dart';
import '../../utils/error_handler.dart';
import '../../view_models/auth/auth_view_model.dart';
import '../../widgets/perch/perch.dart';
import 'auth_page.dart';

/// 가입한 이메일의 비밀번호 입력 (Figma E2).
class EmailPasswordScreen extends ConsumerStatefulWidget {
  const EmailPasswordScreen({super.key, required this.email});

  final String email;

  @override
  ConsumerState<EmailPasswordScreen> createState() =>
      _EmailPasswordScreenState();
}

class _EmailPasswordScreenState extends ConsumerState<EmailPasswordScreen> {
  final _password = TextEditingController();
  String? _error;

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (ref.read(authViewModelProvider).isLoading) return;
    final l10n = AppLocalizations.of(context);
    if (_password.text.isEmpty) {
      setState(() => _error = l10n.validation_enterPassword);
      return;
    }
    FocusScope.of(context).unfocus();
    try {
      final outcome = await ref
          .read(authViewModelProvider.notifier)
          .signInWithEmail(email: widget.email, password: _password.text);
      if (!mounted) return;
      goAfterLogin(
        context,
        outcome is LoginAuthenticated ? outcome.hasPets : null,
      );
    } catch (e) {
      if (!mounted) return;
      final message =
          ErrorHandler.getUserMessage(e, l10n, context: ErrorContext.login);
      if (e is ApiException && e.statusCode == 401) {
        setState(() => _error = message);
      } else {
        showAuthError(context, message);
      }
    }
  }

  Future<void> _forgotPassword() async {
    final l10n = AppLocalizations.of(context);
    FocusScope.of(context).unfocus();
    try {
      await ref
          .read(authViewModelProvider.notifier)
          .sendResetCode(widget.email);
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
      return;
    }
    if (!mounted) return;
    setState(() {
      _password.clear();
      _error = null;
    });
    context.pushNamed(RouteNames.forgotPasswordReset, extra: widget.email);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final busy = ref.watch(authViewModelProvider).isLoading;
    return AuthPage(
      title: l10n.email_welcomeBack,
      subtitle: widget.email,
      actions: [
        PerchButton(
          label: l10n.login_button,
          onPressed: busy ? null : _signIn,
        ),
        PerchButton.text(
          label: l10n.email_forgotPassword,
          onPressed: busy ? null : _forgotPassword,
        ),
      ],
      children: [
        PerchTextField(
          controller: _password,
          label: l10n.input_password,
          errorText: _error,
          obscureText: true,
          textInputAction: TextInputAction.done,
          autofillHints: const [AutofillHints.password],
          onChanged: (_) {
            if (_error != null) setState(() => _error = null);
          },
          onSubmitted: (_) => _signIn(),
        ),
      ],
    );
  }
}
