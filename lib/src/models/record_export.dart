/// 내보낼 항목. [memo]는 기운과 메모 두 열이 된다.
enum ExportItem { weight, food, memo, photo }

enum ExportFormat {
  xlsx('application/vnd.openxmlformats-officedocument.spreadsheetml.sheet'),
  csv('text/csv');

  const ExportFormat(this.mimeType);

  final String mimeType;
}

/// 파일에 담을 것. 새 한 마리의 하루가 한 줄이다.
class RecordExportRequest {
  const RecordExportRequest({
    required this.petIds,
    required this.items,
    required this.format,
    this.start,
    this.end,
  });

  final List<String> petIds;
  final Set<ExportItem> items;
  final ExportFormat format;

  /// 기기의 날짜. 둘 다 null이면 전체 기간이다.
  final DateTime? start;
  final DateTime? end;
}

/// 고른 조건에 맞는 기록이 하나도 없다.
class NoRecordsToExport implements Exception {
  const NoRecordsToExport();
}

/// 한 파일에 담기에 기록이 너무 많다.
class TooManyRecordsToExport implements Exception {
  const TooManyRecordsToExport();
}
