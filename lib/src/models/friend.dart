/// 친구의 대략적인 상태. 어느 새인지, 왜인지는 서버가 알려 주지 않는다.
enum FriendState { stable, changed }

/// 함께 연속 기록.
enum FriendTogether {
  /// 시작하자고 할 수 있다. 앱이 모르는 값도 이것으로 본다.
  none,

  /// 내가 요청했다. 거절당했는지는 알 수 없다.
  requested,

  /// 친구가 요청했다. 답할 수 있다.
  received,
  on,
}

/// 친구. 서버가 보내는 것은 이것이 전부다.
class Friend {
  const Friend({
    required this.id,
    this.name,
    required this.streak,
    this.state,
    this.recordedToday = false,
    this.together = FriendTogether.none,
    this.togetherDays = 0,
    this.poked = false,
    this.cheered = false,
  });

  factory Friend.fromJson(Map<String, dynamic> json) => Friend(
        id: json['id'] as String,
        name: json['name'] as String?,
        streak: json['streak'] as int,
        state: FriendState.values.asNameMap()[json['state']],
        recordedToday: json['recorded_today'] as bool?,
        together: FriendTogether.values.asNameMap()[json['together']] ??
            FriendTogether.none,
        togetherDays: json['together_days'] as int,
        poked: json['poked'] as bool,
        cheered: json['cheered'] as bool,
      );

  /// 친구의 사용자 ID. 친구 알림의 `actor_id`와 같다.
  final String id;

  /// 이름을 정하지 않았으면 null.
  final String? name;

  /// 지금 이어지는 연속 기록 일수. [recordedToday]가 null이면 어제까지의 것이다.
  final int streak;

  /// 기록이 모자라거나 오래돼 말할 수 없거나, 친구가 공유하지 않으면 null.
  final FriendState? state;

  /// 친구의 오늘에 체중을 기록했는지. 친구가 공유하지 않으면 null.
  /// false일 때만 콕 찌를 수 있다.
  final bool? recordedToday;

  final FriendTogether together;

  /// 둘 다 기록하며 이어 온 일수. 함께하는 중이 아니면 0.
  final int togetherDays;

  /// 내가 오늘 이미 보냈는지. 하루는 친구의 날짜로 센다.
  final bool poked;
  final bool cheered;
}

/// 내가 친구에게 보일 것. 이름과 연속 기록은 언제나 보인다.
class FriendSharing {
  const FriendSharing({this.state = true, this.recordedToday = true});

  factory FriendSharing.fromJson(Map<String, dynamic> json) => FriendSharing(
        state: json['state'] as bool,
        recordedToday: json['recorded_today'] as bool,
      );

  /// 안정, 변화 있음.
  final bool state;
  final bool recordedToday;

  FriendSharing copyWith({bool? state, bool? recordedToday}) => FriendSharing(
        state: state ?? this.state,
        recordedToday: recordedToday ?? this.recordedToday,
      );
}

/// 받은 친구 요청이나 내가 차단한 사람. 이름만 안다.
class PersonName {
  const PersonName({required this.id, this.name});

  factory PersonName.fromJson(Map<String, dynamic> json) =>
      PersonName(id: json['id'] as String, name: json['name'] as String?);

  /// 요청이면 요청의 ID, 차단한 사람이면 그 사람의 ID.
  final String id;
  final String? name;
}

/// 친구 목록과 답을 기다리는 받은 요청.
class Friends {
  const Friends({
    this.friends = const [],
    this.requests = const [],
    this.blocked = const [],
  });

  factory Friends.fromJson(Map<String, dynamic> json) => Friends(
        friends: _list(json['friends'], Friend.fromJson),
        requests: _list(json['requests'], PersonName.fromJson),
        blocked: _list(json['blocked'], PersonName.fromJson),
      );

  static List<T> _list<T>(
    Object? json,
    T Function(Map<String, dynamic>) read,
  ) => [for (final item in json as List) read(item as Map<String, dynamic>)];

  final List<Friend> friends;
  final List<PersonName> requests;
  final List<PersonName> blocked;

  /// 함께 연속 기록을 하는 친구의 수.
  int get togetherCount =>
      friends.where((f) => f.together == FriendTogether.on).length;

  Friend? friend(String id) =>
      friends.where((friend) => friend.id == id).firstOrNull;
}

/// 코드로 찾은 사람과 나의 관계.
enum FriendRelation {
  /// 내 코드.
  self,

  /// 요청할 수 있다. 앱이 모르는 값도 이것으로 본다.
  none,
  requested,

  /// 상대가 먼저 요청했다. [FoundPerson.requestId]에 답할 수 있다.
  received,
  friend,
}

class FoundPerson {
  const FoundPerson({this.name, required this.relation, this.requestId});

  factory FoundPerson.fromJson(Map<String, dynamic> json) => FoundPerson(
        name: json['name'] as String?,
        relation: friendRelation(json['relation']),
        requestId: json['request_id'] as String?,
      );

  final String? name;
  final FriendRelation relation;
  final String? requestId;

  FoundPerson withRelation(FriendRelation relation) =>
      FoundPerson(name: name, relation: relation, requestId: requestId);
}

FriendRelation friendRelation(Object? value) =>
    FriendRelation.values.asNameMap()[value] ?? FriendRelation.none;

/// 입력한 글에서 친구 코드 네 글자를 꺼낸다. "perch-7k2q", "7K2Q" 모두 `7K2Q`다.
/// 네 글자가 아니면 null이다. 있는 코드인지는 서버가 안다.
String? parseFriendCode(String text) {
  final letters = text.toUpperCase().replaceAll(RegExp('[^0-9A-Z]'), '');
  if (letters == 'PERC') return null; // 앞부분을 적는 중이다
  final code =
      letters.startsWith('PERCH') ? letters.substring('PERCH'.length) : letters;
  return code.length == 4 ? code : null;
}
