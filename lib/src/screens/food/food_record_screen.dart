import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../models/diet_entry.dart';
import '../../repositories/save_outcome.dart';
import '../../theme/colors.dart';
import '../../view_models/food/food_record_view_model.dart';
import '../../widgets/dashed_border.dart';
import '../../widgets/analog_time_picker.dart';
import '../../widgets/app_loading.dart';
import '../../widgets/app_snack_bar.dart';
import '../../widgets/coach_mark_overlay.dart';
import '../../services/coach_mark/coach_mark_service.dart';
import '../../theme/durations.dart';
import '../../router/route_names.dart';
import '../../providers/pet_providers.dart';
import '../../models/pet.dart';
import '../../../l10n/app_localizations.dart';

/// 활성 펫 구독 키 — 로딩 중(값 없음) / 펫 없음(null) / 펫 id 를 구분한다.
/// AsyncLoading.copyWithPrevious(이전 펫 유지)는 로딩으로 취급하지 않는다.
typedef _ActivePetKey = ({bool loading, String? petId});

_ActivePetKey _activePetKey(AsyncValue<Pet?> s) =>
    (loading: s.isLoading && !s.hasValue, petId: s.valueOrNull?.id);

class FoodRecordScreen extends ConsumerStatefulWidget {
  const FoodRecordScreen({super.key});

  @override
  ConsumerState<FoodRecordScreen> createState() => _FoodRecordScreenState();
}

class _FoodRecordScreenState extends ConsumerState<FoodRecordScreen> {
  DateTime _selectedDate = DateTime.now();
  String? _activePetId;
  bool _isLoading = true;
  bool _showServing = true; // true=배식 탭, false=취식 탭
  List<DietEntry> _entries = [];
  List<String> _pastFoodNames = [];

  /// 마지막으로 처리한 활성 펫 키 — 동일 키 재발행은 무시.
  _ActivePetKey? _lastPetKey;

  /// 로드 시퀀스 — 이전 펫/날짜의 in-flight 결과를 폐기하기 위한 가드.
  int _loadSeq = 0;
  bool _coachMarksChecked = false;

  // 코치마크 GlobalKeys
  final _dietToggleKey = GlobalKey();
  final _addButtonKey = GlobalKey();
  final _saveButtonKey = GlobalKey();
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    // 초기값은 동기 read, 이후 변경은 build()의 ref.listen 으로 구독한다.
    _onActivePetChanged(_activePetKey(ref.read(activePetProvider)));
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  /// 활성 펫 확정/전환 시 호출 — 로딩 중이면 대기, 펫이 바뀌면 재로드.
  void _onActivePetChanged(_ActivePetKey next) {
    if (next.loading) return;
    if (next == _lastPetKey) return;
    _lastPetKey = next;
    _activePetId = next.petId;
    _setLoading(true);
    _loadForPet();
  }

  void _setLoading(bool value) {
    if (_isLoading == value) return;
    setState(() => _isLoading = value);
  }

  /// 펫 확정/전환 시 전체 재로드 (음식명 제안 + 엔트리).
  Future<void> _loadForPet() async {
    final seq = ++_loadSeq;
    try {
      await _loadFoodNameSuggestions(seq);
      await _loadEntries(seq);
    } catch (_) {}
    if (!mounted || seq != _loadSeq) return;
    setState(() => _isLoading = false);
    if (!_coachMarksChecked) {
      _coachMarksChecked = true;
      _maybeShowCoachMarks();
    }
  }

  Future<void> _maybeShowCoachMarks() async {
    final service = CoachMarkService.instance;
    if (await service.hasSeen(CoachMarkService.screenFoodRecord)) return;
    await Future.delayed(AppDurations.coachMarkDelay);
    if (!mounted) return;

    final l10n = AppLocalizations.of(context);
    CoachMarkOverlay.show(
      context,
      scrollController: _scrollController,
      steps: [
        CoachMarkStep(
          targetKey: _dietToggleKey,
          title: l10n.coach_foodToggle_title,
          body: l10n.coach_foodToggle_body,
        ),
        CoachMarkStep(
          targetKey: _addButtonKey,
          title: l10n.coach_foodAdd_title,
          body: l10n.coach_foodAdd_body,
        ),
        CoachMarkStep(
          targetKey: _saveButtonKey,
          title: l10n.coach_foodSave_title,
          body: l10n.coach_foodSave_body,
          isScrollable: false,
        ),
      ],
      nextLabel: l10n.coach_next,
      gotItLabel: l10n.coach_gotIt,
      skipLabel: l10n.coach_skip,
      onComplete: () => service.markSeen(CoachMarkService.screenFoodRecord),
    );
  }

  /// 현재 펫·날짜의 엔트리 로드. [seq]가 최신이 아니면(펫/날짜 변경) 결과 폐기.
  Future<void> _loadEntries(int seq) async {
    final petId = _activePetId;
    var entries = <DietEntry>[];
    if (petId != null) {
      entries = await ref
          .read(foodRecordViewModelProvider.notifier)
          .loadEntries(petId: petId, date: _selectedDate);
    }
    if (!mounted || seq != _loadSeq) return;
    setState(() => _entries = entries);
    await _updateFoodNameSuggestions();
  }

  /// 저장 시도. 활성 펫이 없으면 경고 스낵바 후 false 반환 (성공 스낵바 금지).
  Future<bool> _saveEntries() async {
    final petId = _activePetId;
    final l10n = AppLocalizations.of(context);
    if (petId == null) {
      AppSnackBar.warning(context, message: l10n.error_noPetFound);
      return false;
    }
    final outcome = await ref
        .read(foodRecordViewModelProvider.notifier)
        .saveEntries(
          petId: petId,
          date: _selectedDate,
          entries: _entries,
          totalEaten: _totalEaten,
          totalServed: _totalServed,
        );
    if (mounted && outcome == SaveOutcome.offline) {
      AppSnackBar.info(context, message: l10n.snackbar_savedOffline);
    }
    await _updateFoodNameSuggestions();
    return true;
  }

  String _foodNamesKey(String? petId) => 'food_names_${petId ?? 'default'}';

  String _foodNamesSuggestionKey() => _foodNamesKey(_activePetId);

  Future<void> _loadFoodNameSuggestions(int seq) async {
    final petId = _activePetId;
    final prefs = await SharedPreferences.getInstance();
    if (!mounted || seq != _loadSeq) return;
    final existing = prefs.getStringList(_foodNamesKey(petId));
    if (existing != null) {
      setState(() => _pastFoodNames = existing);
      return;
    }
    // Migration: scan existing food_* keys for this pet
    final prefix = 'food_${petId ?? 'default'}_';
    final allKeys = prefs.getKeys().where(
      (k) => k.startsWith(prefix) && !k.startsWith('food_names_'),
    );
    final names = <String>{};
    for (final key in allKeys) {
      final raw = prefs.getString(key);
      if (raw == null) continue;
      try {
        final list = jsonDecode(raw) as List<dynamic>;
        for (final item in list) {
          final map = item as Map<String, dynamic>;
          final name = (map['foodName'] ?? map['name'] ?? '') as String;
          if (name.isNotEmpty) names.add(name);
        }
      } catch (_) {}
    }
    final namesList = names.toList();
    await prefs.setStringList(_foodNamesKey(petId), namesList);
    if (!mounted || seq != _loadSeq) return;
    setState(() => _pastFoodNames = namesList);
  }

  Future<void> _updateFoodNameSuggestions() async {
    final prefs = await SharedPreferences.getInstance();
    final current = prefs.getStringList(_foodNamesSuggestionKey()) ?? [];
    final currentSet = current.toSet();
    final newNames = <String>[];
    for (final entry in _entries) {
      if (entry.foodName.isNotEmpty && !currentSet.contains(entry.foodName)) {
        currentSet.add(entry.foodName);
        newNames.add(entry.foodName);
      }
    }
    if (newNames.isNotEmpty) {
      final updated = [...current, ...newNames];
      await prefs.setStringList(_foodNamesSuggestionKey(), updated);
      if (!mounted) return;
      setState(() => _pastFoodNames = updated);
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(DateTime.now().year - 5),
      lastDate: DateTime(DateTime.now().year + 1),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _selectedDate = picked;
    });
    await _loadEntries(++_loadSeq);
  }

  // ── 계산 프로퍼티 ──────────────────────────────────────────────────────────

  List<DietEntry> get _servingEntries =>
      _entries.where((e) => e.type == DietType.serving).toList();

  List<DietEntry> get _eatingEntries =>
      _entries.where((e) => e.type == DietType.eating).toList();

  double get _totalServed =>
      _servingEntries.fold(0.0, (sum, e) => sum + e.grams);

  double get _totalEaten => _eatingEntries.fold(0.0, (sum, e) => sum + e.grams);

  /// 이 화면에서 적은 취식량. 새 기록 화면의 끼니는 배식과 짝이 없어 견주지 않는다.
  double get _eatenFromServed => _eatingEntries
      .where((e) => e.mealId == null)
      .fold(0.0, (sum, e) => sum + e.grams);

  int get _eatingRatePercent => _totalServed > 0
      ? ((_totalEaten / _totalServed) * 100).round().clamp(0, 999)
      : 0;

  // ── 취식 검증 헬퍼 ─────────────────────────────────────────────────────────

  /// 배식 기록 존재 여부 확인. 없으면 warning 스낵바 표시 후 false 반환
  bool _canAddEating() {
    if (_servingEntries.isEmpty) {
      final l10n = AppLocalizations.of(context);
      AppSnackBar.warning(context, message: l10n.diet_noServingExists);
      return false;
    }
    return true;
  }

  /// 취식량이 배식량을 초과하는지 검증. 초과 시 warning 스낵바 + false 반환
  bool _validateEatingAmount(double newGrams, {double excludeGrams = 0.0}) {
    final currentEating = _eatenFromServed - excludeGrams;
    final remaining = _totalServed - currentEating;
    if (newGrams > remaining + 0.01) {
      final l10n = AppLocalizations.of(context);
      AppSnackBar.warning(
        context,
        message: l10n.diet_eatingExceedsServing(remaining.toStringAsFixed(1)),
      );
      return false;
    }
    return true;
  }

  // ── 기록 삭제 ──────────────────────────────────────────────────────────────

  void _deleteEntry(DietEntry entry) {
    if (entry.type == DietType.serving) {
      final newTotalServed = _totalServed - entry.grams;
      if (_eatenFromServed > newTotalServed + 0.01) {
        final l10n = AppLocalizations.of(context);
        AppSnackBar.warning(
          context,
          message: l10n.diet_eatingExceedsServing(
            newTotalServed.toStringAsFixed(1),
          ),
        );
        return; // 취식>배식 불변식 깨짐 방지 — 취식 기록 먼저 삭제 필요
      }
    }
    setState(() {
      _entries = _entries.where((e) => !identical(e, entry)).toList();
    });
    _saveEntries();
  }

  // ── 기록 추가/수정 모달 ──────────────────────────────────────────────────────

  Future<void> _openEntryModal({DietEntry? existing}) async {
    final l10n = AppLocalizations.of(context);
    final isEditing = existing != null;

    // 수정 시 기존 값, 추가 시 현재 탭 기본값
    DietType selectedType =
        existing?.type ?? (_showServing ? DietType.serving : DietType.eating);
    final nameController = TextEditingController(
      text: existing?.foodName ?? '',
    );
    final gramsController = TextEditingController(
      text: existing != null ? existing.grams.toStringAsFixed(1) : '',
    );
    final memoController = TextEditingController(text: existing?.memo ?? '');
    TimeOfDay? selectedTime = existing?.hasTime == true
        ? TimeOfDay(
            hour: existing!.recordedHour!,
            minute: existing.recordedMinute!,
          )
        : null;

    final result = await showModalBottomSheet<DietEntry>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.white,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Padding(
              padding: EdgeInsets.only(
                left: 24,
                right: 24,
                top: 24,
                bottom: MediaQuery.of(context).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 36,
                        height: 4,
                        margin: const EdgeInsets.only(top: 12, bottom: 8),
                        decoration: BoxDecoration(
                          color: AppColors.beige,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    // 타이틀
                    Text(
                      isEditing ? l10n.diet_editRecord : l10n.diet_addRecord,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.nearBlack,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    // 배식/취식 라디오
                    Text(
                      l10n.diet_selectType,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: AppColors.mediumGray,
                        letterSpacing: -0.3,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        _buildRadioOption(
                          label: l10n.diet_serving,
                          value: DietType.serving,
                          groupValue: selectedType,
                          onChanged: (v) =>
                              setModalState(() => selectedType = v!),
                        ),
                        const SizedBox(width: 24),
                        _buildRadioOption(
                          label: l10n.diet_eating,
                          value: DietType.eating,
                          groupValue: selectedType,
                          onChanged: (v) {
                            if (v == DietType.eating &&
                                _servingEntries.isEmpty) {
                              AppSnackBar.warning(
                                context,
                                message: l10n.diet_noServingExists,
                              );
                              return;
                            }
                            setModalState(() => selectedType = v!);
                          },
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    // 음식 이름
                    TextField(
                      controller: nameController,
                      onTapOutside: (event) => FocusScope.of(context).unfocus(),
                      decoration: InputDecoration(
                        labelText: l10n.diet_foodName,
                        border: const OutlineInputBorder(),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                      style: const TextStyle(
                        fontSize: 14,
                      ),
                    ),
                    if (_pastFoodNames.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: Text(
                          l10n.diet_recentFoods,
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: AppColors.mediumGray,
                            letterSpacing: -0.3,
                          ),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: _pastFoodNames.reversed.take(10).map((name) {
                          return Semantics(
                            button: true,
                            label: name,
                            child: GestureDetector(
                            onTap: () {
                              nameController.text = name;
                              nameController.selection =
                                  TextSelection.fromPosition(
                                    TextPosition(offset: name.length),
                                  );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 12,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: AppColors.gray100,
                                borderRadius: BorderRadius.circular(9999),
                                border: Border.all(
                                  color: AppColors.gray300,
                                  width: 0.5,
                                ),
                              ),
                              child: Text(
                                name,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.nearBlack,
                                  letterSpacing: -0.3,
                                ),
                              ),
                            ),
                          ),
                          );
                        }).toList(),
                      ),
                    ],
                    const SizedBox(height: 12),
                    // 양(g)
                    TextField(
                      controller: gramsController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onTapOutside: (event) => FocusScope.of(context).unfocus(),
                      decoration: InputDecoration(
                        labelText: l10n.diet_amount,
                        border: const OutlineInputBorder(),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                      style: const TextStyle(
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 12),
                    // 시간 선택
                    Semantics(
                      button: true,
                      label: l10n.diet_selectTime,
                      child: GestureDetector(
                      onTap: () async {
                        final time = await showAnalogTimePicker(
                          context: context,
                          initialTime: selectedTime ?? TimeOfDay.now(),
                        );
                        if (time != null) {
                          setModalState(() => selectedTime = time);
                        }
                      },
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 14,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.lightGray),
                          borderRadius: BorderRadius.circular(4),
                        ),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.access_time,
                              size: 18,
                              color: AppColors.mediumGray,
                            ),
                            const SizedBox(width: 8),
                            Text(
                              selectedTime != null
                                  ? _formatTimeOfDay(selectedTime!)
                                  : l10n.diet_selectTime,
                              style: TextStyle(
                                fontSize: 14,
                                color: selectedTime != null
                                    ? AppColors.nearBlack
                                    : AppColors.mediumGray,
                                letterSpacing: -0.3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    ),
                    const SizedBox(height: 12),
                    // 메모 (선택)
                    TextField(
                      controller: memoController,
                      onTapOutside: (event) => FocusScope.of(context).unfocus(),
                      decoration: InputDecoration(
                        labelText: l10n.diet_memo,
                        border: const OutlineInputBorder(),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 12,
                        ),
                      ),
                      style: const TextStyle(
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 20),
                    // 취소/저장 버튼
                    Row(
                      children: [
                        Expanded(
                          child: TextButton(
                            onPressed: () => Navigator.pop(context),
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                            ),
                            child: Text(
                              l10n.common_cancel,
                              style: const TextStyle(
                                fontSize: 15,
                                fontWeight: FontWeight.w500,
                                color: AppColors.mediumGray,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Semantics(
                            button: true,
                            label: l10n.common_save,
                            child: GestureDetector(
                            onTap: () {
                              final name = nameController.text.trim();
                              final grams = double.tryParse(
                                gramsController.text.trim(),
                              );
                              if (name.isEmpty || grams == null || grams <= 0) {
                                return;
                              }
                              if (selectedType == DietType.eating) {
                                final excludeGrams =
                                    (isEditing &&
                                        existing.type == DietType.eating)
                                    ? existing.grams
                                    : 0.0;
                                if (!_validateEatingAmount(
                                  grams,
                                  excludeGrams: excludeGrams,
                                )) {
                                  return;
                                }
                              }
                              Navigator.pop(
                                context,
                                DietEntry(
                                  foodName: name,
                                  type: selectedType,
                                  grams: grams,
                                  recordedHour: selectedTime?.hour,
                                  recordedMinute: selectedTime?.minute,
                                  memo: memoController.text.trim().isEmpty
                                      ? null
                                      : memoController.text.trim(),
                                ),
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(12),
                                gradient: const LinearGradient(
                                  begin: Alignment.centerLeft,
                                  end: Alignment.centerRight,
                                  colors: [
                                    AppColors.brandPrimary,
                                    AppColors.brandDark,
                                  ],
                                ),
                              ),
                              child: Center(
                                child: Text(
                                  l10n.common_save,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                    letterSpacing: -0.3,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (result == null || !mounted) return;
    setState(() {
      if (existing != null) {
        // 수정: 기존 엔트리를 교체
        final index = _entries.indexOf(existing);
        if (index != -1) {
          _entries = [..._entries]..[index] = result;
        }
      } else {
        // 추가: 새 엔트리 추가
        _entries = [..._entries, result];
      }
    });
    await _saveEntries();
  }

  void _handleBack() {
    if (context.canPop()) {
      context.pop();
      return;
    }
    context.goNamed(RouteNames.records);
  }

  // ── 헬퍼 ──────────────────────────────────────────────────────────────────

  String _formatTimeOfDay(TimeOfDay time) {
    final isAM = time.hour < 12;
    final hour = time.hour == 0
        ? 12
        : (time.hour > 12 ? time.hour - 12 : time.hour);
    final minute = time.minute.toString().padLeft(2, '0');
    final l10n = AppLocalizations.of(context);
    final period = isAM ? l10n.datetime_am : l10n.datetime_pm;
    return '$period $hour:$minute';
  }

  String _formatDate(DateTime date, AppLocalizations l10n) {
    final weekdays = [
      l10n.datetime_weekday_mon,
      l10n.datetime_weekday_tue,
      l10n.datetime_weekday_wed,
      l10n.datetime_weekday_thu,
      l10n.datetime_weekday_fri,
      l10n.datetime_weekday_sat,
      l10n.datetime_weekday_sun,
    ];
    final weekday = weekdays[date.weekday - 1];
    return l10n.datetime_dateFormat(date.year, date.month, date.day, weekday);
  }

  // ── 빌드 ──────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    ref.listen<_ActivePetKey>(
      activePetProvider.select(_activePetKey),
      (_, next) => _onActivePetChanged(next),
    );
    final l10n = AppLocalizations.of(context);
    final hasAnyData = _entries.isNotEmpty;
    final currentEntries = _showServing ? _servingEntries : _eatingEntries;

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: AppColors.nearBlack),
          onPressed: _handleBack,
        ),
        centerTitle: true,
        title: Text(
          l10n.food_title,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.nearBlack,
            letterSpacing: -0.45,
          ),
        ),
      ),
      body: AnimatedSwitcher(
        duration: AppDurations.of(context, AppDurations.normal),
        switchInCurve: AppCurves.enter,
        child: _isLoading
            ? KeyedSubtree(
                key: const ValueKey('food-loading'),
                child: AppLoading.fullPage(),
              )
            : SafeArea(
              key: const ValueKey('food-content'),
              top: false,
              child: SingleChildScrollView(
                controller: _scrollController,
                padding: const EdgeInsets.fromLTRB(32, 16, 32, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    // ── 날짜 선택 pill ────────────────────────────────────
                    Semantics(
                      button: true,
                      label: AppLocalizations.of(context).a11y_selectDate,
                      child: GestureDetector(
                      onTap: _pickDate,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 18,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          border: Border.all(color: AppColors.gray300),
                          borderRadius: BorderRadius.circular(24),
                        ),
                        child: Text(
                          _formatDate(_selectedDate, l10n),
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: AppColors.textSecondary,
                            letterSpacing: -0.35,
                          ),
                        ),
                      ),
                    ),
                    ),
                    const SizedBox(height: 24),

                    // ── 요약 영역 ─────────────────────────────────────────
                    Align(
                      alignment: Alignment.centerLeft,
                      child: Text(
                        l10n.food_routine,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.nearBlack,
                          letterSpacing: -0.35,
                        ),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SvgPicture.asset(
                      'assets/images/home_vector/eat.svg',
                      width: 72,
                      height: 72,
                      colorFilter: ColorFilter.mode(
                        hasAnyData ? AppColors.brandPrimary : AppColors.gray300,
                        BlendMode.srcIn,
                      ),
                    ),
                    const SizedBox(height: 16),
                    _buildSummaryRow(l10n),
                    const SizedBox(height: 24),

                    // ── 배식/취식 토글 ────────────────────────────────────
                    _buildTypeToggle(l10n),
                    const SizedBox(height: 16),

                    // ── 기록 리스트 ───────────────────────────────────────
                    AnimatedSwitcher(
                      duration:
                          AppDurations.of(context, AppDurations.quick),
                      child: currentEntries.isEmpty
                          ? const SizedBox(
                              key: ValueKey('food-entries-empty'),
                              width: double.infinity,
                            )
                          : Column(
                              key: ValueKey(
                                'food-entries-${_showServing ? 'serving' : 'eating'}',
                              ),
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                ...currentEntries
                                    .map((entry) => _buildEntryCard(entry)),
                                const SizedBox(height: 8),
                              ],
                            ),
                    ),

                    // ── 기록 추가 버튼 ────────────────────────────────────
                    DashedBorder(
                      key: _addButtonKey,
                      radius: 16,
                      color: AppColors.lightGray,
                      strokeWidth: 1,
                      dashWidth: 6,
                      dashGap: 4,
                      child: InkWell(
                        onTap: () {
                          if (!_showServing && !_canAddEating()) return;
                          _openEntryModal();
                        },
                        child: Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          color: Colors.white,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Container(
                                width: 20,
                                height: 20,
                                decoration: const BoxDecoration(
                                  color: AppColors.gray200,
                                  shape: BoxShape.circle,
                                ),
                                child: const Icon(
                                  Icons.add,
                                  size: 14,
                                  color: AppColors.warmGray,
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _showServing
                                    ? l10n.diet_addServing
                                    : l10n.diet_addEating,
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w500,
                                  color: AppColors.textSecondary,
                                  letterSpacing: -0.35,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 32),

                    // ── 저장 버튼 ─────────────────────────────────────────
                    Semantics(
                      button: true,
                      label: l10n.common_save,
                      child: GestureDetector(
                      key: _saveButtonKey,
                      onTap: () async {
                        final saved = await _saveEntries();
                        if (!saved || !context.mounted) return;
                        AppSnackBar.success(
                          context,
                          message: l10n.snackbar_saved,
                        );
                      },
                      child: Container(
                        height: 56,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(16),
                          gradient: const LinearGradient(
                            begin: Alignment.centerLeft,
                            end: Alignment.centerRight,
                            colors: [AppColors.brandPrimary, AppColors.brandDark],
                          ),
                        ),
                        child: Center(
                          child: Text(
                            l10n.common_save,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                              letterSpacing: -0.4,
                            ),
                          ),
                        ),
                      ),
                    ),
                    ),
                  ],
                ),
              ),
            ),
      ),
    );
  }

  // ── 요약 행 (배식량 | 취식량 | 취식률) ────────────────────────────────────

  Widget _buildSummaryRow(AppLocalizations l10n) {
    final hasData = _entries.isNotEmpty;
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildSummaryItem(
          label: l10n.diet_totalServed,
          value: '${_totalServed.toStringAsFixed(0)}g',
          hasData: _servingEntries.isNotEmpty,
        ),
        _buildSummaryDivider(),
        _buildSummaryItem(
          label: l10n.diet_totalEaten,
          value: '${_totalEaten.toStringAsFixed(0)}g',
          hasData: _eatingEntries.isNotEmpty,
        ),
        _buildSummaryDivider(),
        _buildSummaryItem(
          label: l10n.diet_eatingRate,
          value: l10n.diet_eatingRateValue(_eatingRatePercent),
          hasData: hasData,
          isHighlight: _eatingRatePercent >= 80,
        ),
      ],
    );
  }

  Widget _buildSummaryItem({
    required String label,
    required String value,
    required bool hasData,
    bool isHighlight = false,
  }) {
    return Column(
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
            color: AppColors.mediumGray,
            letterSpacing: -0.2,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: hasData
                ? (isHighlight ? AppColors.brandPrimary : AppColors.nearBlack)
                : AppColors.gray400,
            letterSpacing: -0.45,
          ),
        ),
      ],
    );
  }

  Widget _buildSummaryDivider() {
    return Container(
      height: 32,
      width: 1,
      margin: const EdgeInsets.symmetric(horizontal: 20),
      color: AppColors.gray300,
    );
  }

  // ── 배식/취식 토글 ─────────────────────────────────────────────────────────

  Widget _buildTypeToggle(AppLocalizations l10n) {
    return Container(
      key: _dietToggleKey,
      decoration: BoxDecoration(
        color: AppColors.gray100,
        borderRadius: BorderRadius.circular(24),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildToggleButton(
            text: l10n.diet_serving,
            isActive: _showServing,
            onTap: () => setState(() => _showServing = true),
          ),
          _buildToggleButton(
            text: l10n.diet_eating,
            isActive: !_showServing,
            onTap: () => setState(() => _showServing = false),
          ),
        ],
      ),
    );
  }

  Widget _buildToggleButton({
    required String text,
    required bool isActive,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      label: text,
      child: GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: AppDurations.of(context, AppDurations.feedback),
        curve: AppCurves.enter,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? AppColors.brandPrimary : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(
          text,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: isActive ? Colors.white : AppColors.mediumGray,
          ),
        ),
      ),
    ),
    );
  }

  // ── 기록 카드 ──────────────────────────────────────────────────────────────

  Widget _buildEntryCard(DietEntry entry) {
    final editable = entry.mealId == null;
    return Semantics(
      button: editable,
      label: editable
          ? AppLocalizations.of(context).a11y_editFoodRecord
          : null,
      child: GestureDetector(
      onTap: editable ? () => _openEntryModal(existing: entry) : null,
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: AppColors.gray300),
        ),
        child: Row(
          children: [
            // 시간 표시
            if (entry.hasTime) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: AppColors.gray100,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  entry.formatTime(
                    am: AppLocalizations.of(context).datetime_am,
                    pm: AppLocalizations.of(context).datetime_pm,
                  ),
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w500,
                    color: AppColors.mediumGray,
                    letterSpacing: -0.3,
                  ),
                ),
              ),
              const SizedBox(width: 10),
            ],
            // 음식 이름
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    entry.foodName,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.nearBlack,
                      letterSpacing: -0.35,
                    ),
                  ),
                  if (entry.memo != null && entry.memo!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      entry.memo!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w400,
                        color: AppColors.mediumGray,
                        letterSpacing: -0.3,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            // 양
            Text(
              '${entry.grams.toStringAsFixed(1)}g',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w700,
                color: AppColors.nearBlack,
                letterSpacing: -0.35,
              ),
            ),
            // 삭제 버튼
            if (editable)
              Semantics(
              button: true,
              label: AppLocalizations.of(context).a11y_deleteFoodRecord,
              child: GestureDetector(
              onTap: () => _deleteEntry(entry),
              child: Container(
                margin: const EdgeInsets.only(left: 8),
                padding: const EdgeInsets.all(4),
                child: const Icon(
                  Icons.close,
                  size: 16,
                  color: AppColors.mediumGray,
                ),
              ),
            ),
            ),
          ],
        ),
      ),
    ),
    );
  }

  // ── 라디오 옵션 ────────────────────────────────────────────────────────────

  Widget _buildRadioOption({
    required String label,
    required DietType value,
    required DietType groupValue,
    required ValueChanged<DietType?> onChanged,
  }) {
    final isSelected = value == groupValue;
    return Semantics(
      button: true,
      label: label,
      child: GestureDetector(
      onTap: () => onChanged(value),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(
                color: isSelected
                    ? AppColors.brandPrimary
                    : AppColors.lightGray,
                width: 2,
              ),
            ),
            child: isSelected
                ? Center(
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.brandPrimary,
                      ),
                    ),
                  )
                : null,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 14,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
              color: isSelected ? AppColors.nearBlack : AppColors.mediumGray,
              letterSpacing: -0.3,
            ),
          ),
        ],
      ),
    ),
    );
  }
}
