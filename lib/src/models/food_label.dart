import 'registered_food.dart';

/// 오늘 성분표를 더 읽을 수 없는 까닭. 직접 입력은 언제나 된다.
enum FoodLabelBlock {
  /// 하루 횟수를 다 썼다.
  dailyLimit,

  /// 읽지 못한 사진이 너무 많았다.
  failures;

  static FoodLabelBlock? fromKey(Object? key) => switch (key) {
        null => null,
        'failures' => failures,
        _ => dailyLimit,
      };
}

/// 오늘 성분표를 몇 번 더 읽을 수 있는지. 숫자는 서버가 정한다.
class FoodLabelUsage {
  const FoodLabelUsage({
    required this.dailyLimit,
    required this.remaining,
    this.blocked,
  });

  factory FoodLabelUsage.fromJson(Map<String, dynamic> json) => FoodLabelUsage(
        dailyLimit: json['daily_limit'] as int,
        remaining: json['remaining'] as int,
        blocked: FoodLabelBlock.fromKey(json['blocked']),
      );

  final int dailyLimit;
  final int remaining;
  final FoodLabelBlock? blocked;
}

/// 서버가 성분표 사진에 내린 답. 횟수를 쓰는 것은 [FoodLabelRead]뿐이다.
sealed class FoodLabelReading {
  const FoodLabelReading(this.usage);

  factory FoodLabelReading.fromJson(Map<String, dynamic> json) {
    final usage =
        FoodLabelUsage.fromJson(json['usage'] as Map<String, dynamic>);
    return switch (json['outcome']) {
      'read' => FoodLabelRead(
          usage,
          nutrientsFromJson(json['nutrients'] as Map<String, dynamic>),
        ),
      'unreadable' => FoodLabelUnreadable(usage),
      'limit_reached' => FoodLabelRefused(usage),
      final other => throw FormatException('unknown outcome: $other'),
    };
  }

  final FoodLabelUsage usage;
}

class FoodLabelRead extends FoodLabelReading {
  const FoodLabelRead(super.usage, this.nutrients);

  /// 읽지 못한 성분은 들어 있지 않다.
  final Map<Nutrient, NutrientAmount> nutrients;
}

class FoodLabelUnreadable extends FoodLabelReading {
  const FoodLabelUnreadable(super.usage);
}

class FoodLabelRefused extends FoodLabelReading {
  const FoodLabelRefused(super.usage);
}
