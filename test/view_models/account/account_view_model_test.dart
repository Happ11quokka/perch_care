import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import 'package:perch_care/src/models/account.dart';
import 'package:perch_care/src/providers/repository_providers.dart';
import 'package:perch_care/src/repositories/auth_repository.dart';
import 'package:perch_care/src/services/api/api_client.dart';
import 'package:perch_care/src/view_models/account/account_view_model.dart';

class _MockAuth extends Mock implements AuthRepository {}

const _google = LinkedAccount(id: 'g', provider: SocialProvider.google);
const _apple = LinkedAccount(id: 'a', provider: SocialProvider.apple);

Account _account({bool hasPassword = true, List<LinkedAccount>? linked}) =>
    Account(
      id: 'user-a',
      nickname: '앵집사',
      hasPassword: hasPassword,
      linked: linked ?? const [],
    );

void main() {
  late _MockAuth repo;
  late Account server;

  setUp(() {
    repo = _MockAuth();
    when(() => repo.localAccount()).thenAnswer((_) async => null);
    when(() => repo.fetchAccount()).thenAnswer((_) async => server);
  });

  setUpAll(() {
    registerFallbackValue(SocialProvider.google);
    registerFallbackValue(_google);
  });

  Future<(ProviderContainer, AccountViewModel)> open() async {
    final container = ProviderContainer(
      overrides: [authRepositoryProvider.overrideWithValue(repo)],
    );
    addTearDown(container.dispose);
    container.listen(accountViewModelProvider, (_, _) {});
    await container.read(accountViewModelProvider.future);
    return (container, container.read(accountViewModelProvider.notifier));
  }

  Account shown(ProviderContainer container) =>
      container.read(accountViewModelProvider).requireValue!;

  test('남은 값을 먼저 보여 주고 서버의 값으로 맞춘다', () async {
    when(() => repo.localAccount())
        .thenAnswer((_) async => _account(linked: [_google]));
    server = _account(linked: [_google, _apple]);

    final (container, _) = await open();
    expect(shown(container).linked, [_google]);
    await pumpEventQueue();
    expect(shown(container).linked, [_google, _apple]);
  });

  test('오프라인이면 남은 값을 그대로 둔다', () async {
    when(() => repo.localAccount()).thenAnswer((_) async => _account());
    when(() => repo.fetchAccount()).thenThrow(Exception('offline'));

    final (container, _) = await open();
    await pumpEventQueue();
    expect(shown(container).nickname, '앵집사');
  });

  test('닉네임은 앞뒤 공백을 떼고 저장한다', () async {
    server = _account();
    when(() => repo.updateNickname(any())).thenAnswer((_) async {});
    final (container, vm) = await open();

    await vm.saveNickname('  로피집사 ');

    verify(() => repo.updateNickname('로피집사')).called(1);
    expect(shown(container).nickname, '로피집사');
  });

  test('마지막 로그인 방법은 서버에 묻지 않고 막는다', () async {
    server = _account(hasPassword: false, linked: [_google]);
    final (container, vm) = await open();

    await expectLater(vm.unlink(_google), throwsA(isA<LastLoginMethod>()));

    verifyNever(() => repo.unlink(any()));
    expect(shown(container).linked, [_google]);
  });

  test('다른 기기에서 먼저 끊어 마지막이 되었으면 서버의 거절을 따른다', () async {
    server = _account(hasPassword: false, linked: [_google, _apple]);
    final (container, vm) = await open();
    server = _account(hasPassword: false, linked: [_google]);
    when(() => repo.unlink(_google)).thenThrow(
      ApiException(statusCode: 409, message: 'last'),
    );

    await expectLater(vm.unlink(_google), throwsA(isA<LastLoginMethod>()));

    expect(shown(container).linked, [_google]);
  });

  test('연결을 끊으면 목록에서 빠지고, 이미 끊긴 것도 끊긴 것으로 본다', () async {
    server = _account(linked: [_google, _apple]);
    final (container, vm) = await open();
    when(() => repo.unlink(_google)).thenAnswer((_) async {});
    await vm.unlink(_google);
    expect(shown(container).linked, [_apple]);

    server = _account();
    when(() => repo.unlink(_apple))
        .thenThrow(ApiException(statusCode: 404, message: 'none'));
    await vm.unlink(_apple);
    await pumpEventQueue();
    expect(shown(container).linked, isEmpty);
  });

  group('연결', () {
    test('창을 닫으면 아무것도 바뀌지 않는다', () async {
      server = _account();
      when(() => repo.link(any())).thenAnswer((_) async => null);
      final (container, vm) = await open();

      expect(await vm.link(SocialProvider.google), isFalse);
      expect(shown(container).linked, isEmpty);
    });

    test('다른 사용자의 계정이면 알려 준다', () async {
      server = _account();
      when(() => repo.link(any()))
          .thenThrow(ApiException(statusCode: 409, message: 'linked'));
      final (_, vm) = await open();

      await expectLater(
        vm.link(SocialProvider.google),
        throwsA(isA<LinkedToAnotherUser>()),
      );
    });

    test('앞선 연결의 답만 놓쳤으면 연결된 것으로 본다', () async {
      server = _account();
      final (container, vm) = await open();
      server = _account(linked: [_google]);
      when(() => repo.link(any()))
          .thenThrow(ApiException(statusCode: 409, message: 'linked'));

      expect(await vm.link(SocialProvider.google), isTrue);
      expect(shown(container).linked, [_google]);
    });
  });
}
