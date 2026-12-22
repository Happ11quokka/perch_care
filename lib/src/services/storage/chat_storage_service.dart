import 'package:shared_preferences/shared_preferences.dart';

/// 출시된 앱이 휴대폰에 적어 둔 대화. 서버로 옮기는 일은 `PhoneConversations`가 한다.
class ChatStorageService {
  static final ChatStorageService instance = ChatStorageService._();

  ChatStorageService._();

  static const _keyPrefix = 'chat_history_';

  Future<void> clearAllMessages() async {
    final prefs = await SharedPreferences.getInstance();
    for (final key in prefs.getKeys()) {
      if (key.startsWith(_keyPrefix)) await prefs.remove(key);
    }
  }
}
