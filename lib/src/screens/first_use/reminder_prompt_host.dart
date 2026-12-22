import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/first_use.dart';
import '../../repositories/notification_settings_repository.dart';
import '../../theme/durations.dart';
import '../../view_models/first_use/first_use_view_model.dart';
import '../../view_models/first_use/reminder_prompt_view_model.dart';
import '../../widgets/perch/perch.dart';
import '../settings/reminder_time_sheet.dart';

/// 기록 탭을 감싸 기록 알림을 권하는 시트(Figma S8)를 연다.
///
/// 언제 권할지는 [reminderPromptViewModelProvider]가 정한다. 여기서는 기록 탭이 보이고
/// 다른 시트가 없을 때, 방금 기록한 새를 볼 틈을 주고 연다.
class ReminderPromptHost extends ConsumerStatefulWidget {
  const ReminderPromptHost({super.key, required this.child});

  final Widget child;

  @override
  ConsumerState<ReminderPromptHost> createState() => _ReminderPromptHostState();
}

class _ReminderPromptHostState extends ConsumerState<ReminderPromptHost> {
  static const _delay = Duration(milliseconds: 1500);

  Timer? _timer;
  bool _visible = false;

  ReminderPromptViewModel get _viewModel =>
      ref.read(reminderPromptViewModelProvider.notifier);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final visible = TickerMode.valuesOf(context).enabled;
    if (visible == _visible) return;
    _visible = visible;
    if (visible) {
      _wait();
    } else {
      _timer?.cancel();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _wait() {
    _timer?.cancel();
    if (!_visible) return;
    // 권할 것이 없으면 기다리지 않는다. 앱을 다시 켠 뒤 멈춘 흐름도 여기서 이어진다.
    if (ref.read(reminderPromptViewModelProvider) == null &&
        ref.read(firstUseViewModelProvider) != FirstUseStep.reminder) {
      return;
    }
    _timer = Timer(_delay, _open);
  }

  Future<void> _open() async {
    if (!mounted) return;
    final covered = !(ModalRoute.of(context)?.isCurrent ?? true) ||
        Navigator.of(context, rootNavigator: true).canPop();
    if (covered) return _wait();

    _viewModel.askInFlow();
    final initial = ref.read(reminderPromptViewModelProvider);
    if (initial == null) return;

    final l10n = AppLocalizations.of(context);
    final time = await showReminderTimeSheet(
      context,
      initial: initial,
      title: l10n.reminderPrompt_title,
      confirmLabel: l10n.notificationPermission_allow,
      dismissLabel: l10n.birdRegister_later,
    );
    if (time == null) return _viewModel.decline();

    String message;
    try {
      final permission = await _viewModel.accept(time);
      if (!mounted) return;
      message = permission == PushPermission.granted
          ? l10n.reminderSheet_saved(time.format(context))
          : l10n.reminderPrompt_denied;
    } catch (_) {
      message = l10n.notificationSettings_saveFailed;
    }
    if (!mounted) return;
    PerchToast.show(context, message, duration: AppDurations.snackBarDisplay);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(reminderPromptViewModelProvider, (_, time) {
      if (time != null) _wait();
    });
    return widget.child;
  }
}
