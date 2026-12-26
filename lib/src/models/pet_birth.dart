/// 생일을 어디까지 아는지. 이름은 서버의 `birth_precision` 값과 같다.
enum BirthPrecision { day, month, approximate }

/// 생일을 모를 때 고르는 대략적인 나이.
enum ApproximateAge {
  underOne(0, 1),
  oneToThree(1, 3),
  threeOrMore(3, null);

  const ApproximateAge(this.minYears, this.maxYears);

  final int minYears;

  /// null이면 위쪽 끝을 모른다.
  final int? maxYears;
}

/// 새가 태어난 때. 언제나 "태어났을 수 있는 기간"으로 다룬다.
///
/// 대략적인 나이도 개월 수가 아니라 기간으로 저장하므로, 시간이 지나면
/// 나이가 함께 늘어난다.
class PetBirth {
  const PetBirth._(this.precision, this.earliest, this.latest);

  /// 날짜까지 안다.
  factory PetBirth.day(DateTime date) {
    final day = _dateOnly(date);
    return PetBirth._(BirthPrecision.day, day, day);
  }

  /// 연·월만 안다.
  factory PetBirth.month(int year, int month) => PetBirth._(
        BirthPrecision.month,
        DateTime(year, month),
        DateTime(year, month + 1, 0),
      );

  /// [today]에 [age]라고 답했다.
  factory PetBirth.approximate(ApproximateAge age, DateTime today) {
    DateTime yearsBefore(int years) =>
        DateTime(today.year - years, today.month, today.day);
    final maxYears = age.maxYears;
    return PetBirth._(
      BirthPrecision.approximate,
      maxYears == null ? null : yearsBefore(maxYears),
      yearsBefore(age.minYears),
    );
  }

  /// 새 응답에서 읽는다. 생일을 모르면 null.
  /// `birth_precision`이 없으면 출시된 앱에서 고른 날짜다.
  static PetBirth? fromPetJson(Map<String, dynamic> json) {
    DateTime? date(String key) =>
        json[key] == null ? null : DateTime.parse(json[key] as String);

    final birthDate = date('birth_date');
    switch (json['birth_precision']) {
      case 'approximate':
        final latest = date('birth_date_latest');
        if (latest == null) return null;
        return PetBirth._(
          BirthPrecision.approximate,
          date('birth_date_earliest'),
          latest,
        );
      case 'month' when birthDate != null:
        return PetBirth.month(birthDate.year, birthDate.month);
      default:
        return birthDate == null ? null : PetBirth.day(birthDate);
    }
  }

  final BirthPrecision precision;

  /// 태어났을 수 있는 가장 이른 날. "3살 이상"처럼 끝을 모르면 null.
  final DateTime? earliest;

  /// 태어났을 수 있는 가장 늦은 날.
  final DateTime latest;

  /// [day]에는 아직 태어나지 않았다.
  bool isAfter(DateTime day) => earliest != null && day.isBefore(earliest!);

  /// 새 등록·수정 요청에 넣는 값.
  Map<String, dynamic> toJson() => {
        'birth_precision': precision.name,
        if (precision == BirthPrecision.approximate) ...{
          if (earliest != null) 'birth_date_earliest': _format(earliest!),
          'birth_date_latest': _format(latest),
        } else
          'birth_date': _format(earliest!),
      };

  static DateTime _dateOnly(DateTime d) => DateTime(d.year, d.month, d.day);

  static String _format(DateTime d) => d.toIso8601String().split('T').first;

  @override
  bool operator ==(Object other) =>
      other is PetBirth &&
      precision == other.precision &&
      earliest == other.earliest &&
      latest == other.latest;

  @override
  int get hashCode => Object.hash(precision, earliest, latest);
}
