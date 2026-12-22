/// 앱에서 로그인할 수 있는 소셜 계정. 값은 서버의 provider와 같다.
enum SocialProvider {
  apple('Apple'),
  google('Google');

  const SocialProvider(this.label);

  /// 어느 언어에서나 그대로 쓰는 이름.
  final String label;
}

/// 이 계정에 연결된 소셜 계정 하나.
class LinkedAccount {
  const LinkedAccount({required this.id, required this.provider, this.email});

  final String id;
  final SocialProvider provider;
  final String? email;

  Map<String, dynamic> toJson() => {
        'id': id,
        'provider': provider.name,
        'provider_email': email,
      };
}

/// 로그인한 사용자.
class Account {
  const Account({
    required this.id,
    this.nickname,
    this.email,
    required this.hasPassword,
    this.linked = const [],
  });

  /// 서버의 프로필 응답이나 [toJson]의 결과에서 읽는다.
  /// 이 앱에 없는 로그인 방법(옛 앱의 카카오)은 담지 않는다.
  factory Account.fromJson(Map<String, dynamic> json) {
    final email = json['email'] as String?;
    final providers = SocialProvider.values.asNameMap();
    return Account(
      id: json['id'] as String,
      nickname: json['nickname'] as String?,
      // 이메일을 알려 주지 않은 소셜 가입에는 서버가 자리만 채워 둔다.
      email: email == null || email.endsWith('@oauth.placeholder')
          ? null
          : email,
      hasPassword: json['has_password'] as bool? ?? false,
      linked: [
        for (final a in (json['social_accounts'] as List? ?? const [])
            .cast<Map<String, dynamic>>())
          if (providers[a['provider']] case final provider?)
            LinkedAccount(
              id: a['id'] as String,
              provider: provider,
              email: a['provider_email'] as String?,
            ),
      ],
    );
  }

  final String id;
  final String? nickname;
  final String? email;

  /// 이메일과 비밀번호로 로그인할 수 있는지.
  final bool hasPassword;
  final List<LinkedAccount> linked;

  int get _loginMethods => linked.length + (hasPassword ? 1 : 0);

  /// 하나를 끊어도 로그인할 방법이 남는지. 서버도 같은 규칙으로 막는다.
  bool get canUnlink => _loginMethods > 1;

  /// 로그아웃하면 이 앱으로 다시 들어올 수 없는지. 옛 앱에서 카카오로만 가입한 사용자다.
  bool get cannotLogInAgain => _loginMethods == 0;

  Account copyWith({String? nickname, List<LinkedAccount>? linked}) => Account(
        id: id,
        nickname: nickname ?? this.nickname,
        email: email,
        hasPassword: hasPassword,
        linked: linked ?? this.linked,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'nickname': nickname,
        'email': email,
        'has_password': hasPassword,
        'social_accounts': [for (final a in linked) a.toJson()],
      };
}
