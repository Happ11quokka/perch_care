import '../../../l10n/app_localizations.dart';
import '../../models/daily_record.dart';

extension MoodText on AppLocalizations {
  /// 기운의 이름. 저장하는 값은 출시된 앱과 같고 이름만 다르다.
  String moodLabel(Mood mood) => switch (mood) {
        Mood.great => mood_great,
        Mood.good => mood_good,
        Mood.normal => mood_normal,
        Mood.bad => mood_bad,
        Mood.sick => mood_sick,
      };
}
