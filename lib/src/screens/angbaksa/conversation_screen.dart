import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../l10n/app_localizations.dart';
import '../../models/app_feature.dart';
import '../../models/consultation.dart';
import '../../models/pet.dart';
import '../../providers/today_provider.dart';
import '../../repositories/consultation_repository.dart';
import '../../router/chat_navigation.dart';
import '../../router/photo_check_navigation.dart';
import '../../router/visit_summary_navigation.dart';
import '../../services/analytics/analytics_service.dart';
import '../../services/analytics/button_tap.dart';
import '../../theme/colors.dart';
import '../../theme/durations.dart';
import '../../theme/large_text.dart';
import '../../theme/radius.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../view_models/angbaksa/ai_quota_view_model.dart';
import '../../view_models/angbaksa/bird_today_view_model.dart';
import '../../view_models/angbaksa/consult_birds_view_model.dart';
import '../../view_models/angbaksa/conversation_view_model.dart';
import '../../view_models/feature_switch/feature_switch_view_model.dart';
import '../../view_models/pet/breed_name.dart';
import '../../widgets/perch/perch.dart';
import '../hospital/emergency_sheet.dart';
import '../profile/bird_age_text.dart';
import '../records/accuracy_gauge.dart';
import 'answer_bubble.dart';
import 'ask_bar.dart';
import 'conversation_bird_name.dart';
import 'judgment_card.dart';
import 'late_answer.dart';
import 'pick_bird.dart';
import 'question_attachments.dart';
import 'question_limit_card.dart';
import 'records_card.dart';

/// 앵박사 대화 (A2, 두 마리 A2b, 붙인 기록 A3).
///
/// 답과 붙인 기록은 서버에서 온 것만 보여 준다.
class ConversationScreen extends ConsumerStatefulWidget {
  const ConversationScreen({
    super.key,
    this.conversationId,
    this.birdIds = const [],
    this.question,
    this.suggested = false,
    this.startNew = false,
    this.photo,
    this.day,
  });

  /// 있으면 이 대화를 연다(알림, 지난 대화).
  final String? conversationId;
  final List<String> birdIds;
  final bool startNew;

  /// 있으면 새 대화를 열자마자 묻는다.
  final String? question;

  /// [question]이 직접 쓴 것이 아니라 누른 질문이다.
  final bool suggested;

  /// 있으면 새 대화의 첫 질문에 붙여 둔다. 보내는 것은 보호자가 한다.
  final AttachedPhoto? photo;
  final DateTime? day;

  @override
  ConsumerState<ConversationScreen> createState() => _ConversationScreenState();
}

class _ConversationScreenState extends ConsumerState<ConversationScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  final _guidance = GlobalKey();
  late final AppLifecycleListener _lifecycle;
  bool _visible = false;
  bool _loadingEarlier = false;
  bool _addingAbove = false;

  /// 다음 질문에 붙일 것.
  late AttachedPhoto? _photo = widget.photo;
  late DateTime? _day = widget.day;

  late final _provider = conversationViewModelProvider(
    ConversationTarget(
      id: widget.conversationId,
      birdIds: widget.birdIds,
      startNew: widget.startNew ||
          widget.question != null ||
          widget.photo != null ||
          widget.day != null,
    ),
  );

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(
      onResume: () {
        _markSeen();
        unawaited(ref.read(_provider.notifier).reload());
      },
    );
    if (widget.question case final question?) {
      unawaited(
        ref.read(_provider.future).then((_) {
          if (mounted) _ask(question, suggested: widget.suggested);
        }),
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // 위에 다른 화면이나 시트가 있으면 답을 보고 있지 않다.
    _visible = (ModalRoute.isCurrentOf(context) ?? true) &&
        TickerMode.valuesOf(context).enabled;
    _markSeen();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  bool _ask(String question, {bool suggested = false}) {
    final asked = ref
        .read(_provider.notifier)
        .ask(question, photo: _photo, aboutDate: _day);
    if (asked) {
      unawaited(AnalyticsService.instance.logAiChatSent(
        source: suggested ? 'suggestion' : 'typed',
      ));
      setState(() => _photo = _day = null);
    }
    return asked;
  }

  /// 붙인 사진 결과가 없어져 보내지 못했다. 쓴 글을 돌려준다.
  void _giveBack(ConsultationMessage question) {
    if (_input.text.trim().isEmpty) _input.text = question.text;
    setState(() => _day ??= question.aboutDate);
    PerchToast.show(
      context,
      AppLocalizations.of(context).angbaksa_photoGone,
      duration: AppDurations.snackBarDisplay,
    );
  }

  /// 답이 켜져 있는 이 화면에 보일 때만 서버에 알린다. 아니면 도착 알림이 간다.
  void _markSeen() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final app = WidgetsBinding.instance.lifecycleState;
      if (!mounted || !_visible) return;
      if (app != null && app != AppLifecycleState.resumed) return;
      unawaited(ref.read(_provider.notifier).markSeen());
    });
  }

  void _toLatest() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !_scroll.hasClients) return;
      final duration = AppDurations.of(context, AppDurations.normal);
      // 위급 안내가 있으면 그 처음이 보이는 데까지만 내려간다.
      if (_guidance.currentContext case final guidance?) {
        unawaited(
          Scrollable.ensureVisible(
            guidance,
            duration: duration,
            curve: Curves.easeOut,
          ),
        );
        return;
      }
      final end = _scroll.position.maxScrollExtent;
      if (duration == Duration.zero) {
        _scroll.jumpTo(end);
      } else {
        _scroll.animateTo(end, duration: duration, curve: Curves.easeOut);
      }
    });
  }

  Future<void> _loadEarlier() async {
    setState(() => _loadingEarlier = true);
    final loaded = await ref.read(_provider.notifier).loadEarlier();
    if (!mounted) return;
    setState(() => _loadingEarlier = false);
    if (!loaded) {
      PerchToast.show(
        context,
        AppLocalizations.of(context).angbaksa_loadFailed,
      );
    }
  }

  Future<void> _openVisitSummary(List<({String id, String name})> birds) async {
    final id = await pickBird(
      context,
      birds,
      title: AppLocalizations.of(context).angbaksa_visitSummaryWhich,
    );
    if (id != null && mounted) await openVisitSummary(context, petId: id);
  }

  Future<void> _checkPhoto(List<({String id, String name})> birds) async {
    logButtonTap(context, 'photo_check_open');
    final id = await pickBird(
      context,
      birds,
      title: AppLocalizations.of(context).angbaksa_photoWhich,
    );
    if (id == null || !mounted) return;
    final record = (await openPhotoCheck(context, petId: id))?.record;
    if (record == null || !mounted) return;
    final photo = AttachedPhoto.of(record, birdId: id);
    if (photo == null) {
      PerchToast.show(
        context,
        AppLocalizations.of(context).angbaksa_photoCannotAttach,
        duration: AppDurations.snackBarDisplay,
      );
    } else {
      setState(() => _photo = photo);
    }
  }

  Future<void> _delete() async {
    final l10n = AppLocalizations.of(context);
    final confirmed = await showPerchConfirmDialog(
      context,
      title: l10n.angbaksa_deleteTitle,
      message: l10n.angbaksa_deleteBody,
      confirmLabel: l10n.common_delete,
    );
    if (!confirmed || !mounted) return;
    final deleted = await ref.read(_provider.notifier).delete();
    if (!mounted) return;
    if (deleted) {
      Navigator.of(context).pop();
    } else {
      PerchToast.show(
        context,
        l10n.angbaksa_deleteFailed,
        duration: AppDurations.snackBarDisplay,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final conversation = ref.watch(_provider);
    ref.listen(_provider, (previous, next) {
      final before = previous?.valueOrNull;
      final after = next.valueOrNull;
      if (before?.messages.lastOrNull?.id == after?.messages.lastOrNull?.id &&
          before?.wait == after?.wait) {
        if (before?.messages.length != after?.messages.length) {
          _addingAbove = true;
          WidgetsBinding.instance
              .addPostFrameCallback((_) => _addingAbove = false);
        }
        return;
      }
      _toLatest();
      _markSeen();
      if (after?.limit?.guidance case final guidance?) {
        unawaited(
          SemanticsService.sendAnnouncement(
            View.of(context),
            guidance.headline,
            Directionality.of(context),
          ),
        );
      }
      final returned = after?.returned;
      if (returned != null) {
        if (returned != before?.returned) _giveBack(returned);
      } else if ((before?.waiting ?? false) &&
          after?.messages.lastOrNull?.isQuestion == false) {
        unawaited(
          SemanticsService.sendAnnouncement(
            View.of(context),
            l10n.angbaksa_arrived,
            Directionality.of(context),
          ),
        );
      }
    });
    final state = conversation.valueOrNull;

    final pets = {
      for (final pet in ref.watch(consultBirdsViewModelProvider).all)
        pet.id: pet,
    };
    final birds = state?.conversation?.birds ??
        [
          for (final id in widget.birdIds)
            if (pets[id] case final pet?)
              ConversationBird(id: id, name: pet.name),
        ];
    final myBirds = [
      for (final bird in birds)
        if (bird.id case final id?) (id: id, name: bird.name),
    ];
    final names = birds.map((bird) => bird.displayName(l10n)).join(' · ');

    final quota = ref.watch(currentQuotaProvider);
    final waiting = state?.waiting ?? false;
    final limit = waiting
        ? null
        : state?.limit ??
            (quota != null && quota.questions.remaining <= 0
                ? QuestionLimitReached(
                    limit: quota.questions.limit,
                    resetsAt: quota.resetsAt,
                  )
                : null);
    // 화면 아래에 붙는 것. 둘 다 아니면 대화가 끝까지 이어진다.
    final readOnly = state != null && !state.canContinue;
    final asking = state != null && !readOnly && limit == null;

    return Scaffold(
      backgroundColor: AppColors.surfacePage,
      body: SafeArea(
        // 입력창의 흰 바탕을 화면 아래 끝까지 잇는다.
        bottom: false,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _TopBar(onDelete: state?.conversation == null ? null : _delete),
            if (names.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.lg,
                  vertical: AppSpacing.sm,
                ),
                child: Text(
                  l10n.angbaksa_talkingAbout(names),
                  style: PerchText.caption
                      .copyWith(color: AppColors.textSecondary),
                ),
              ),
            Expanded(
              child: SingleChildScrollView(
                controller: _scroll,
                physics: _KeepPlace(() => _addingAbove),
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(
                  AppSpacing.lg,
                  AppSpacing.sm,
                  AppSpacing.lg,
                  AppSpacing.lg +
                      (readOnly || asking
                          ? 0
                          : MediaQuery.paddingOf(context).bottom),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: AppSpacing.lg,
                  children: [
                    if (birds.isNotEmpty)
                      _SideBySide(
                        children: [
                          for (final bird in birds)
                            _BirdCard(bird: bird, pet: pets[bird.id]),
                        ],
                      ),
                    if (myBirds.isNotEmpty)
                      PerchButton.secondary(
                        label: l10n.angbaksa_visitSummary,
                        size: PerchButtonSize.small,
                        onPressed: () => _openVisitSummary(myBirds),
                      ),
                    if (state?.hasEarlier ?? false)
                      PerchButton.text(
                        label: l10n.angbaksa_earlier,
                        onPressed: _loadingEarlier ? null : _loadEarlier,
                      ),
                    if (state != null)
                      ..._messages(
                        l10n,
                        state,
                        myBirds,
                        twoBirds: birds.length > 1,
                        canAsk: limit == null,
                      )
                    else if (conversation.hasError)
                      _LoadFailed(
                        onRetry: conversation.error is ConversationNotFound
                            ? null
                            : () => ref.invalidate(_provider),
                      )
                    else
                      const Center(child: CircularProgressIndicator()),
                    // 한도 카드에 늘 있는 한 줄뿐이면 되풀이하지 않는다.
                    if (limit?.guidance case final guidance?
                        when guidance.headline != l10n.angbaksa_urgentBody)
                      GuidanceBubble(key: _guidance, guidance: guidance),
                    if (limit != null)
                      QuestionLimitCard(
                        limit: limit.limit,
                        resetsAt: limit.resetsAt,
                      ),
                  ],
                ),
              ),
            ),
            if (limit == null && (_photo != null || _day != null))
              PendingAttachments(
                photo: _photo,
                photoBird: birds.length < 2
                    ? null
                    : myBirds
                        .where((bird) => bird.id == _photo?.birdId)
                        .firstOrNull
                        ?.name,
                day: _day,
                onRemovePhoto: () => setState(() => _photo = null),
                onRemoveDay: () => setState(() => _day = null),
              ),
            if (readOnly)
              _ReadOnly(
                onAsk: limit != null
                    ? null
                    : () => openChat(
                          context,
                          birdIds: [for (final bird in myBirds) bird.id],
                          startNew: true,
                        ),
              )
            else if (asking)
              AskBar(
                controller: _input,
                hint: state.messages.isNotEmpty
                    ? l10n.angbaksa_followUpHint
                    : names.isEmpty
                        ? l10n.angbaksa_inputHintNoBird
                        : l10n.angbaksa_inputHint(names),
                // 답을 기다리는 동안 누르면 쓴 글을 남겨 둔다.
                onSend: () {
                  if (_ask(_input.text)) _input.clear();
                },
                onPhoto: myBirds.isEmpty ? null : () => _checkPhoto(myBirds),
              ),
          ],
        ),
      ),
    );
  }

  List<Widget> _messages(
    AppLocalizations l10n,
    ConversationState state,
    List<({String id, String name})> myBirds, {
    required bool twoBirds,
    required bool canAsk,
  }) {
    final judging =
        ref.watch(featureEnabledProvider(AppFeature.judgmentCard));
    final widgets = <Widget>[];
    AttachedPhoto? photo;
    var shown = '';
    final messages = state.messages;
    for (final (i, message) in messages.indexed) {
      if (message.isQuestion) {
        photo = message.photo;
        if (photo != null) {
          widgets.add(PhotoBubble(photo: photo, twoBirds: twoBirds));
        }
        if (message.aboutDate case final day?) {
          widgets.add(_Note(l10n.angbaksa_aboutDay(attachedDay(l10n, day))));
        }
        widgets.add(_QuestionBubble(text: message.text));
        final last = i == messages.length - 1;
        if (last && state.wait == AnswerWait.started) {
          widgets.add(const _Waiting());
        } else if (last && message.question != QuestionState.answered) {
          if (state.limit == null) {
            widgets.add(
              LateAnswer(
                wait: state.wait,
                onResend: ref.read(_provider.notifier).resend,
              ),
            );
          }
        } else if (message.question != QuestionState.answered) {
          widgets.add(
            _Note(
              message.question == QuestionState.unanswered
                  ? l10n.angbaksa_notAnswered
                  : l10n.angbaksa_noResponse,
            ),
          );
        }
        continue;
      }
      var newRecords = false;
      if (message.records.isNotEmpty) {
        final fingerprint =
            message.records.map((bird) => bird.fingerprint).join();
        widgets.add(
          fingerprint == shown
              ? _Note(l10n.angbaksa_recordsSame)
              : _AttachedRecords(records: message.records),
        );
        newRecords = fingerprint != shown;
        shown = fingerprint;
      }
      if (judging && message.judgment == null) {
        widgets.add(_Note(l10n.angbaksa_noJudgment));
      }
      if (message.judgment case final judgment? when judging) {
        widgets.add(
          JudgmentCard(
            judgment: judgment,
            answer: message,
            photo: photo,
            twoBirds: twoBirds,
            onVisitSummary:
                myBirds.isEmpty ? null : () => _openVisitSummary(myBirds),
          ),
        );
      }
      widgets.add(
        AnswerBubble(
          key: ValueKey(message.id),
          message: message,
          twoBirds: twoBirds,
        ),
      );
      // 한 마리의 기록을 살펴본 답에만 있다 (A3).
      if (message.records case [final bird]
          when newRecords &&
              bird.accuracy != null &&
              (message.answer?.fromRecords.isNotEmpty ?? false)) {
        widgets.add(AccuracyGauge.of(bird.accuracy, outlined: false));
      }
      if (message.suggestPhoto &&
          i == messages.length - 1 &&
          canAsk &&
          _photo == null &&
          myBirds.isNotEmpty) {
        widgets.add(
          PerchButton.secondary(
            label: l10n.angbaksa_photo,
            onPressed: () => _checkPhoto(myBirds),
          ),
        );
      }
    }
    if (messages.any((message) => !message.isQuestion)) {
      widgets.add(_Note(l10n.angbaksa_answerNote));
    }
    return widgets;
  }
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.onDelete});

  /// null이면 지울 대화가 없다.
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return PerchTopBar(
      padding: const EdgeInsetsDirectional.only(
        start: AppSpacing.sm,
        end: AppSpacing.lg,
      ),
      leading: IconButton(
        tooltip: l10n.a11y_goBack,
        constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
        onPressed: () => Navigator.of(context).maybePop(),
        icon: const PerchIcon(PerchIconData.back),
      ),
      title: l10n.bottomNav_angbaksa,
      actions: [
        if (onDelete != null)
          PopupMenuButton<void>(
            tooltip: l10n.friend_more,
            color: AppColors.surfaceCard,
            icon: const PerchIcon(PerchIconData.more),
            itemBuilder: (_) => [
              PopupMenuItem(
                onTap: onDelete,
                child: Text(
                  l10n.angbaksa_delete,
                  style:
                      PerchText.bodyS.copyWith(color: AppColors.textPrimary),
                ),
              ),
            ],
          ),
        IconButton(
          tooltip: l10n.angbaksa_pastChats,
          constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          onPressed: () => leaveChatForPastChats(context),
          icon: const PerchIcon(PerchIconData.history),
        ),
        // 한도에 도달해도, 답을 기다리는 동안에도 보인다.
        const EmergencyButton(),
      ],
    );
  }
}

/// 한 마리면 가득, 두 마리면 나란히. 글자가 크면 위아래로 둔다.
class _SideBySide extends StatelessWidget {
  const _SideBySide({required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    if (children.length == 1) return children.single;
    if (usesLargeText(context) ||
        MediaQuery.sizeOf(context).width < 340) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: children,
      );
    }
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.md,
        children: [for (final child in children) Expanded(child: child)],
      ),
    );
  }
}

/// 이야기하는 새: 이름, 마지막 체중, 품종과 나이.
class _BirdCard extends ConsumerWidget {
  const _BirdCard({required this.bird, required this.pet});

  final ConversationBird bird;

  /// 지운 새거나 아직 못 불러왔으면 null.
  final Pet? pet;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context);
    final pet = this.pet;
    final weight = pet == null
        ? null
        : ref
            .watch(birdTodayViewModelProvider(pet.id))
            .valueOrNull
            ?.weights
            .latest
            ?.weight;
    final about = bird.id == null
        ? (bird.name.isEmpty ? '' : l10n.angbaksa_birdDeleted)
        : [
            if (pet != null) ?ref.watchBreedName(pet),
            ?birdAgeText(l10n, pet?.birth, ref.watch(todayProvider)),
          ].join(' · ');
    return PerchCard(
      child: MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: AppSpacing.sm,
          children: [
            Row(
              spacing: AppSpacing.sm,
              children: [
                Container(
                  width: 24,
                  height: 24,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.surfaceSunken,
                  ),
                  child: const PerchIcon(
                    PerchIconData.birdTiny,
                    color: AppColors.textPrimary,
                  ),
                ),
                Expanded(
                  child: Text(
                    bird.displayName(l10n),
                    style:
                        PerchText.label.copyWith(color: AppColors.textPrimary),
                  ),
                ),
                if (weight != null)
                  Text(
                    '${weight.toStringAsFixed(1)}g',
                    style:
                        PerchText.label.copyWith(color: AppColors.textPrimary),
                  ),
              ],
            ),
            if (about.isNotEmpty)
              Text(
                about,
                style:
                    PerchText.caption.copyWith(color: AppColors.textSecondary),
              ),
          ],
        ),
      ),
    );
  }
}

class _QuestionBubble extends StatelessWidget {
  const _QuestionBubble({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 260),
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.md,
        ),
        decoration: const BoxDecoration(
          color: AppColors.surfaceSunken,
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(AppRadius.lg),
            topRight: Radius.circular(AppRadius.sm),
            bottomLeft: Radius.circular(AppRadius.lg),
            bottomRight: Radius.circular(AppRadius.lg),
          ),
        ),
        child: Text(
          text,
          style: PerchText.bodyS.copyWith(color: AppColors.textPrimary),
        ),
      ),
    );
  }
}

class _AttachedRecords extends StatelessWidget {
  const _AttachedRecords({required this.records});

  final List<BirdRecords> records;

  @override
  Widget build(BuildContext context) {
    final cards = [for (final bird in records) RecordsCard(records: bird)];
    if (cards.length > 1) return _SideBySide(children: cards);
    return Align(
      alignment: AlignmentDirectional.centerEnd,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 252),
        child: cards.single,
      ),
    );
  }
}

class _Note extends StatelessWidget {
  const _Note(this.text);

  final String text;

  @override
  Widget build(BuildContext context) => Text(
        text,
        textAlign: TextAlign.center,
        style: PerchText.caption.copyWith(color: AppColors.textSecondary),
      );
}

class _Waiting extends StatelessWidget {
  const _Waiting();

  @override
  Widget build(BuildContext context) {
    return AngbaksaBubble(
      child: Padding(
        padding: const EdgeInsets.only(bottom: AppSpacing.sm),
        child: Semantics(
          liveRegion: true,
          child: Text(
            AppLocalizations.of(context).chatbot_preparingAnswer,
            style: PerchText.bodyS.copyWith(color: AppColors.textSecondary),
          ),
        ),
      ),
    );
  }
}

/// 출시된 앱에서 나눈 대화의 아래. 묻는 칸 대신 새 대화를 열게 한다.
class _ReadOnly extends StatelessWidget {
  const _ReadOnly({required this.onAsk});

  /// 이번 달 질문을 다 썼으면 null.
  final VoidCallback? onAsk;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.lg,
        AppSpacing.sm,
        AppSpacing.lg,
        AppSpacing.sm + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppSpacing.sm,
        children: [
          _Note(l10n.angbaksa_oldChat),
          PerchButton(label: l10n.angbaksa_askInNewChat, onPressed: onAsk),
        ],
      ),
    );
  }
}

/// 위에 앞의 메시지를 넣을 때 보던 자리를 지킨다.
class _KeepPlace extends ScrollPhysics {
  const _KeepPlace(this.addingAbove, {super.parent});

  final bool Function() addingAbove;

  @override
  _KeepPlace applyTo(ScrollPhysics? ancestor) =>
      _KeepPlace(addingAbove, parent: buildParent(ancestor));

  @override
  double adjustPositionForNewDimensions({
    required ScrollMetrics oldPosition,
    required ScrollMetrics newPosition,
    required bool isScrolling,
    required double velocity,
  }) {
    if (addingAbove()) {
      return newPosition.pixels +
          newPosition.maxScrollExtent -
          oldPosition.maxScrollExtent;
    }
    return super.adjustPositionForNewDimensions(
      oldPosition: oldPosition,
      newPosition: newPosition,
      isScrolling: isScrolling,
      velocity: velocity,
    );
  }
}

class _LoadFailed extends StatelessWidget {
  const _LoadFailed({required this.onRetry});

  /// null이면 없는 대화다.
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      spacing: AppSpacing.md,
      children: [
        _Note(
          onRetry == null ? l10n.angbaksa_notFound : l10n.angbaksa_loadFailed,
        ),
        if (onRetry != null)
          PerchButton.text(label: l10n.hc_retry, onPressed: onRetry),
      ],
    );
  }
}
