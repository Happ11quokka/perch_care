import 'daily_record.dart';

/// 하루에 한 마리마다 남기는 기록. 이 순서로 이어진다.
enum RecordStep { weight, food, memo }

/// 기기에 남겨 둔 한 새의 하루: 기운과 메모, 건너뛴 단계.
class DayProgress {
  const DayProgress({this.note, this.skipped = const {}});

  final DailyRecord? note;

  /// 사용자가 건너뛴 단계. 이 기기에만 남는다.
  final Set<RecordStep> skipped;
}
