import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:perch_care/src/models/account.dart';
import 'package:perch_care/src/models/first_use.dart';
import 'package:perch_care/src/repositories/auth_repository.dart';
import 'package:perch_care/src/services/api/api_client.dart';
import 'package:perch_care/src/services/auth/auth_service.dart';
import 'package:perch_care/src/services/api/token_service.dart';

class MockAuthService extends Mock implements AuthService {}

class MockTokenService extends Mock implements TokenService {}

void main() {
  late MockAuthService service;
  late MockTokenService tokenService;
  late AuthRepository repo;

  setUpAll(() => registerFallbackValue(const TermsConsent(marketing: false)));

  setUp(() {
    service = MockAuthService();
    tokenService = MockTokenService();
    repo = AuthRepositoryImpl(service: service, tokenService: tokenService);
  });

  group('isLoggedIn', () {
    test('delegates to service', () {
      when(() => service.isLoggedIn).thenReturn(true);
      expect(repo.isLoggedIn, true);
      verify(() => service.isLoggedIn).called(1);
    });
  });

  group('서버의 거절', () {
    ApiException refused(int code) => ApiException(statusCode: code, message: '');
    const google = LinkedAccount(id: '1', provider: SocialProvider.google);

    test('맞지 않는 비밀번호와 코드는 도메인 예외가 된다', () async {
      when(() => service.signInWithEmailPassword(
            email: any(named: 'email'),
            password: any(named: 'password'),
          )).thenThrow(refused(401));
      await expectLater(
        repo.signInWithEmail(email: 'a@b.com', password: 'pw'),
        throwsA(isA<WrongCredentials>()),
      );

      when(() => service.signUpWithEmail(
            email: any(named: 'email'),
            password: any(named: 'password'),
            code: any(named: 'code'),
            consent: any(named: 'consent'),
          )).thenThrow(refused(400));
      await expectLater(
        repo.signUpWithEmail(
          email: 'a@b.com',
          password: 'pw',
          code: '000000',
          consent: const TermsConsent(marketing: false),
        ),
        throwsA(isA<WrongCode>()),
      );
    });

    test('마지막 로그인 방법은 끊지 못하고, 이미 끊긴 것은 끊긴 것으로 본다', () async {
      when(() => service.unlinkSocialAccount(google)).thenThrow(refused(409));
      await expectLater(repo.unlink(google), throwsA(isA<LastLoginMethod>()));

      when(() => service.unlinkSocialAccount(google)).thenThrow(refused(404));
      await repo.unlink(google);
    });

    test('다른 상태 코드는 그대로 던진다', () async {
      when(() => service.unlinkSocialAccount(google)).thenThrow(refused(500));
      await expectLater(repo.unlink(google), throwsA(isA<ApiException>()));
    });
  });

  group('signInWithEmail', () {
    test('calls service then returns LoginAuthenticated with next step', () async {
      when(() => service.signInWithEmailPassword(
            email: any(named: 'email'),
            password: any(named: 'password'),
          )).thenAnswer((_) async => FirstUseStep.bird);

      final result = await repo.signInWithEmail(
        email: 'a@b.com',
        password: 'pw',
      );

      verify(() => service.signInWithEmailPassword(
            email: 'a@b.com',
            password: 'pw',
          )).called(1);
      expect(result.firstUseStep, FirstUseStep.bird);
    });

    test('propagates service error', () async {
      when(() => service.signInWithEmailPassword(
            email: any(named: 'email'),
            password: any(named: 'password'),
          )).thenThrow(Exception('401'));

      await expectLater(
        repo.signInWithEmail(email: 'a@b.com', password: 'pw'),
        throwsA(isA<Exception>()),
      );
    });
  });

  group('signUpWithEmail', () {
    test('delegates to service', () async {
      const consent = TermsConsent(marketing: true);
      when(() => service.signUpWithEmail(
            email: any(named: 'email'),
            password: any(named: 'password'),
            code: any(named: 'code'),
            consent: any(named: 'consent'),
          )).thenAnswer((_) async => FirstUseStep.nickname);

      final result = await repo.signUpWithEmail(
        email: 'a@b.com',
        password: 'pw',
        code: '123456',
        consent: consent,
      );

      expect(result.firstUseStep, FirstUseStep.nickname);
      verify(() => service.signUpWithEmail(
            email: 'a@b.com',
            password: 'pw',
            code: '123456',
            consent: consent,
          )).called(1);
    });
  });

  group('discardSession', () {
    test('delegates to tokenService.clearTokens', () async {
      when(() => tokenService.clearTokens()).thenAnswer((_) async {});

      await repo.discardSession();

      verify(() => tokenService.clearTokens()).called(1);
      verifyNever(() => service.signOut());
    });
  });

  group('signInWithGoogle', () {
    test('이미 가입한 계정이면 아는 방법만 골라 LoginAccountExists로 전달한다', () async {
      when(() => service.signInWithGoogle(idToken: any(named: 'idToken')))
          .thenAnswer((_) async => SocialLoginResult.accountExists(
                email: 'a@b.com',
                loginMethods: ['email', 'apple', 'something-new'],
              ));

      final result = await repo.signInWithGoogle(idToken: 'tok');

      expect(result, isA<LoginAccountExists>());
      final existing = result as LoginAccountExists;
      expect(existing.email, 'a@b.com');
      expect(existing.methods, [LoginMethod.email, LoginMethod.apple]);
    });

    test('계정에서 지워진 로그인이면 unlinked로 전달한다', () async {
      when(() => service.signInWithGoogle(idToken: any(named: 'idToken')))
          .thenAnswer((_) async =>
              SocialLoginResult.accountExists(email: '', loginMethods: []));

      final result = await repo.signInWithGoogle(idToken: 'tok');

      expect((result as LoginAccountExists).unlinked, isTrue);
      expect(result.methods, isEmpty);
    });

    test('signupRequired maps to LoginSignupRequired', () async {
      when(() => service.signInWithGoogle(idToken: any(named: 'idToken')))
          .thenAnswer((_) async => SocialLoginResult.signupNeeded(
                provider: 'google',
                providerId: 'gid-1',
                providerEmail: 'g@x.com',
              ));

      final result = await repo.signInWithGoogle(idToken: 'tok');

      expect(result, isA<LoginSignupRequired>());
      final signup = result as LoginSignupRequired;
      expect(signup.provider, 'google');
      expect(signup.providerId, 'gid-1');
      expect(signup.providerEmail, 'g@x.com');
    });

    test('authenticated carries the next first-use step', () async {
      when(() => service.signInWithGoogle(idToken: any(named: 'idToken')))
          .thenAnswer((_) async => SocialLoginResult.authenticated(
                firstUseStep: FirstUseStep.terms,
              ));

      final result = await repo.signInWithGoogle(idToken: 'tok');

      expect((result as LoginAuthenticated).firstUseStep, FirstUseStep.terms);
    });
  });

  group('signInWithApple', () {
    test('signupRequired maps to LoginSignupRequired', () async {
      when(() => service.signInWithApple(
            idToken: any(named: 'idToken'),
            userIdentifier: any(named: 'userIdentifier'),
            fullName: any(named: 'fullName'),
            email: any(named: 'email'),
          )).thenAnswer((_) async => SocialLoginResult.signupNeeded(
            provider: 'apple',
            providerId: 'aid-1',
            providerEmail: 'a@x.com',
          ));

      final result = await repo.signInWithApple(
        idToken: 'tok',
        userIdentifier: 'uid',
        fullName: 'Name',
        email: 'a@x.com',
      );

      expect(result, isA<LoginSignupRequired>());
      final signup = result as LoginSignupRequired;
      expect(signup.provider, 'apple');
      expect(signup.providerId, 'aid-1');
      expect(signup.providerEmail, 'a@x.com');
    });
  });

  group('simple delegations', () {
    test('signOut', () async {
      when(() => service.signOut()).thenAnswer((_) async {});
      await repo.signOut();
      verify(() => service.signOut()).called(1);
    });

    test('deleteAccount', () async {
      when(() => service.deleteAccount()).thenAnswer((_) async {});
      await repo.deleteAccount();
      verify(() => service.deleteAccount()).called(1);
    });

    test('resetPassword', () async {
      when(() => service.resetPassword(any())).thenAnswer((_) async {});
      await repo.resetPassword('a@b.com');
      verify(() => service.resetPassword('a@b.com')).called(1);
    });

    test('resetPasswordByPhone', () async {
      when(() => service.resetPasswordByPhone(any()))
          .thenAnswer((_) async {});
      await repo.resetPasswordByPhone('010-1234-5678');
      verify(() => service.resetPasswordByPhone('010-1234-5678')).called(1);
    });

    test('verifyResetCode', () async {
      when(() => service.verifyResetCode(any(), any(),
          method: any(named: 'method'))).thenAnswer((_) async {});
      await repo.verifyResetCode('a@b.com', '1234', method: 'email');
      verify(() => service.verifyResetCode('a@b.com', '1234', method: 'email'))
          .called(1);
    });

    test('updatePassword', () async {
      when(() => service.updatePassword(
            identifier: any(named: 'identifier'),
            code: any(named: 'code'),
            newPassword: any(named: 'newPassword'),
            method: any(named: 'method'),
          )).thenAnswer((_) async {});

      await repo.updatePassword(
        identifier: 'a@b.com',
        code: '1234',
        newPassword: 'newpw',
        method: 'email',
      );

      verify(() => service.updatePassword(
            identifier: 'a@b.com',
            code: '1234',
            newPassword: 'newpw',
            method: 'email',
          )).called(1);
    });

  });

  group('계정', () {
    final fromServer = {
      'id': 'user-a',
      'nickname': '앵집사',
      'email': 'kakao_1@oauth.placeholder',
      'has_password': false,
      'social_accounts': [
        {'id': 's1', 'provider': 'kakao', 'provider_email': null},
        {'id': 's2', 'provider': 'google', 'provider_email': 'a@b.com'},
      ],
    };

    setUp(() => SharedPreferences.setMockInitialValues({}));

    test('카카오와 자리만 채운 이메일은 보이지 않고, 받은 값은 기기에 남는다', () async {
      when(() => tokenService.userId).thenReturn('user-a');
      when(() => service.getAccount())
          .thenAnswer((_) async => Account.fromJson(fromServer));

      expect(await repo.localAccount(), isNull);
      await repo.fetchAccount();

      final account = (await repo.localAccount())!;
      expect(account.nickname, '앵집사');
      expect(account.email, isNull);
      expect(account.linked.single.provider, SocialProvider.google);
      expect(account.canUnlink, isFalse);

      when(() => tokenService.userId).thenReturn('user-b');
      expect(await repo.localAccount(), isNull);
    });

    test('받는 동안 사용자가 바뀌면 앞 사용자의 답을 버린다', () async {
      when(() => tokenService.userId).thenReturn('user-a');
      when(() => service.getAccount()).thenAnswer((_) async {
        when(() => tokenService.userId).thenReturn('user-b');
        return Account.fromJson(fromServer);
      });

      expect(await repo.fetchAccount(), isNull);
      expect(await repo.localAccount(), isNull);
    });
  });
}
