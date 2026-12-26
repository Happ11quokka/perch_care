import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../api/api_client.dart';
import '../api/token_service.dart';
import '../daily_record/daily_record_service.dart';
import '../food/food_record_service.dart';
import '../food/meal_service.dart';
import '../food/registered_food_service.dart';
import '../pet/pet_service.dart';
import '../water/water_record_service.dart';
import '../weight/weight_service.dart';

/// 서버로 보낼 기록을 기기에 쌓아 두고 보내는 큐.
///
/// - 항목마다 기록한 사용자를 표시하고, 지금 로그인한 사용자의 것만 보낸다.
///   로그아웃해도 지우지 않고 그 사용자가 다시 로그인하면 보낸다.
/// - 연결 문제로 못 보낸 것은 횟수를 세지 않고 기다렸다가 다시 보낸다.
/// - 보내는 때: 앱 시작, 로그인, 앱으로 돌아올 때, 새 기록이 들어올 때, 실패 뒤 잠시 후.
class SyncService with WidgetsBindingObserver {
  static final SyncService instance = SyncService._();
  SyncService._();

  static const _queueKey = 'sync_queue';
  static const _deadLetterKey = 'sync_dead_letter';
  static const _maxRetries = 5;
  static const _maxTotalRetries = 20; // 전체 세션 합산 최대 재시도

  /// 한 항목이 이어서 이만큼 막히면 그 뒤의 것부터 보낸다.
  static const _stallsToPassOver = 3;
  static const _maxStuck = 3;
  static const defaultEntityId = 'default';

  /// 체중 측정의 저장, 수정, 삭제. entityId는 측정 ID이고 한 측정은 큐에 한 항목만 있다.
  /// 저장이면 payload는 `POST /pets/{id}/weight-measurements/`의 본문이다. [editedKey]가
  /// 있으면 PATCH의 본문이고, [deletedKey]가 있으면 `deleted_at`만 있는 삭제다.
  static const weightMeasurementType = 'weight_measurement';

  /// 끼니의 저장, 수정, 삭제. [weightMeasurementType]과 같은 방식이고 주소는
  /// `/pets/{id}/meals/`다.
  static const mealType = 'meal';

  /// 하루 기록의 기운과 메모. payload는 `PATCH /pets/{id}/daily-records/by-date/{date}`의
  /// 본문이고 entityId는 저장할 때마다 새로 만든 ID다.
  static const dailyNoteType = 'daily_note';

  /// 등록한 사료. payload는 `POST /registered-foods/`의 본문이거나 [deletedKey]만 있는
  /// 삭제다. 새에 딸리지 않아 petId는 [noPet], 날짜는 [noDate]다.
  static const registeredFoodType = 'registered_food';
  static const deletedKey = 'deleted';
  static const editedKey = 'edited';
  static const noPet = '';
  static const noDate = '';

  static String dateKey(DateTime date) =>
      date.toIso8601String().split('T').first;

  /// 펫별 초기 동기화 완료 키
  static const uploadedKeyPrefix = 'sync_initial_done_';
  String _initialSyncKey(String petId) => '$uploadedKeyPrefix$petId';
  static const defaultMigratedKey = 'sync_default_migrated';

  List<SyncItem> _queue = [];
  List<SyncItem> _deadLetter = [];
  Future<void>? _processing;
  bool _processAgain = false;
  bool _listening = false;

  static const _firstRetryDelay = Duration(seconds: 30);
  static const _maxRetryDelay = Duration(minutes: 5);
  Duration _retryDelay = _firstRetryDelay;
  Timer? _retryTimer;

  /// 지금 로그인한 사용자의 항목인지. 표시가 없는 것은 이 기능이 생기기 전에 쌓인
  /// 항목이라, 이 사용자의 새가 아니라고 확인되기 전까지는 이 사용자의 것으로 본다.
  ///
  /// 로그인이 풀렸으면 마지막으로 로그인했던 사용자다. 다시 로그인할 때까지 보내지는 않는다.
  bool _isMine(SyncItem item) {
    final user = TokenService.instance.ownerId;
    return item.userId == null
        ? !item.notOwnedBy.contains(user)
        : item.userId == user;
  }

  /// 쌓아 둔 기록을 서버로 보낼 때마다 바뀐다. 서버가 계산하는 값을 다시 읽을 때다.
  ValueListenable<int> get recordsArrived => _recordsArrived;
  final _recordsArrived = ValueNotifier<int>(0);

  /// 진단용: dead-letter 큐에 쌓인 아이템 목록
  List<SyncItem> get deadLetterItems => List.unmodifiable(_deadLetter);

  /// 앱 시작 시 호출: SharedPreferences에서 큐 로드 + 라이프사이클 옵저버 등록
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getStringList(_queueKey) ?? [];
    _queue = raw
        .map((json) {
          try {
            return SyncItem.fromJson(jsonDecode(json));
          } catch (_) {
            return null;
          }
        })
        .whereType<SyncItem>()
        .toList();
    // 새 세션이므로 retryCount 리셋 — 매 앱 시작마다 재시도 기회 부여
    for (final item in _queue) {
      item.retryCount = 0;
    }

    // dead-letter 큐 로드 (silent drop 방지용 보관함)
    final deadRaw = prefs.getStringList(_deadLetterKey) ?? [];
    _deadLetter = deadRaw
        .map((json) {
          try {
            return SyncItem.fromJson(jsonDecode(json));
          } catch (_) {
            return null;
          }
        })
        .whereType<SyncItem>()
        .toList();
    await _restoreFromReleasedApp(prefs);

    if (!_listening) {
      _listening = true;
      WidgetsBinding.instance.addObserver(this);
      TokenService.instance.currentUserId.addListener(processQueue);
    }

    if (kDebugMode) {
      debugPrint(
        '[SyncService] Loaded ${_queue.length} pending items '
        '(dead-letter: ${_deadLetter.length})',
      );
    }
  }

  /// 출시된 앱은 연결이 안 된 것까지 세어 스무 번이면 보관함으로 옮기고 다시 보내지
  /// 않았다. 그런 기록을 큐로 되돌린다. 이 앱이 옮긴 것에는 사용자가 적혀 있다.
  /// 큐에 같은 기록이 있으면 그 뒤에 다시 적은 것이라 보관함의 옛 값은 버린다.
  Future<void> _restoreFromReleasedApp(SharedPreferences prefs) async {
    final old = _deadLetter
        .where(
          (item) =>
              item.userId == null &&
              const {'food', 'water', 'weight'}.contains(item.type),
        )
        .toList();
    final replaced = old
        .where((item) => _queue.any(item._isSameRecordAs))
        .toList();
    final unsent = old
        .where(
          (item) => !replaced.contains(item) && _isLatestOnPhone(prefs, item),
        )
        .toList();
    if (replaced.isEmpty && unsent.isEmpty) return;
    for (final item in unsent) {
      item
        ..retryCount = 0
        ..totalRetryCount = 0
        ..restored = true;
    }
    _deadLetter.removeWhere(
      (item) => replaced.contains(item) || unsent.contains(item),
    );
    _queue.insertAll(0, unsent);
    await _persist();
    await _persistDeadLetter();
  }

  /// 사료와 물은 하루치를 통째로 바꾸므로, 그 뒤에 다시 적은 날이면 옛 값으로 덮지 않는다.
  bool _isLatestOnPhone(SharedPreferences prefs, SyncItem item) {
    final date = DateTime.tryParse(item.date);
    if (item.type == 'weight' || date == null) return true;
    final kept = prefs.getString(
      '${item.type}_${item.petId}_${date.year}-${date.month}-${date.day}',
    );
    if (kept == null) return true;
    if (item.type == 'food') return kept == item.payload['entriesJson'];
    try {
      final water = jsonDecode(kept) as Map<String, dynamic>;
      return water['totalMl'] == item.payload['totalMl'] &&
          water['count'] == item.payload['count'];
    } catch (_) {
      return true;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _retryDelay = _firstRetryDelay;
      processQueue();
    } else if (state == AppLifecycleState.paused) {
      _retryTimer?.cancel();
    }
  }

  /// 지금 로그인한 사용자의 기록 중 아직 서버에 없는 것의 수. 누가 기록했는지 확인하지 못한
  /// 옛 항목은 다른 사람의 것일 수 있어 세지 않는다.
  int get pendingCount =>
      _queue.where((item) => item.userId != null && _isMine(item)).length;

  /// 특정 type+petId의 모든 pending 항목 반환. petId를 빼면 모든 새의 것이다.
  List<SyncItem> getPendingItems(String type, [String? petId]) {
    return _queue
        .where(
          (item) =>
              item.type == type &&
              (petId == null || item.petId == petId) &&
              _isMine(item),
        )
        .toList();
  }

  /// 이 기록의 저장이 아직 큐에 있으면 그 항목. 고칠 때 새 값을 여기에 합쳐 한 번에 보낸다.
  SyncItem? unsentCreate(String type, String petId, String entityId) =>
      getPendingItems(type, petId)
          .where((i) => i.entityId == entityId && !i.isEdit && !i.isDelete)
          .firstOrNull;

  /// 큐에 아이템 추가
  Future<void> enqueue(SyncItem item) async {
    item.userId ??= TokenService.instance.ownerId;
    // 같은 type+petId+date+entityId 조합이 있으면 그 자리에서 최신 것으로 교체
    // 체중은 같은 날 여러 건이 있으므로 entityId(측정 ID)로 구분
    final at = _queue.indexWhere(item._isSameRecordAs);
    at < 0 ? _queue.add(item) : _queue[at] = item;
    await _persist();
    _scheduleRetry();
    if (kDebugMode) {
      debugPrint(
        '[SyncService] Enqueued: ${item.type} ${item.date} (entity: ${item.entityId})',
      );
    }
  }

  /// 회원 탈퇴 때 이 사용자의 보내지 않은 기록을 지운다. 누가 기록했는지 모르는 옛 항목은
  /// 이 사용자의 새([petIds])의 것만 지운다.
  Future<void> discardUser(String user, {required Set<String> petIds}) async {
    bool theirs(SyncItem item) =>
        item.userId == user ||
        (item.userId == null && petIds.contains(item.petId));
    _queue.removeWhere(theirs);
    _deadLetter.removeWhere(theirs);
    await _persist();
    await _persistDeadLetter();
  }

  /// 지운 새의 보내지 않은 기록을 버린다.
  Future<void> discardPet(String petId) async {
    _queue.removeWhere((item) => item.petId == petId);
    _deadLetter.removeWhere((item) => item.petId == petId);
    await _persist();
    await _persistDeadLetter();
  }

  /// 이미 서버에 있는 것으로 확인된 항목을 큐에서 뺀다.
  Future<void> removeArrived(Iterable<SyncItem> items) async {
    final before = _queue.length;
    _queue.removeWhere(items.toSet().contains);
    if (_queue.length != before) await _persist();
  }

  /// 큐를 차례로 서버에 보낸다. 보내는 중에 부르면 끝난 뒤 한 번 더 훑는다.
  Future<void> processQueue() {
    _processAgain = true;
    return _processing ??= _processUntilIdle();
  }

  Future<void> _processUntilIdle() async {
    try {
      while (_processAgain) {
        _processAgain = false;
        await _drain();
      }
    } finally {
      _processing = null;
    }
  }

  Future<void> _drain() async {
    _retryTimer?.cancel();
    final user = TokenService.instance.userId;
    if (user == null) return;

    var sent = false;
    final stuck = <SyncItem>[];
    // 이 항목만 계속 막히면 다음에 보내고 나머지를 이어서 보낸다. 여럿이 막히면 연결 탓이다.
    bool passOver(SyncItem item) {
      if (++item.stalls < _stallsToPassOver) return false;
      stuck.add(item);
      return stuck.length < _maxStuck;
    }

    for (final item in List.of(_queue)) {
      // 보내는 동안 로그아웃하거나 다른 계정으로 바뀌면 멈춘다.
      if (TokenService.instance.userId != user) break;
      if (!_queue.contains(item) || !_isMine(item)) continue;
      if (item.retryCount >= _maxRetries) continue;
      if (stuck.any((earlier) => earlier._goesBefore(item))) continue;

      try {
        final outcome = await _send(item, user);
        if (outcome == _Sent.later) continue;
        sent = sent || outcome == _Sent.ok;
        _queue.remove(item);
      } on ApiException catch (e) {
        if (_isTemporary(e.statusCode)) {
          // 401과 429는 다른 항목도 똑같이 막힌다.
          if (!const {401, 429}.contains(e.statusCode) && passOver(item)) {
            continue;
          }
          break;
        }
        if (const {400, 409, 422}.contains(e.statusCode)) {
          await _moveToDeadLetter(item); // 다시 보내도 같은 답이 온다
        } else {
          item.retryCount++;
          item.totalRetryCount++;
          if (item.totalRetryCount >= _maxTotalRetries) {
            await _moveToDeadLetter(item);
          }
        }
        _log('refused (${e.statusCode})', item);
      } on Error {
        // 저장된 내용이 깨져서 보낼 수 없다.
        await _moveToDeadLetter(item);
        _log('unreadable', item);
      } catch (e) {
        // 연결 문제. 나머지도 못 보내니 기다린다.
        _log('waiting for connection: $e', item);
        if (e is TimeoutException && passOver(item)) continue;
        break;
      }
      await _persist();
    }
    await _persist();

    if (sent) {
      _retryDelay = _firstRetryDelay;
      _recordsArrived.value++;
    }
    _scheduleRetry();
  }

  /// 보낼 것이 남아 있으면 잠시 뒤 다시 보낸다. 실패가 이어질수록 간격을 늘린다.
  void _scheduleRetry() {
    if (TokenService.instance.userId == null) return;
    if (_retryTimer?.isActive ?? false) return;
    if (!_queue.any((i) => _isMine(i) && i.retryCount < _maxRetries)) return;
    _retryTimer = Timer(_retryDelay, processQueue);
    final next = _retryDelay * 2;
    _retryDelay = next > _maxRetryDelay ? _maxRetryDelay : next;
  }

  /// 기록이 아니라 서버나 로그인 상태의 문제라서 횟수를 세지 않는 응답.
  bool _isTemporary(int status) =>
      const {401, 408, 429, 502, 503, 504}.contains(status);

  Future<void> _moveToDeadLetter(SyncItem item) async {
    item.userId ??= TokenService.instance.userId;
    _queue.remove(item);
    _deadLetter.add(item);
    await _persistDeadLetter();
  }

  void _log(String what, SyncItem item) {
    if (kDebugMode) debugPrint('[SyncService] $what: ${item.type} ${item.date}');
  }

  /// 최초 1회: 로컬 SharedPreferences의 food/water 데이터를 서버로 업로드
  Future<void> syncLocalRecordsIfNeeded(String petId) async {
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_initialSyncKey(petId)) == true) return;

    // default 키는 1회만 처리 (여러 펫 순회 시 중복 방지)
    final defaultAlreadyMigrated = prefs.getBool(defaultMigratedKey) == true;

    if (kDebugMode) {
      debugPrint(
        '[SyncService] Starting initial local→server sync for pet: $petId (defaultMigrated: $defaultAlreadyMigrated)',
      );
    }
    int synced = 0;
    int failed = 0;

    final allKeys = prefs.getKeys();

    // Food 기록 동기화
    final foodKeys = allKeys.where(
      (k) => k.startsWith('food_') && !k.startsWith('food_names_'),
    );
    for (final key in foodKeys) {
      try {
        final raw = prefs.getString(key);
        if (raw == null) continue;
        final entries = jsonDecode(raw) as List;
        if (entries.isEmpty) continue;

        // 키에서 petId와 date 추출: food_{petId}_{date}
        final parts = key.split('_');
        if (parts.length < 3) continue;
        final keyPetId = parts[1];
        final dateStr = parts.sublist(2).join('-'); // year-month-day

        // default 키는 이미 처리됐으면 스킵
        if (keyPetId == 'default' && defaultAlreadyMigrated) continue;
        // 해당 펫 또는 default 키만 처리
        if (keyPetId != petId && keyPetId != 'default') continue;

        final dateParts = dateStr.split('-');
        if (dateParts.length != 3) continue;
        final date = DateTime(
          int.parse(dateParts[0]),
          int.parse(dateParts[1]),
          int.parse(dateParts[2]),
        );

        double totalEaten = 0;
        double totalServed = 0;
        int count = entries.length;
        for (final e in entries) {
          final grams = (e['grams'] as num?)?.toDouble() ?? 0;
          final type = e['type'] as String?;
          if (type == 'eating') {
            totalEaten += grams;
          } else {
            totalServed += grams;
          }
        }

        await FoodRecordService.instance.upsert(
          petId: keyPetId == 'default' ? petId : keyPetId,
          recordedDate: date,
          totalGrams: totalEaten,
          targetGrams: totalServed,
          count: count,
          entriesJson: jsonEncode(entries),
        );
        synced++;
      } catch (e) {
        failed++;
        if (kDebugMode) {
          debugPrint('[SyncService] Food sync failed for $key: $e');
        }
      }
    }

    // Water 기록 동기화
    final waterKeys = allKeys.where((k) => k.startsWith('water_'));
    for (final key in waterKeys) {
      try {
        final raw = prefs.getString(key);
        if (raw == null) continue;
        final data = jsonDecode(raw) as Map<String, dynamic>;

        final parts = key.split('_');
        if (parts.length < 3) continue;
        final keyPetId = parts[1];
        final dateStr = parts.sublist(2).join('-');

        // default 키는 이미 처리됐으면 스킵
        if (keyPetId == 'default' && defaultAlreadyMigrated) continue;
        if (keyPetId != petId && keyPetId != 'default') continue;

        final dateParts = dateStr.split('-');
        if (dateParts.length != 3) continue;
        final date = DateTime(
          int.parse(dateParts[0]),
          int.parse(dateParts[1]),
          int.parse(dateParts[2]),
        );

        final totalMl = (data['totalMl'] as num?)?.toDouble() ?? 0;
        final count = (data['count'] as num?)?.toInt() ?? 1;

        await WaterRecordService.instance.upsert(
          petId: keyPetId == 'default' ? petId : keyPetId,
          recordedDate: date,
          totalMl: totalMl,
          targetMl: totalMl, // 로컬에 targetMl 없으면 totalMl로 대체
          count: count,
        );
        synced++;
      } catch (e) {
        failed++;
        if (kDebugMode) {
          debugPrint('[SyncService] Water sync failed for $key: $e');
        }
      }
    }

    // Weight 자동 마이그레이션은 의도적으로 제외.
    // local_weight_records에는 서버에서 내려받은 캐시도 함께 섞여 있어
    // production 첫 실행 시 전체 재업로드를 수행하면 중복 생성 위험이 있다.
    // weight는 명시적 offline queue(processQueue) 경로만 서버 재전송 대상으로 취급한다.

    // 실패가 있으면 완료 마킹하지 않음 — 다음 앱 시작 시 재시도
    if (failed > 0) {
      if (kDebugMode) {
        debugPrint(
          '[SyncService] Initial sync partial: $synced synced, $failed failed — will retry next launch',
        );
      }
    } else {
      await prefs.setBool(_initialSyncKey(petId), true);
      // default 키도 처리 완료 마킹 (첫 번째 펫 순회 시)
      if (!defaultAlreadyMigrated) {
        await prefs.setBool(defaultMigratedKey, true);
      }
      if (kDebugMode) {
        debugPrint(
          '[SyncService] Initial sync complete: $synced records synced',
        );
      }
    }
  }

  Future<_Sent> _send(SyncItem item, String user) async {
    if (item.type == registeredFoodType) {
      // 새에 딸리지 않아 누구 것인지 확인할 길이 없다.
      if (item.userId == null) return _Sent.later;
      final foods = RegisteredFoodService.instance;
      if (item.isDelete) {
        await foods.delete(item.entityId);
      } else {
        await foods.post(item.payload);
      }
      return _Sent.ok;
    }

    // 새가 있는지 먼저 본다. 저장 요청의 404만으로는 새가 없는 것인지 알 수 없다.
    final pet = await PetService.instance.getPetById(item.petId);
    if (item.userId != null) {
      if (pet == null) return _Sent.dropped; // 지운 새의 기록
    } else if (pet?.userId == user) {
      item.userId = user;
    } else {
      // 누구 것인지 모르는 옛 항목이고 이 사용자의 새가 아니다. 남겨 둔다.
      item.notOwnedBy.add(user);
      return _Sent.later;
    }
    // 새를 확인하는 동안 계정이 바뀌었으면 보내지 않는다.
    if (TokenService.instance.userId != user) return _Sent.later;

    final date = DateTime.tryParse(item.date);
    if (date == null) throw StateError('Unreadable date: ${item.date}');

    switch (item.type) {
      case 'food':
        await FoodRecordService.instance.upsert(
          petId: item.petId,
          recordedDate: date,
          totalGrams: (item.payload['totalGrams'] as num?)?.toDouble() ?? 0,
          targetGrams: (item.payload['targetGrams'] as num?)?.toDouble() ?? 0,
          count: (item.payload['count'] as num?)?.toInt() ?? 1,
          entriesJson: item.payload['entriesJson'] as String?,
        );
        break;
      case 'water':
        await WaterRecordService.instance.upsert(
          petId: item.petId,
          recordedDate: date,
          totalMl: (item.payload['totalMl'] as num?)?.toDouble() ?? 0,
          targetMl: (item.payload['targetMl'] as num?)?.toDouble() ?? 0,
          count: (item.payload['count'] as num?)?.toInt() ?? 1,
        );
        break;
      case weightMeasurementType:
        await _unlessGone(item, () => WeightService.instance.send(item));
        break;
      case mealType:
        await _unlessGone(item, () => MealService.instance.send(item));
        break;
      case dailyNoteType:
        await DailyRecordService.instance
            .patchNote(item.petId, item.date, item.payload);
        break;
      case 'weight':
        // 이전 버전 앱이 쌓은 항목. 이미 도착했을 수 있어, 같은 날 같은 시각을
        // 한 측정으로 보는 기존 API로 보낸다. 보관함에서 되돌린 것은 그 뒤에 같은
        // 시각으로 다시 적어 보낸 값이 서버에 있을 수 있어 먼저 확인한다.
        if (item.restored) {
          final bool saved;
          try {
            saved = await WeightService.instance.hasMeasurementAt(
              item.petId,
              item.date,
              item.payload['recordedHour'] as int?,
              item.payload['recordedMinute'] as int?,
            );
          } on ApiException {
            return _Sent.later; // 확인하지 못하면 덮을 수도 있어 다음에 보낸다
          }
          if (saved) return _Sent.dropped;
        }
        await WeightService.instance.postQueuedByOldApp(
          item.petId,
          item.date,
          item.payload,
        );
        break;
      default:
        throw StateError('Unknown sync type: ${item.type}');
    }
    return _Sent.ok;
  }

  /// 이미 지운 기록에 늦게 도착한 저장이나 수정은 할 일이 없다. 되살리지 않는다.
  Future<void> _unlessGone(SyncItem item, Future<void> Function() send) async {
    try {
      await send();
    } on ApiException catch (e) {
      final gone = e.statusCode == 410 ||
          (e.statusCode == 404 && (item.isEdit || item.isDelete));
      if (!gone) rethrow;
    }
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = _queue.map((item) => jsonEncode(item.toJson())).toList();
    await prefs.setStringList(_queueKey, raw);
  }

  Future<void> _persistDeadLetter() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = _deadLetter.map((item) => jsonEncode(item.toJson())).toList();
    await prefs.setStringList(_deadLetterKey, raw);
  }
}

enum _Sent {
  ok,

  /// 보낼 곳이 없어 버린다.
  dropped,

  /// 이 사용자의 것이 아니거나 아직 보내면 안 되어 큐에 둔다.
  later,
}

/// 동기화 큐 아이템
class SyncItem {
  final String type; // 'food', 'water', 옛 앱의 'weight', SyncService의 ...Type
  final String petId;
  final String date; // YYYY-MM-DD
  final String entityId; // dedup 키 — food/water는 default, 나머지는 기록 ID
  final Map<String, dynamic> payload;
  final DateTime createdAt;
  int retryCount;
  int totalRetryCount; // 전체 세션 누적 재시도 (init에서 리셋 안 함)

  /// 앱을 켠 뒤로 시간 초과나 서버 오류로 못 보낸 횟수. 저장하지 않는다.
  int stalls = 0;

  /// 기록한 사용자. 옛 앱이 쌓은 항목은 null이다.
  String? userId;

  /// [userId]를 모르는 항목이 자기 것이 아니라고 확인된 사용자들.
  final Set<String> notOwnedBy;

  /// 출시된 앱이 포기해 보관함에 있던 것을 되돌렸다. 그 뒤에 적은 것보다 옛 값일 수 있다.
  bool restored;

  SyncItem({
    required this.type,
    required this.petId,
    required this.date,
    required this.payload,
    String? entityId,
    DateTime? createdAt,
    this.retryCount = 0,
    this.totalRetryCount = 0,
    this.userId,
    Set<String>? notOwnedBy,
    this.restored = false,
  }) : entityId = entityId ?? SyncService.defaultEntityId,
       createdAt = createdAt ?? DateTime.now(),
       notOwnedBy = notOwnedBy ?? {};

  bool _isSameRecordAs(SyncItem other) =>
      type == other.type &&
      petId == other.petId &&
      date == other.date &&
      entityId == other.entityId;

  /// 이것이 도착하기 전에 [later]를 보내면 안 되는지. 같은 새의 같은 날은 적은 순서대로
  /// 보내고, 등록한 사료는 그것을 쓴 끼니보다 먼저 보낸다.
  bool _goesBefore(SyncItem later) =>
      (petId == later.petId && date == later.date) ||
      (type == SyncService.registeredFoodType &&
          later.type == SyncService.mealType);

  bool get isDelete => payload[SyncService.deletedKey] == true;
  bool get isEdit => payload[SyncService.editedKey] == true;

  factory SyncItem.fromJson(Map<String, dynamic> json) {
    return SyncItem(
      type: json['type'] as String,
      petId: json['petId'] as String,
      date: json['date'] as String,
      entityId: json['entityId'] as String? ?? SyncService.defaultEntityId,
      payload: Map<String, dynamic>.from(json['payload'] as Map),
      createdAt: DateTime.parse(json['createdAt'] as String),
      retryCount: (json['retryCount'] as num?)?.toInt() ?? 0,
      totalRetryCount: (json['totalRetryCount'] as num?)?.toInt() ?? 0,
      userId: json['userId'] as String?,
      notOwnedBy: {...?(json['notOwnedBy'] as List?)?.cast<String>()},
      restored: json['restored'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
    'type': type,
    'petId': petId,
    'date': date,
    'entityId': entityId,
    'payload': payload,
    'createdAt': createdAt.toIso8601String(),
    'retryCount': retryCount,
    'totalRetryCount': totalRetryCount,
    if (userId != null) 'userId': userId,
    if (notOwnedBy.isNotEmpty) 'notOwnedBy': notOwnedBy.toList(),
    if (restored) 'restored': true,
  };
}
