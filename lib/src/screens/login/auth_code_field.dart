import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../theme/colors.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';

/// 메일로 받은 6자리 코드. 가입과 비밀번호 재설정에서 쓴다.
///
/// 6칸으로 보이는 코드 입력란. 실제 입력은 투명한 입력란 하나가 받아서, 메일에서
/// 복사한 코드를 한 번에 붙여 넣을 수 있고 화면 읽기에도 입력란 하나로 읽힌다.
class AuthCodeField extends StatefulWidget {
  const AuthCodeField({
    super.key,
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
  State<AuthCodeField> createState() => _AuthCodeFieldState();
}

class _AuthCodeFieldState extends State<AuthCodeField> {
  static const double _height = 52;

  final _focus = FocusNode();

  @override
  void dispose() {
    _focus.dispose();
    super.dispose();
  }

  Widget _box(int index, String code) {
    final active = _focus.hasFocus &&
        index == code.length.clamp(0, AuthCodeField.length - 1);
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
                      for (var i = 0; i < AuthCodeField.length; i++) ...[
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
                      LengthLimitingTextInputFormatter(AuthCodeField.length),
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
