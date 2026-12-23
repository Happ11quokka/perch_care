import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../models/app_feature.dart';
import '../../models/health_state.dart';
import '../../models/pet.dart';
import '../../models/weight_history.dart';
import '../../models/weight_record.dart';
import '../../providers/today_provider.dart';
import '../feature_switch/feature_switch_view_model.dart';
import 'bird_today_view_model.dart';
import 'consult_birds_view_model.dart';

/// 앵박사가 먼저 건네는 말. 기록에서 본 사실과 다음에 할 일만 말한다.
///
/// 문구는 화면이 [topic]과 [weighedToday]로 고른다. 규칙은 노트 `angbaksa.md`.
class Greeting {
  const Greeting({
    required this.topic,
    this.birds = const [],
    this.weighedToday = false,
    this.weight,
    this.weightDate,
    this.recordsNeeded = 0,
    this.trend,
    this.health,
    this.shelterRecord,
  });

  final GreetingTopic topic;

  /// 말하는 새. 두 마리가 같은 형편일 때만 둘이다.
  final List<Pet> birds;

  /// [birds]가 모두 오늘 체중을 쟀는지.
  final bool weighedToday;

  /// 한 마리일 때 오늘 체중, 안 쟀으면 마지막 체중과 그 날짜.
  final double? weight;
  final DateTime? weightDate;

  /// 평소와 비교하려면 더 필요한 기록 수 ([GreetingTopic.fewRecords]).
  final int recordsNeeded;

  /// 오늘까지의 체중 증감 ([GreetingTopic.weightLoss], [GreetingTopic.weightGain]).
  /// 판정한 방향과 같을 때만 있다.
  final WeightTrend? trend;

  /// 이 말의 바탕이 된 상태. 무엇을 하면 좋은지를 덧붙이는 데 쓴다.
  final HealthState? health;

  /// 쉼터가 잰 오늘 체중 ([GreetingTopic.shelterWeighed]).
  final WeightRecord? shelterRecord;

  GreetingAction get action => switch (topic) {
        GreetingTopic.noBird => GreetingAction.register,
        // 오늘 이미 쟀어도 다시 잰다.
        GreetingTopic.reweigh => GreetingAction.recordWeight,
        // 체중을 재는 것보다 병원이 먼저다.
        GreetingTopic.noEnergy => GreetingAction.ask,
        _ when !weighedToday => GreetingAction.recordWeight,
        GreetingTopic.shelterWeighed => GreetingAction.continueRecord,
        GreetingTopic.weightLoss ||
        GreetingTopic.weightGain ||
        GreetingTopic.otherChange =>
          GreetingAction.ask,
        _ => GreetingAction.viewRecords,
      };
}

/// 앞에 있을수록 먼저 말한다. 두 마리를 고르면 앞선 쪽 새의 말을 한다.
enum GreetingTopic {
  noBird,

  /// 최근에 기운이 없다고 남겼다.
  noEnergy,
  weightLoss,
  weightGain,

  /// 마지막 측정 하나 때문에 평소와 달라 보인다.
  reweigh,

  /// 먹이나 기운 기록이 평소와 다르거나, 무엇이 달라졌는지 모른다.
  otherChange,

  /// 오늘 체중을 쉼터가 쟀고 사료가 남았다.
  shelterWeighed,

  /// 체중을 한 번도 안 쟀다.
  noWeight,

  /// 아래는 오늘 쟀는지에 따라 말이 달라진다. 안 쟀으면 재자는 말뿐이다.
  growing,
  fewRecords,
  usual,

  /// 상태를 모른다(오프라인, 아직 서버에 닿지 않은 기록).
  unknown;

  /// 건강 상태로 정한 말이다. "진단이 아니에요"를 함께 보여 준다.
  bool get isComparison => switch (this) {
        weightLoss || weightGain || reweigh || otherChange || usual => true,
        _ => false,
      };

  bool get _needsAttention =>
      index >= noEnergy.index && index <= otherChange.index;
}

enum GreetingAction { register, recordWeight, continueRecord, viewRecords, ask }

/// [days]일 전 기록보다 [grams]만큼 달라졌다. 줄었으면 음수.
typedef WeightTrend = ({int days, double grams});

/// 고른 새에게 맞는 첫 마디. 아직 기록을 확인하는 중이면 null이다.
final greetingProvider = Provider.autoDispose<Greeting?>((ref) {
  final birds = ref.watch(consultBirdsViewModelProvider);
  if (!birds.known) return null;
  if (birds.selected.isEmpty) {
    return const Greeting(topic: GreetingTopic.noBird);
  }

  final today = ref.watch(todayProvider);
  final greetings = <Greeting>[];
  for (final bird in birds.selected) {
    final records = ref.watch(birdTodayViewModelProvider(bird.id)).valueOrNull;
    // 쉼터 스위치가 꺼지면 쉼터가 잰 것도 다른 체중처럼 말한다.
    final shelterOn = records?.shelterWeighedFoodLeft == true &&
        ref.watch(featureEnabledProvider(AppFeature.shelter));
    final greeting = records == null
        ? null
        : greetingFor(bird, records, today, shelterOn: shelterOn);
    if (greeting == null) return null;
    greetings.add(greeting);
  }
  return greetings.length == 1 ? greetings.single : _together(greetings);
});

/// 한 마리에게 맞는 말. 오늘 쟀는지 아직 알 수 없으면 null이다.
Greeting? greetingFor(
  Pet bird,
  BirdToday records,
  DateTime today, {
  bool shelterOn = false,
}) {
  final weights = records.weights;
  final weighed = weights.on(today);
  // 다른 기기나 쉼터에서 쟀을 수 있다. 확인하기 전에 "안 쟀어요"라고 하지 않는다.
  if (weighed == null && !records.checkedServer) return null;

  final health = records.health;
  var topic = _topic(weights, health);
  // 살펴볼 것이 있으면 그 말을 먼저 한다.
  if (shelterOn &&
      records.shelterWeighedFoodLeft &&
      weighed?.source == 'shelter' &&
      !topic._needsAttention) {
    topic = GreetingTopic.shelterWeighed;
  }
  final trend = weighed == null ? null : _trend(weights, today);
  final wanted = switch (topic) {
    GreetingTopic.weightLoss => -1,
    GreetingTopic.weightGain => 1,
    _ => 0,
  };
  final last = weighed ?? weights.before(today);
  return Greeting(
    topic: topic,
    birds: [bird],
    weighedToday: weighed != null,
    weight: last?.weight,
    weightDate: last?.date,
    recordsNeeded: health?.recordsNeeded ?? 0,
    health: topic._needsAttention ? health : null,
    trend: wanted != 0 && trend?.grams.sign == wanted ? trend : null,
    shelterRecord: topic == GreetingTopic.shelterWeighed ? weighed : null,
  );
}

GreetingTopic _topic(WeightHistory weights, HealthState? health) {
  if (health?.change == HealthChange.noEnergy) return GreetingTopic.noEnergy;
  if (weights.isEmpty) return GreetingTopic.noWeight;
  return switch (health?.message) {
    HealthMessage.reweigh => GreetingTopic.reweigh,
    HealthMessage.changed => switch (health!.change) {
        HealthChange.weightLoss => GreetingTopic.weightLoss,
        HealthChange.weightGain => GreetingTopic.weightGain,
        _ => GreetingTopic.otherChange,
      },
    HealthMessage.tracking => GreetingTopic.growing,
    HealthMessage.needRecords => GreetingTopic.fewRecords,
    HealthMessage.stable => GreetingTopic.usual,
    HealthMessage.plannedLoss ||
    HealthMessage.slightlyLighter ||
    null =>
      GreetingTopic.unknown,
  };
}

/// 최근 7일 안에서 가장 앞선 기록과 오늘의 차이. 화면에 보이는 0.1g 단위로 잰다.
WeightTrend? _trend(WeightHistory weights, DateTime today) {
  for (var days = 7; days >= 1; days--) {
    final before =
        weights.on(DateTime(today.year, today.month, today.day - days));
    if (before == null) continue;
    final tenths =
        (weights.on(today)!.weight * 10).round() - (before.weight * 10).round();
    return (days: days, grams: tenths / 10);
  }
  return null;
}

/// 두 마리: 살펴볼 새 → 오늘 안 잰 새 → 쉼터가 재고 사료가 남은 새 → 둘 다 쟀다는 말.
Greeting _together(List<Greeting> greetings) {
  final byTopic = [...greetings]
    ..sort((a, b) => a.topic.index.compareTo(b.topic.index));
  if (byTopic.first.topic._needsAttention) return byTopic.first;

  final notWeighed = [
    for (final g in greetings)
      if (!g.weighedToday) g,
  ];
  if (notWeighed.length == 1) return notWeighed.single;
  if (byTopic.first.topic == GreetingTopic.shelterWeighed) return byTopic.first;
  return Greeting(
    topic: greetings.every((g) => g.topic == GreetingTopic.usual)
        ? GreetingTopic.usual
        : GreetingTopic.unknown,
    birds: [for (final g in greetings) ...g.birds],
    weighedToday: notWeighed.isEmpty,
  );
}

/// 첫 화면의 빠른 질문. 누르면 그 문구를 그대로 묻는다.
enum QuickQuestion {
  weightLess,
  weightMore,
  recordsDiffer,
  growing,
  howToWeigh,
  plucking,
  droppings,
  noEnergy,
  weightNormal,
}

/// [greeting]에 맞는 질문을 앞에 두고 자주 묻는 것으로 채운 네 개.
List<QuickQuestion> quickQuestionsFor(Greeting? greeting) {
  final first = switch (greeting?.topic) {
    GreetingTopic.noEnergy => QuickQuestion.noEnergy,
    GreetingTopic.weightLoss => QuickQuestion.weightLess,
    GreetingTopic.weightGain => QuickQuestion.weightMore,
    GreetingTopic.otherChange => QuickQuestion.recordsDiffer,
    GreetingTopic.growing => QuickQuestion.growing,
    GreetingTopic.reweigh ||
    GreetingTopic.noWeight ||
    GreetingTopic.fewRecords =>
      QuickQuestion.howToWeigh,
    _ => null,
  };
  final hasNoWeight = greeting?.topic == GreetingTopic.noBird ||
      greeting?.topic == GreetingTopic.noWeight;
  return {
    if (first != null) first,
    QuickQuestion.plucking,
    QuickQuestion.droppings,
    QuickQuestion.noEnergy,
    if (!hasNoWeight) QuickQuestion.weightNormal,
  }.take(4).toList();
}
