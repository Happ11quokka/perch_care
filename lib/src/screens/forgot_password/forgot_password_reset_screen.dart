import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../l10n/app_localizations.dart';
import '../../router/route_paths.dart';
import '../../services/api/api_client.dart';
import '../../theme/colors.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../utils/credential_rules.dart';
import '../../utils/error_handler.dart';
import '../../view_models/auth/auth_view_model.dart';
import '../../widgets/perch/perch.dart';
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
      _codeError = _code.text.length == _CodeField.length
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
    } catch (e) {
      if (!mounted) return;
      final message = ErrorHandler.getUserMessage(
        e,
        l10n,
        context: ErrorContext.forgotPassword,
      );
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
        _CodeField(
          controller: _code,
          label: l10n.reset_codeLabel,
          errorText: _codeError,
          onChanged: (code) {
            if (_codeError != null) setState(() => _codeError = null);
            if (code.length == _CodeField.length) _passwordFocus.requestFocus();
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
      ],
    );
  }
}

/// 6칸으로 보이는 코드 입력란. 실제 입력은 투명한 입력란 하나가 받아서, 메일에서
/// 복사한 코드를 한 번에 붙여 넣을 수 있고 화면 읽기에도 입력란 하나로 읽힌다.
class _CodeField extends StatefulWidget {
  const _CodeField({
    required this.controller,
    required this.label,
    required this.onChanged,
    this.errorText,
  });

  static const int length = 6;

  final TextEditingController controller;
  final String label;
  final String? errorText;
  final ValueChanged<String> onChanged;

  @override
  State<_CodeField> createState() => _CodeFieldState();
}

class _CodeFieldState extends State<_CodeField> {
  static const double _height = 52;

  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  Widget _box(int index, String code) {
    final active = _focus.hasFocus &&
        index == code.length.clamp(0, _CodeField.length - 1);
    final Color line;
    if (widget.errorText != null) {
      line = AppColors.statusDanger;
    } else {
      line = active ? AppColors.textPrimary : AppColors.lineDefault;
    }
    return Expanded(
      child: Container(
        height: _height,
        padding: const EdgeInsets.all(AppSpacing.xs),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: AppColors.surfaceCard,
          borderRadius: AppRadius.radiusMd,
          border: Border.all(color: line, width: active ? 1.5 : 1),
        ),
        // 글자가 커져도 칸 안에 들어가게 줄인다.
        child: FittedBox(
          child: Text(
            index < code.length ? code[index] : '',
            style: PerchText.titleM.copyWith(color: AppColors.textPrimary),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          height: _height,
          child: Stack(
            children: [
              ExcludeSemantics(
                child: ListenableBuilder(
                  listenable: Listenable.merge([widget.controller, _focus]),
                  builder: (context, _) => Row(
                    children: [
                      for (var i = 0; i < _CodeField.length; i++) ...[
                        if (i > 0) const SizedBox(width: AppSpacing.sm),
                        _box(i, widget.controller.text),
                      ],
                    ],
                  ),
                ),
              ),
              Positioned.fill(
                child: Semantics(
                  label: widget.label,
                  child: TextField(
                    controller: widget.controller,
                    focusNode: _focus,
                    expands: true,
                    maxLines: null,
                    showCursor: false,
                    keyboardType: TextInputType.number,
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.oneTimeCode],
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(_CodeField.length),
                    ],
                    style: const TextStyle(
                      color: Colors.transparent,
                      fontSize: 16,
                    ),
                    decoration: const InputDecoration(
                      filled: false,
                      border: InputBorder.none,
                      enabledBorder: InputBorder.none,
                      focusedBorder: InputBorder.none,
                    ),
                    onChanged: widget.onChanged,
                  ),
                ),
              ),
            ],
          ),
        ),
        if (widget.errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: AppSpacing.sm),
            child: Semantics(
              liveRegion: true,
              child: Text(
                widget.errorText!,
                style: PerchText.caption
                    .copyWith(color: AppColors.statusDangerText),
              ),
            ),
          ),
      ],
    );
  }
}
