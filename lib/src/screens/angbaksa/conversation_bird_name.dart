import '../../../l10n/app_localizations.dart';
import '../../models/consultation.dart';

extension ConversationBirdName on ConversationBird {
  /// 화면에 쓸 이름. 이름을 남기기 전에 지운 새는 서버에도 이름이 없다.
  String displayName(AppLocalizations l10n) =>
      name.isEmpty ? l10n.angbaksa_birdDeleted : name;
}
