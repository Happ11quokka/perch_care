import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';

import '../../../../l10n/app_localizations.dart';
import '../../../models/pet_birth.dart';
import '../../../widgets/bird_date_picker_sheet.dart';

/// 고를 수 있는 가장 오래된 해. 대형 앵무도 넘기 어려운 나이로 둔다.
const int _oldestYears = 80;

/// 아는 만큼 적은 생일: `2025년 8월 3일`, `2025년 8월`. 대략의 나이면 null이다.
String? birthText(AppLocalizations l10n, PetBirth? birth) =>
    switch (birth?.precision) {
      BirthPrecision.day => DateFormat.yMMMMd(
        l10n.localeName,
      ).format(birth!.latest),
      BirthPrecision.month => DateFormat.yMMMM(
        l10n.localeName,
      ).format(birth!.latest),
      BirthPrecision.approximate || null => null,
    };

String roughAgeText(AppLocalizations l10n, ApproximateAge age) => switch (age) {
  ApproximateAge.underOne => l10n.birdRegister_roughUnderOne,
  ApproximateAge.oneToThree => l10n.birdRegister_roughOneToThree,
  ApproximateAge.threeOrMore => l10n.birdRegister_roughThreeOrMore,
};

/// 생일을 고른다. 날짜는 모른다고 할 수 있다. 고르지 않고 닫으면 null이다.
Future<PetBirth?> pickBirthday(BuildContext context, PetBirth? current) async {
  final today = DateTime.now();
  final picked = await showBirdDatePicker(
    context,
    title: AppLocalizations.of(context).birdRegister_birthLabel,
    first: DateTime(today.year - _oldestYears),
    last: today,
    initial: current == null || current.precision == BirthPrecision.approximate
        ? null
        : _toPicked(
            current.latest,
            hasDay: current.precision == BirthPrecision.day,
          ),
    dayOptional: true,
  );
  if (picked == null) return null;
  final (:year, :month, :day) = picked;
  return day == null
      ? PetBirth.month(year, month)
      : PetBirth.day(DateTime(year, month, day));
}

/// 가족이 된 날을 고르거나 비운다(`date`가 null). 고르지 않고 닫으면 null이다.
Future<({DateTime? date})?> pickAdoptionDate(
  BuildContext context,
  DateTime? current,
) async {
  final l10n = AppLocalizations.of(context);
  final today = DateTime.now();
  var cleared = false;
  final picked = await showBirdDatePicker(
    context,
    title: l10n.birdRegister_adoptionTitle,
    first: DateTime(today.year - _oldestYears),
    last: today,
    initial: current == null ? null : _toPicked(current),
    clearLabel: l10n.birdRegister_adoptionNone,
    onClear: current == null ? null : () => cleared = true,
  );
  if (cleared) return (date: null);
  if (picked == null) return null;
  return (date: DateTime(picked.year, picked.month, picked.day!));
}

PickedBirdDate _toPicked(DateTime d, {bool hasDay = true}) =>
    (year: d.year, month: d.month, day: hasDay ? d.day : null);
