import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ko.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ko'),
    Locale('en'),
    Locale('zh'),
  ];

  /// No description provided for @common_save.
  ///
  /// In ko, this message translates to:
  /// **'저장'**
  String get common_save;

  /// No description provided for @common_cancel.
  ///
  /// In ko, this message translates to:
  /// **'취소'**
  String get common_cancel;

  /// No description provided for @common_confirm.
  ///
  /// In ko, this message translates to:
  /// **'확인'**
  String get common_confirm;

  /// No description provided for @common_close.
  ///
  /// In ko, this message translates to:
  /// **'닫기'**
  String get common_close;

  /// No description provided for @common_delete.
  ///
  /// In ko, this message translates to:
  /// **'삭제'**
  String get common_delete;

  /// No description provided for @common_edit.
  ///
  /// In ko, this message translates to:
  /// **'수정'**
  String get common_edit;

  /// No description provided for @common_later.
  ///
  /// In ko, this message translates to:
  /// **'나중에 하기'**
  String get common_later;

  /// No description provided for @common_view.
  ///
  /// In ko, this message translates to:
  /// **'보기'**
  String get common_view;

  /// No description provided for @common_noData.
  ///
  /// In ko, this message translates to:
  /// **'데이터가 없습니다'**
  String get common_noData;

  /// No description provided for @common_loading.
  ///
  /// In ko, this message translates to:
  /// **'로딩 중...'**
  String get common_loading;

  /// No description provided for @common_saveSuccess.
  ///
  /// In ko, this message translates to:
  /// **'저장되었습니다.'**
  String get common_saveSuccess;

  /// No description provided for @common_saveError.
  ///
  /// In ko, this message translates to:
  /// **'저장 중 오류가 발생했습니다: {error}'**
  String common_saveError(String error);

  /// No description provided for @common_collapse.
  ///
  /// In ko, this message translates to:
  /// **'접기'**
  String get common_collapse;

  /// No description provided for @common_showAll.
  ///
  /// In ko, this message translates to:
  /// **'전체 보기 ({count}건)'**
  String common_showAll(int count);

  /// No description provided for @onboarding_title.
  ///
  /// In ko, this message translates to:
  /// **'만나서 반가워요!'**
  String get onboarding_title;

  /// No description provided for @onboarding_description.
  ///
  /// In ko, this message translates to:
  /// **'단순한 기록을 넘어, AI 분석으로 앵무새의\n상태를 더 깊이 이해해 보세요.'**
  String get onboarding_description;

  /// No description provided for @btn_start.
  ///
  /// In ko, this message translates to:
  /// **'시작하기'**
  String get btn_start;

  /// No description provided for @intro_skip.
  ///
  /// In ko, this message translates to:
  /// **'건너뛰기'**
  String get intro_skip;

  /// No description provided for @intro_next.
  ///
  /// In ko, this message translates to:
  /// **'다음'**
  String get intro_next;

  /// No description provided for @intro_weightTitle.
  ///
  /// In ko, this message translates to:
  /// **'하루 한 번, 체중만 기록하세요'**
  String get intro_weightTitle;

  /// No description provided for @intro_weightBody.
  ///
  /// In ko, this message translates to:
  /// **'작은 변화도 흐름으로 보여 드려요'**
  String get intro_weightBody;

  /// No description provided for @intro_askTitle.
  ///
  /// In ko, this message translates to:
  /// **'이상해 보이면 바로 물어보세요'**
  String get intro_askTitle;

  /// No description provided for @intro_askBody.
  ///
  /// In ko, this message translates to:
  /// **'기록과 사진을 함께 보며 답해 드려요'**
  String get intro_askBody;

  /// No description provided for @intro_friendTitle.
  ///
  /// In ko, this message translates to:
  /// **'친구와 함께하면 더 꾸준해요'**
  String get intro_friendTitle;

  /// No description provided for @intro_friendBody.
  ///
  /// In ko, this message translates to:
  /// **'서로의 연속 기록을 응원해요'**
  String get intro_friendBody;

  /// No description provided for @intro_sampleStreak.
  ///
  /// In ko, this message translates to:
  /// **'7일째'**
  String get intro_sampleStreak;

  /// No description provided for @intro_sampleToday.
  ///
  /// In ko, this message translates to:
  /// **'· 오늘 2마리 중 1마리 기록'**
  String get intro_sampleToday;

  /// No description provided for @intro_sampleFriend.
  ///
  /// In ko, this message translates to:
  /// **'민지'**
  String get intro_sampleFriend;

  /// No description provided for @intro_sampleTogether.
  ///
  /// In ko, this message translates to:
  /// **'함께 5일'**
  String get intro_sampleTogether;

  /// No description provided for @intro_sampleFriendStreak.
  ///
  /// In ko, this message translates to:
  /// **'21일'**
  String get intro_sampleFriendStreak;

  /// No description provided for @intro_page.
  ///
  /// In ko, this message translates to:
  /// **'소개 {total}장 중 {page}장'**
  String intro_page(int page, int total);

  /// No description provided for @login_headline.
  ///
  /// In ko, this message translates to:
  /// **'우리 새 건강 기록,\n오늘부터 시작해요'**
  String get login_headline;

  /// No description provided for @login_continueEmail.
  ///
  /// In ko, this message translates to:
  /// **'이메일로 계속하기'**
  String get login_continueEmail;

  /// No description provided for @email_continue.
  ///
  /// In ko, this message translates to:
  /// **'계속하기'**
  String get email_continue;

  /// No description provided for @email_welcomeBack.
  ///
  /// In ko, this message translates to:
  /// **'다시 오셨네요'**
  String get email_welcomeBack;

  /// No description provided for @email_forgotPassword.
  ///
  /// In ko, this message translates to:
  /// **'비밀번호를 잊었어요'**
  String get email_forgotPassword;

  /// No description provided for @email_createPassword.
  ///
  /// In ko, this message translates to:
  /// **'비밀번호를 만들어 주세요'**
  String get email_createPassword;

  /// No description provided for @email_passwordAgain.
  ///
  /// In ko, this message translates to:
  /// **'한 번 더'**
  String get email_passwordAgain;

  /// No description provided for @email_passwordRule.
  ///
  /// In ko, this message translates to:
  /// **'8자 이상, 영문과 숫자를 섞어 주세요'**
  String get email_passwordRule;

  /// No description provided for @reset_title.
  ///
  /// In ko, this message translates to:
  /// **'비밀번호 다시 만들기'**
  String get reset_title;

  /// No description provided for @reset_codeSent.
  ///
  /// In ko, this message translates to:
  /// **'{email} 주소로 6자리 코드를 보냈어요'**
  String reset_codeSent(String email);

  /// No description provided for @reset_codeLabel.
  ///
  /// In ko, this message translates to:
  /// **'6자리 코드'**
  String get reset_codeLabel;

  /// No description provided for @reset_codeRequired.
  ///
  /// In ko, this message translates to:
  /// **'6자리 코드를 모두 입력해 주세요'**
  String get reset_codeRequired;

  /// No description provided for @reset_submit.
  ///
  /// In ko, this message translates to:
  /// **'바꾸기'**
  String get reset_submit;

  /// No description provided for @reset_resend.
  ///
  /// In ko, this message translates to:
  /// **'코드 다시 받기'**
  String get reset_resend;

  /// No description provided for @reset_tooMany.
  ///
  /// In ko, this message translates to:
  /// **'시도가 너무 많아요. 잠시 뒤 코드를 다시 받아 주세요'**
  String get reset_tooMany;

  /// No description provided for @account_existsGoogle.
  ///
  /// In ko, this message translates to:
  /// **'이 이메일은 Google로 가입돼 있어요'**
  String get account_existsGoogle;

  /// No description provided for @account_existsApple.
  ///
  /// In ko, this message translates to:
  /// **'이 이메일은 Apple로 가입돼 있어요'**
  String get account_existsApple;

  /// No description provided for @account_existsEmail.
  ///
  /// In ko, this message translates to:
  /// **'이 이메일은 비밀번호로 가입돼 있어요'**
  String get account_existsEmail;

  /// No description provided for @account_exists.
  ///
  /// In ko, this message translates to:
  /// **'이 이메일로 가입한 계정이 있어요'**
  String get account_exists;

  /// No description provided for @account_existsBody.
  ///
  /// In ko, this message translates to:
  /// **'같은 계정으로 이어서 로그인할까요?'**
  String get account_existsBody;

  /// No description provided for @account_noMethodBody.
  ///
  /// In ko, this message translates to:
  /// **'이 기기에서는 가입한 방식으로 로그인할 수 없어요. 비밀번호를 만들면 이메일로 로그인할 수 있어요.'**
  String get account_noMethodBody;

  /// No description provided for @account_continueGoogle.
  ///
  /// In ko, this message translates to:
  /// **'Google 계정으로 계속하기'**
  String get account_continueGoogle;

  /// No description provided for @account_continueApple.
  ///
  /// In ko, this message translates to:
  /// **'Apple로 계속하기'**
  String get account_continueApple;

  /// No description provided for @account_createPassword.
  ///
  /// In ko, this message translates to:
  /// **'비밀번호 만들기'**
  String get account_createPassword;

  /// No description provided for @account_otherMethods.
  ///
  /// In ko, this message translates to:
  /// **'다른 방법 보기'**
  String get account_otherMethods;

  /// No description provided for @login_title.
  ///
  /// In ko, this message translates to:
  /// **'로그인'**
  String get login_title;

  /// No description provided for @login_google.
  ///
  /// In ko, this message translates to:
  /// **'Google 계정으로 로그인'**
  String get login_google;

  /// No description provided for @login_apple.
  ///
  /// In ko, this message translates to:
  /// **'Apple로 로그인'**
  String get login_apple;

  /// No description provided for @login_email.
  ///
  /// In ko, this message translates to:
  /// **'이메일로 로그인'**
  String get login_email;

  /// No description provided for @login_button.
  ///
  /// In ko, this message translates to:
  /// **'로그인'**
  String get login_button;

  /// No description provided for @login_notMember.
  ///
  /// In ko, this message translates to:
  /// **'아직 회원이 아니신가요?'**
  String get login_notMember;

  /// No description provided for @login_signup.
  ///
  /// In ko, this message translates to:
  /// **'회원가입'**
  String get login_signup;

  /// No description provided for @login_saveId.
  ///
  /// In ko, this message translates to:
  /// **'아이디 저장'**
  String get login_saveId;

  /// No description provided for @login_findIdPassword.
  ///
  /// In ko, this message translates to:
  /// **'아이디/비밀번호 찾기'**
  String get login_findIdPassword;

  /// No description provided for @input_email.
  ///
  /// In ko, this message translates to:
  /// **'이메일'**
  String get input_email;

  /// No description provided for @input_email_hint.
  ///
  /// In ko, this message translates to:
  /// **'이메일을 입력해 주세요'**
  String get input_email_hint;

  /// No description provided for @input_password.
  ///
  /// In ko, this message translates to:
  /// **'비밀번호'**
  String get input_password;

  /// No description provided for @input_password_hint.
  ///
  /// In ko, this message translates to:
  /// **'비밀번호를 입력해 주세요'**
  String get input_password_hint;

  /// No description provided for @input_name.
  ///
  /// In ko, this message translates to:
  /// **'이름'**
  String get input_name;

  /// No description provided for @input_name_hint.
  ///
  /// In ko, this message translates to:
  /// **'이름을 입력해 주세요'**
  String get input_name_hint;

  /// No description provided for @dialog_goSignup.
  ///
  /// In ko, this message translates to:
  /// **'회원가입하기'**
  String get dialog_goSignup;

  /// No description provided for @signup_title.
  ///
  /// In ko, this message translates to:
  /// **'가입하기'**
  String get signup_title;

  /// No description provided for @signup_confirmEmail.
  ///
  /// In ko, this message translates to:
  /// **'이메일을 확인해 주세요'**
  String get signup_confirmEmail;

  /// No description provided for @signup_button.
  ///
  /// In ko, this message translates to:
  /// **'회원가입'**
  String get signup_button;

  /// No description provided for @signup_alreadyMember.
  ///
  /// In ko, this message translates to:
  /// **'이미 계정이 있으신가요?'**
  String get signup_alreadyMember;

  /// No description provided for @signup_completeTitle.
  ///
  /// In ko, this message translates to:
  /// **'회원가입 완료'**
  String get signup_completeTitle;

  /// No description provided for @signup_completeMessage.
  ///
  /// In ko, this message translates to:
  /// **'회원가입이 완료되었습니다!\n로그인 후 서비스를 이용할 수 있습니다.'**
  String get signup_completeMessage;

  /// No description provided for @terms_agreeAll.
  ///
  /// In ko, this message translates to:
  /// **'전체 동의'**
  String get terms_agreeAll;

  /// No description provided for @terms_requiredTerms.
  ///
  /// In ko, this message translates to:
  /// **'[필수] 이용약관'**
  String get terms_requiredTerms;

  /// No description provided for @terms_requiredPrivacy.
  ///
  /// In ko, this message translates to:
  /// **'[필수] 개인정보 수집 · 이용'**
  String get terms_requiredPrivacy;

  /// No description provided for @terms_optionalMarketing.
  ///
  /// In ko, this message translates to:
  /// **'[선택] 소식 · 혜택 알림'**
  String get terms_optionalMarketing;

  /// No description provided for @terms_termsOfService.
  ///
  /// In ko, this message translates to:
  /// **'이용약관'**
  String get terms_termsOfService;

  /// No description provided for @terms_privacyPolicy.
  ///
  /// In ko, this message translates to:
  /// **'개인정보처리방침'**
  String get terms_privacyPolicy;

  /// No description provided for @terms_marketing.
  ///
  /// In ko, this message translates to:
  /// **'마케팅 정보 수신 동의'**
  String get terms_marketing;

  /// No description provided for @terms_sectionTitle.
  ///
  /// In ko, this message translates to:
  /// **'약관 및 정책'**
  String get terms_sectionTitle;

  /// No description provided for @forgot_title.
  ///
  /// In ko, this message translates to:
  /// **'비밀번호 찾기'**
  String get forgot_title;

  /// No description provided for @forgot_description.
  ///
  /// In ko, this message translates to:
  /// **'가입 시 사용한 이메일을 입력해 주세요.\n비밀번호 재설정 코드를 보내드립니다.'**
  String get forgot_description;

  /// No description provided for @btn_sendCode.
  ///
  /// In ko, this message translates to:
  /// **'코드 보내기'**
  String get btn_sendCode;

  /// No description provided for @forgot_codeTitle.
  ///
  /// In ko, this message translates to:
  /// **'코드 입력'**
  String get forgot_codeTitle;

  /// No description provided for @forgot_codeDescription.
  ///
  /// In ko, this message translates to:
  /// **'복구 코드가 귀하에게 전달되었습니다.\n전달 받은 코드를 2분안에 입력 하시길 바랍니다.'**
  String get forgot_codeDescription;

  /// No description provided for @forgot_codeSentTo.
  ///
  /// In ko, this message translates to:
  /// **'{destination}(으)로 코드를 보냈습니다.'**
  String forgot_codeSentTo(String destination);

  /// No description provided for @forgot_timeRemaining.
  ///
  /// In ko, this message translates to:
  /// **'코드 입력까지 {time} 남았습니다.'**
  String forgot_timeRemaining(String time);

  /// No description provided for @btn_resendCode.
  ///
  /// In ko, this message translates to:
  /// **'코드 다시 보내기'**
  String get btn_resendCode;

  /// No description provided for @forgot_newPasswordTitle.
  ///
  /// In ko, this message translates to:
  /// **'새로운 비밀번호'**
  String get forgot_newPasswordTitle;

  /// No description provided for @forgot_newPasswordDescription.
  ///
  /// In ko, this message translates to:
  /// **'새로운 비밀번호를 입력해 주세요,\n이전에 사용하신 비밀번호는 사용 하실 수 없습니다.'**
  String get forgot_newPasswordDescription;

  /// No description provided for @input_newPassword.
  ///
  /// In ko, this message translates to:
  /// **'새 비밀번호'**
  String get input_newPassword;

  /// No description provided for @input_confirmPassword.
  ///
  /// In ko, this message translates to:
  /// **'비밀번호 재입력'**
  String get input_confirmPassword;

  /// No description provided for @password_strength_weak.
  ///
  /// In ko, this message translates to:
  /// **'약함'**
  String get password_strength_weak;

  /// No description provided for @password_strength_medium.
  ///
  /// In ko, this message translates to:
  /// **'보통'**
  String get password_strength_medium;

  /// No description provided for @password_strength_strong.
  ///
  /// In ko, this message translates to:
  /// **'강함'**
  String get password_strength_strong;

  /// No description provided for @btn_resetComplete.
  ///
  /// In ko, this message translates to:
  /// **'재설정 완료'**
  String get btn_resetComplete;

  /// No description provided for @home_monthlyUnit.
  ///
  /// In ko, this message translates to:
  /// **'매월 단위'**
  String get home_monthlyUnit;

  /// No description provided for @home_weeklyUnit.
  ///
  /// In ko, this message translates to:
  /// **'매주 단위'**
  String get home_weeklyUnit;

  /// No description provided for @home_wciHealthStatus.
  ///
  /// In ko, this message translates to:
  /// **'WCI* 건강 상태'**
  String get home_wciHealthStatus;

  /// No description provided for @home_updatedAgo.
  ///
  /// In ko, this message translates to:
  /// **'{minutes}분 전에 업데이트됨'**
  String home_updatedAgo(int minutes);

  /// No description provided for @home_updatedHoursAgo.
  ///
  /// In ko, this message translates to:
  /// **'{hours}시간 전에 업데이트됨'**
  String home_updatedHoursAgo(int hours);

  /// No description provided for @home_updatedOnDate.
  ///
  /// In ko, this message translates to:
  /// **'{month}월 {day}일에 업데이트됨'**
  String home_updatedOnDate(int month, int day);

  /// No description provided for @home_noUpdateData.
  ///
  /// In ko, this message translates to:
  /// **'데이터 없음'**
  String get home_noUpdateData;

  /// No description provided for @home_enterDataPrompt.
  ///
  /// In ko, this message translates to:
  /// **'데이터를 입력해 {petName}의'**
  String home_enterDataPrompt(String petName);

  /// No description provided for @home_checkStatus.
  ///
  /// In ko, this message translates to:
  /// **'상태를 확인해 보세요.'**
  String get home_checkStatus;

  /// No description provided for @home_level.
  ///
  /// In ko, this message translates to:
  /// **'{level}단계'**
  String home_level(int level);

  /// No description provided for @home_weight.
  ///
  /// In ko, this message translates to:
  /// **'체중'**
  String get home_weight;

  /// No description provided for @home_weightHint.
  ///
  /// In ko, this message translates to:
  /// **'체중을 입력해주세요'**
  String get home_weightHint;

  /// No description provided for @home_food.
  ///
  /// In ko, this message translates to:
  /// **'사료'**
  String get home_food;

  /// No description provided for @home_foodHint.
  ///
  /// In ko, this message translates to:
  /// **'취식량을 입력해주세요'**
  String get home_foodHint;

  /// No description provided for @home_water.
  ///
  /// In ko, this message translates to:
  /// **'수분'**
  String get home_water;

  /// No description provided for @home_waterHint.
  ///
  /// In ko, this message translates to:
  /// **'음수량을 입력해주세요'**
  String get home_waterHint;

  /// No description provided for @home_recordsView.
  ///
  /// In ko, this message translates to:
  /// **'지난 기록'**
  String get home_recordsView;

  /// No description provided for @home_recordsViewHint.
  ///
  /// In ko, this message translates to:
  /// **'달력과 그래프로 봐요'**
  String get home_recordsViewHint;

  /// No description provided for @home_todayHealthSignal.
  ///
  /// In ko, this message translates to:
  /// **'오늘의'**
  String get home_todayHealthSignal;

  /// No description provided for @home_healthSignal.
  ///
  /// In ko, this message translates to:
  /// **'건강 신호'**
  String get home_healthSignal;

  /// No description provided for @home_monthFormat.
  ///
  /// In ko, this message translates to:
  /// **'{month}월'**
  String home_monthFormat(int month);

  /// No description provided for @home_weekFormat.
  ///
  /// In ko, this message translates to:
  /// **'{week}주'**
  String home_weekFormat(int week);

  /// No description provided for @wci_level1.
  ///
  /// In ko, this message translates to:
  /// **'몸이 가볍고 마른 인상이 강해요.\n식사량이나 컨디션을 한 번 더 살펴보는 게 좋아요.'**
  String get wci_level1;

  /// No description provided for @wci_level2.
  ///
  /// In ko, this message translates to:
  /// **'갈비뼈가 보이지는 않지만 살짝 만지면 쉽게 느껴져요.\n옆에서 봤을 때 배가 쏙 들어간 부분이 보여요.'**
  String get wci_level2;

  /// No description provided for @wci_level3.
  ///
  /// In ko, this message translates to:
  /// **'전체적인 체형은 안정적이에요.\n지금 습관을 유지하면서 가볍게 관찰해 주세요.'**
  String get wci_level3;

  /// No description provided for @wci_level4.
  ///
  /// In ko, this message translates to:
  /// **'몸이 전체적으로 둥글어 보여요.\n식사량과 간식을 한 번 점검해 보세요.'**
  String get wci_level4;

  /// No description provided for @wci_level5.
  ///
  /// In ko, this message translates to:
  /// **'전체적으로 무거운 인상이 들어요.\n건강을 위해 식단과 활동을 조절하는 것이 좋아요.'**
  String get wci_level5;

  /// No description provided for @weight_title.
  ///
  /// In ko, this message translates to:
  /// **'체중'**
  String get weight_title;

  /// No description provided for @weight_wciHealthStatus.
  ///
  /// In ko, this message translates to:
  /// **'WCI 건강 상태'**
  String get weight_wciHealthStatus;

  /// No description provided for @weight_inputWeight.
  ///
  /// In ko, this message translates to:
  /// **'체중 입력'**
  String get weight_inputWeight;

  /// No description provided for @weight_inputHint.
  ///
  /// In ko, this message translates to:
  /// **'예: 58.3'**
  String get weight_inputHint;

  /// No description provided for @weight_formula.
  ///
  /// In ko, this message translates to:
  /// **'계산 공식'**
  String get weight_formula;

  /// No description provided for @weight_formulaText.
  ///
  /// In ko, this message translates to:
  /// **'WCI(%) = (현재 체중 - 기준 체중) ÷ 기준 체중 × 100'**
  String get weight_formulaText;

  /// No description provided for @weight_calculation.
  ///
  /// In ko, this message translates to:
  /// **'계산 과정'**
  String get weight_calculation;

  /// No description provided for @weight_noData.
  ///
  /// In ko, this message translates to:
  /// **'데이터가 없습니다.'**
  String get weight_noData;

  /// No description provided for @weight_level0Title.
  ///
  /// In ko, this message translates to:
  /// **'Level 0'**
  String get weight_level0Title;

  /// No description provided for @weight_level0Desc.
  ///
  /// In ko, this message translates to:
  /// **'몸무게를 입력해 주세요'**
  String get weight_level0Desc;

  /// No description provided for @weight_level1Title.
  ///
  /// In ko, this message translates to:
  /// **'Level 1 | 가벼운 상태'**
  String get weight_level1Title;

  /// No description provided for @weight_level1Desc.
  ///
  /// In ko, this message translates to:
  /// **'몸이 많이 가벼워요. 식사량과 컨디션을 점검해 주세요.'**
  String get weight_level1Desc;

  /// No description provided for @weight_level2Title.
  ///
  /// In ko, this message translates to:
  /// **'Level 2 | 약간 가벼운 상태'**
  String get weight_level2Title;

  /// No description provided for @weight_level2Desc.
  ///
  /// In ko, this message translates to:
  /// **'슬림한 편이에요. 현재 습관을 유지하며 관찰하세요.'**
  String get weight_level2Desc;

  /// No description provided for @weight_level3Title.
  ///
  /// In ko, this message translates to:
  /// **'Level 3 | 이상적인 상태'**
  String get weight_level3Title;

  /// No description provided for @weight_level3Desc.
  ///
  /// In ko, this message translates to:
  /// **'체중 균형이 가장 좋은 범위에 있어요. 현재 상태를 유지하는 것이 좋아요.'**
  String get weight_level3Desc;

  /// No description provided for @weight_level4Title.
  ///
  /// In ko, this message translates to:
  /// **'Level 4 | 약간 무거운 상태'**
  String get weight_level4Title;

  /// No description provided for @weight_level4Desc.
  ///
  /// In ko, this message translates to:
  /// **'몸이 조금 묵직해 보여요. 식사 균형을 점검해 보세요.'**
  String get weight_level4Desc;

  /// No description provided for @weight_level5Title.
  ///
  /// In ko, this message translates to:
  /// **'Level 5 | 무거운 상태'**
  String get weight_level5Title;

  /// No description provided for @weight_level5Desc.
  ///
  /// In ko, this message translates to:
  /// **'체중이 많이 늘었어요. 식단과 활동 조절이 필요해요.'**
  String get weight_level5Desc;

  /// No description provided for @weight_unitGram.
  ///
  /// In ko, this message translates to:
  /// **'g'**
  String get weight_unitGram;

  /// No description provided for @weight_breedRange.
  ///
  /// In ko, this message translates to:
  /// **'품종별 체중 범위'**
  String get weight_breedRange;

  /// No description provided for @weight_breedRangeIdeal.
  ///
  /// In ko, this message translates to:
  /// **'이상적: {min}g - {max}g'**
  String weight_breedRangeIdeal(double min, double max);

  /// No description provided for @weight_breedRangeFull.
  ///
  /// In ko, this message translates to:
  /// **'범위: {min}g - {max}g'**
  String weight_breedRangeFull(double min, double max);

  /// No description provided for @weightDetail_title.
  ///
  /// In ko, this message translates to:
  /// **'기록'**
  String get weightDetail_title;

  /// No description provided for @weightDetail_headerLine1.
  ///
  /// In ko, this message translates to:
  /// **'꾸준히 기록을 남기며'**
  String get weightDetail_headerLine1;

  /// No description provided for @weightDetail_headerLine2.
  ///
  /// In ko, this message translates to:
  /// **'{petName} 체중 변화를 한 눈에!'**
  String weightDetail_headerLine2(String petName);

  /// No description provided for @weightDetail_subLine1.
  ///
  /// In ko, this message translates to:
  /// **'지금 바로 기록하고 우리 아이 건강 상태를'**
  String get weightDetail_subLine1;

  /// No description provided for @weightDetail_subLine2.
  ///
  /// In ko, this message translates to:
  /// **'편하게 관리해 보세요.'**
  String get weightDetail_subLine2;

  /// No description provided for @weightDetail_toggleWeek.
  ///
  /// In ko, this message translates to:
  /// **'주'**
  String get weightDetail_toggleWeek;

  /// No description provided for @weightDetail_toggleMonth.
  ///
  /// In ko, this message translates to:
  /// **'월'**
  String get weightDetail_toggleMonth;

  /// No description provided for @weightDetail_recordSummary.
  ///
  /// In ko, this message translates to:
  /// **'{petName}의 몸무게 총 {days}일 기록 중'**
  String weightDetail_recordSummary(String petName, int days);

  /// No description provided for @weightDetail_yearMonth.
  ///
  /// In ko, this message translates to:
  /// **'{year}년 {month}월'**
  String weightDetail_yearMonth(int year, int month);

  /// No description provided for @weightDetail_monthChartLabel.
  ///
  /// In ko, this message translates to:
  /// **'{month}월'**
  String weightDetail_monthChartLabel(int month);

  /// No description provided for @schedule_dateDisplay.
  ///
  /// In ko, this message translates to:
  /// **'{month}월 {day}일 ({weekday})'**
  String schedule_dateDisplay(int month, int day, String weekday);

  /// No description provided for @weightDetail_noPet.
  ///
  /// In ko, this message translates to:
  /// **'활성화된 펫이 없습니다. 펫을 먼저 추가해주세요.'**
  String get weightDetail_noPet;

  /// No description provided for @weightDetail_noSchedule.
  ///
  /// In ko, this message translates to:
  /// **'등록된 일정이 없습니다'**
  String get weightDetail_noSchedule;

  /// No description provided for @weightDetail_addScheduleHint.
  ///
  /// In ko, this message translates to:
  /// **'아래 버튼을 눌러 일정을 추가해보세요'**
  String get weightDetail_addScheduleHint;

  /// No description provided for @weightDetail_monthSchedule.
  ///
  /// In ko, this message translates to:
  /// **'이번 달 일정'**
  String get weightDetail_monthSchedule;

  /// No description provided for @weightDetail_dateSchedule.
  ///
  /// In ko, this message translates to:
  /// **'{month}월 {day}일 일정'**
  String weightDetail_dateSchedule(int month, int day);

  /// No description provided for @weightDetail_noScheduleOnDate.
  ///
  /// In ko, this message translates to:
  /// **'이 날에 등록된 일정이 없습니다'**
  String get weightDetail_noScheduleOnDate;

  /// No description provided for @weightDetail_noWeightRecord.
  ///
  /// In ko, this message translates to:
  /// **'이번 달 체중 기록이 없습니다'**
  String get weightDetail_noWeightRecord;

  /// No description provided for @weightDetail_monthWeightRecord.
  ///
  /// In ko, this message translates to:
  /// **'{month}월 체중 기록'**
  String weightDetail_monthWeightRecord(int month);

  /// No description provided for @btn_addRecord.
  ///
  /// In ko, this message translates to:
  /// **'기록 추가'**
  String get btn_addRecord;

  /// No description provided for @weightDetail_today.
  ///
  /// In ko, this message translates to:
  /// **'오늘'**
  String get weightDetail_today;

  /// No description provided for @profile_title.
  ///
  /// In ko, this message translates to:
  /// **'프로필'**
  String get profile_title;

  /// No description provided for @profile_myPets.
  ///
  /// In ko, this message translates to:
  /// **'나의 반려가족'**
  String get profile_myPets;

  /// No description provided for @profile_addNewPet.
  ///
  /// In ko, this message translates to:
  /// **'새로운 아이 등록하기'**
  String get profile_addNewPet;

  /// No description provided for @pet_delete.
  ///
  /// In ko, this message translates to:
  /// **'반려동물 삭제'**
  String get pet_delete;

  /// No description provided for @pet_deleteConfirmTitle.
  ///
  /// In ko, this message translates to:
  /// **'반려동물 삭제'**
  String get pet_deleteConfirmTitle;

  /// No description provided for @pet_deleteConfirmMessage.
  ///
  /// In ko, this message translates to:
  /// **'이 반려동물을 삭제하시겠습니까? 체중, 사료, 수분 기록 등 모든 관련 데이터가 영구적으로 삭제됩니다.'**
  String get pet_deleteConfirmMessage;

  /// No description provided for @pet_deleteConfirmButton.
  ///
  /// In ko, this message translates to:
  /// **'삭제'**
  String get pet_deleteConfirmButton;

  /// No description provided for @profile_socialAccounts.
  ///
  /// In ko, this message translates to:
  /// **'소셜 계정 연동'**
  String get profile_socialAccounts;

  /// No description provided for @profile_link.
  ///
  /// In ko, this message translates to:
  /// **'연동'**
  String get profile_link;

  /// No description provided for @profile_linked.
  ///
  /// In ko, this message translates to:
  /// **'연동됨'**
  String get profile_linked;

  /// No description provided for @profile_notLinked.
  ///
  /// In ko, this message translates to:
  /// **'미연동'**
  String get profile_notLinked;

  /// No description provided for @profile_unlink.
  ///
  /// In ko, this message translates to:
  /// **'해제'**
  String get profile_unlink;

  /// No description provided for @profile_appSupport.
  ///
  /// In ko, this message translates to:
  /// **'앱 지원'**
  String get profile_appSupport;

  /// No description provided for @profile_rateApp.
  ///
  /// In ko, this message translates to:
  /// **'앱 평가하기'**
  String get profile_rateApp;

  /// No description provided for @profile_accountManagement.
  ///
  /// In ko, this message translates to:
  /// **'계정 관리'**
  String get profile_accountManagement;

  /// No description provided for @profile_logout.
  ///
  /// In ko, this message translates to:
  /// **'로그아웃'**
  String get profile_logout;

  /// No description provided for @profile_deleteAccount.
  ///
  /// In ko, this message translates to:
  /// **'회원 탈퇴'**
  String get profile_deleteAccount;

  /// No description provided for @profile_noSpecies.
  ///
  /// In ko, this message translates to:
  /// **'종 정보 없음'**
  String get profile_noSpecies;

  /// No description provided for @profile_noAge.
  ///
  /// In ko, this message translates to:
  /// **'나이 정보 없음'**
  String get profile_noAge;

  /// No description provided for @profile_ageFormat.
  ///
  /// In ko, this message translates to:
  /// **'{years}년 {months}개월 {days}일'**
  String profile_ageFormat(int years, int months, int days);

  /// No description provided for @dialog_unlinkTitle.
  ///
  /// In ko, this message translates to:
  /// **'소셜 계정 연동 해제'**
  String get dialog_unlinkTitle;

  /// No description provided for @dialog_unlinkContent.
  ///
  /// In ko, this message translates to:
  /// **'{provider} 계정 연동을 해제하시겠습니까?'**
  String dialog_unlinkContent(String provider);

  /// No description provided for @dialog_logoutTitle.
  ///
  /// In ko, this message translates to:
  /// **'로그아웃'**
  String get dialog_logoutTitle;

  /// No description provided for @dialog_logoutContent.
  ///
  /// In ko, this message translates to:
  /// **'로그아웃 하시겠습니까?'**
  String get dialog_logoutContent;

  /// No description provided for @dialog_deleteAccountTitle.
  ///
  /// In ko, this message translates to:
  /// **'회원 탈퇴'**
  String get dialog_deleteAccountTitle;

  /// No description provided for @dialog_deleteAccountContent.
  ///
  /// In ko, this message translates to:
  /// **'탈퇴하시면 체중, 사료, 수분, 건강체크 등 기록된 모든 데이터가 영구적으로 삭제되며 복구할 수 없습니다.'**
  String get dialog_deleteAccountContent;

  /// No description provided for @dialog_deleteAccountFinalTitle.
  ///
  /// In ko, this message translates to:
  /// **'정말 탈퇴하시겠습니까?'**
  String get dialog_deleteAccountFinalTitle;

  /// No description provided for @dialog_deleteAccountFinalContent.
  ///
  /// In ko, this message translates to:
  /// **'이 작업은 되돌릴 수 없습니다.'**
  String get dialog_deleteAccountFinalContent;

  /// No description provided for @dialog_delete.
  ///
  /// In ko, this message translates to:
  /// **'탈퇴'**
  String get dialog_delete;

  /// No description provided for @pet_profile.
  ///
  /// In ko, this message translates to:
  /// **'프로필'**
  String get pet_profile;

  /// No description provided for @pet_name_hint.
  ///
  /// In ko, this message translates to:
  /// **'이름을 입력해 주세요'**
  String get pet_name_hint;

  /// No description provided for @pet_gender_hint.
  ///
  /// In ko, this message translates to:
  /// **'성별을 선택해 주세요'**
  String get pet_gender_hint;

  /// No description provided for @pet_weight_hint.
  ///
  /// In ko, this message translates to:
  /// **'몸무게'**
  String get pet_weight_hint;

  /// No description provided for @pet_birthday_hint.
  ///
  /// In ko, this message translates to:
  /// **'생일'**
  String get pet_birthday_hint;

  /// No description provided for @pet_adoptionDate_hint.
  ///
  /// In ko, this message translates to:
  /// **'가족이 된 날'**
  String get pet_adoptionDate_hint;

  /// No description provided for @pet_species_hint.
  ///
  /// In ko, this message translates to:
  /// **'종'**
  String get pet_species_hint;

  /// No description provided for @pet_genderMale.
  ///
  /// In ko, this message translates to:
  /// **'수컷'**
  String get pet_genderMale;

  /// No description provided for @pet_genderFemale.
  ///
  /// In ko, this message translates to:
  /// **'암컷'**
  String get pet_genderFemale;

  /// No description provided for @pet_genderUnknown.
  ///
  /// In ko, this message translates to:
  /// **'모름'**
  String get pet_genderUnknown;

  /// No description provided for @error_googleLogin.
  ///
  /// In ko, this message translates to:
  /// **'Google 로그인 중 오류가 발생했습니다.'**
  String get error_googleLogin;

  /// No description provided for @error_appleLogin.
  ///
  /// In ko, this message translates to:
  /// **'Apple 로그인 중 오류가 발생했습니다.'**
  String get error_appleLogin;

  /// No description provided for @error_login.
  ///
  /// In ko, this message translates to:
  /// **'로그인 중 오류가 발생했습니다.'**
  String get error_login;

  /// No description provided for @error_loginRetry.
  ///
  /// In ko, this message translates to:
  /// **'로그인 중 오류가 발생했습니다. 다시 시도해주세요.'**
  String get error_loginRetry;

  /// No description provided for @error_sendCode.
  ///
  /// In ko, this message translates to:
  /// **'코드 전송 중 오류가 발생했습니다.'**
  String get error_sendCode;

  /// No description provided for @error_invalidCode.
  ///
  /// In ko, this message translates to:
  /// **'코드가 맞지 않거나 시간이 지났어요'**
  String get error_invalidCode;

  /// No description provided for @error_passwordChange.
  ///
  /// In ko, this message translates to:
  /// **'비밀번호 변경 중 오류가 발생했습니다.'**
  String get error_passwordChange;

  /// No description provided for @error_unexpected.
  ///
  /// In ko, this message translates to:
  /// **'예상치 못한 오류가 발생했습니다. 다시 시도해 주세요.'**
  String get error_unexpected;

  /// No description provided for @error_saveFailed.
  ///
  /// In ko, this message translates to:
  /// **'저장 중 오류가 발생했습니다: {error}'**
  String error_saveFailed(String error);

  /// No description provided for @error_loadPet.
  ///
  /// In ko, this message translates to:
  /// **'펫 정보를 불러오는데 실패했습니다.'**
  String get error_loadPet;

  /// No description provided for @error_deleteAccount.
  ///
  /// In ko, this message translates to:
  /// **'회원 탈퇴에 실패했습니다. 다시 시도해주세요.'**
  String get error_deleteAccount;

  /// No description provided for @error_linkGoogle.
  ///
  /// In ko, this message translates to:
  /// **'Google 계정 연동에 실패했습니다.'**
  String get error_linkGoogle;

  /// No description provided for @error_linkApple.
  ///
  /// In ko, this message translates to:
  /// **'Apple 계정 연동에 실패했습니다.'**
  String get error_linkApple;

  /// No description provided for @error_unlinkFailed.
  ///
  /// In ko, this message translates to:
  /// **'{provider} 계정 연동 해제에 실패했습니다.'**
  String error_unlinkFailed(String provider);

  /// No description provided for @snackbar_codeResent.
  ///
  /// In ko, this message translates to:
  /// **'코드를 다시 보냈어요'**
  String get snackbar_codeResent;

  /// No description provided for @snackbar_passwordChanged.
  ///
  /// In ko, this message translates to:
  /// **'비밀번호를 바꿨어요'**
  String get snackbar_passwordChanged;

  /// No description provided for @snackbar_saved.
  ///
  /// In ko, this message translates to:
  /// **'저장되었습니다.'**
  String get snackbar_saved;

  /// No description provided for @snackbar_updated.
  ///
  /// In ko, this message translates to:
  /// **'수정되었습니다.'**
  String get snackbar_updated;

  /// No description provided for @snackbar_registered.
  ///
  /// In ko, this message translates to:
  /// **'등록되었습니다.'**
  String get snackbar_registered;

  /// No description provided for @snackbar_deleted.
  ///
  /// In ko, this message translates to:
  /// **'삭제되었습니다.'**
  String get snackbar_deleted;

  /// No description provided for @snackbar_googleLinked.
  ///
  /// In ko, this message translates to:
  /// **'Google 계정이 연동되었습니다.'**
  String get snackbar_googleLinked;

  /// No description provided for @snackbar_appleLinked.
  ///
  /// In ko, this message translates to:
  /// **'Apple 계정이 연동되었습니다.'**
  String get snackbar_appleLinked;

  /// No description provided for @snackbar_unlinked.
  ///
  /// In ko, this message translates to:
  /// **'{provider} 계정 연동이 해제되었습니다.'**
  String snackbar_unlinked(String provider);

  /// No description provided for @validation_enterEmail.
  ///
  /// In ko, this message translates to:
  /// **'이메일을 입력해 주세요.'**
  String get validation_enterEmail;

  /// No description provided for @validation_invalidEmail.
  ///
  /// In ko, this message translates to:
  /// **'올바른 이메일 형식을 입력해 주세요.'**
  String get validation_invalidEmail;

  /// No description provided for @validation_enterPassword.
  ///
  /// In ko, this message translates to:
  /// **'비밀번호를 입력해 주세요.'**
  String get validation_enterPassword;

  /// No description provided for @validation_passwordMin8.
  ///
  /// In ko, this message translates to:
  /// **'비밀번호는 8자 이상이어야 합니다'**
  String get validation_passwordMin8;

  /// No description provided for @validation_enterName.
  ///
  /// In ko, this message translates to:
  /// **'이름을 입력해 주세요'**
  String get validation_enterName;

  /// No description provided for @validation_checkInput.
  ///
  /// In ko, this message translates to:
  /// **'입력 정보를 확인해 주세요'**
  String get validation_checkInput;

  /// No description provided for @validation_enterNewPassword.
  ///
  /// In ko, this message translates to:
  /// **'새로운 비밀번호를 입력해 주세요.'**
  String get validation_enterNewPassword;

  /// No description provided for @validation_confirmPassword.
  ///
  /// In ko, this message translates to:
  /// **'비밀번호를 다시 입력해 주세요.'**
  String get validation_confirmPassword;

  /// No description provided for @validation_passwordMismatch.
  ///
  /// In ko, this message translates to:
  /// **'비밀번호가 일치하지 않습니다.'**
  String get validation_passwordMismatch;

  /// No description provided for @datetime_weekday_mon.
  ///
  /// In ko, this message translates to:
  /// **'월'**
  String get datetime_weekday_mon;

  /// No description provided for @datetime_weekday_tue.
  ///
  /// In ko, this message translates to:
  /// **'화'**
  String get datetime_weekday_tue;

  /// No description provided for @datetime_weekday_wed.
  ///
  /// In ko, this message translates to:
  /// **'수'**
  String get datetime_weekday_wed;

  /// No description provided for @datetime_weekday_thu.
  ///
  /// In ko, this message translates to:
  /// **'목'**
  String get datetime_weekday_thu;

  /// No description provided for @datetime_weekday_fri.
  ///
  /// In ko, this message translates to:
  /// **'금'**
  String get datetime_weekday_fri;

  /// No description provided for @datetime_weekday_sat.
  ///
  /// In ko, this message translates to:
  /// **'토'**
  String get datetime_weekday_sat;

  /// No description provided for @datetime_weekday_sun.
  ///
  /// In ko, this message translates to:
  /// **'일'**
  String get datetime_weekday_sun;

  /// No description provided for @datetime_dateFormat.
  ///
  /// In ko, this message translates to:
  /// **'{year}년 {month}월 {day}일 ({weekday})'**
  String datetime_dateFormat(int year, int month, int day, String weekday);

  /// No description provided for @datetime_dateShort.
  ///
  /// In ko, this message translates to:
  /// **'{month}/{day} ({weekday})'**
  String datetime_dateShort(int month, int day, String weekday);

  /// No description provided for @social_google.
  ///
  /// In ko, this message translates to:
  /// **'Google'**
  String get social_google;

  /// No description provided for @social_apple.
  ///
  /// In ko, this message translates to:
  /// **'Apple'**
  String get social_apple;

  /// No description provided for @profile_user.
  ///
  /// In ko, this message translates to:
  /// **'사용자'**
  String get profile_user;

  /// No description provided for @profile_userSuffix.
  ///
  /// In ko, this message translates to:
  /// **'님'**
  String get profile_userSuffix;

  /// No description provided for @profile_languageSettings.
  ///
  /// In ko, this message translates to:
  /// **'언어 설정'**
  String get profile_languageSettings;

  /// No description provided for @profile_languageSelect.
  ///
  /// In ko, this message translates to:
  /// **'언어 선택'**
  String get profile_languageSelect;

  /// No description provided for @profile_deviceDefault.
  ///
  /// In ko, this message translates to:
  /// **'기기 설정'**
  String get profile_deviceDefault;

  /// No description provided for @profile_deviceDefaultSubtitle.
  ///
  /// In ko, this message translates to:
  /// **'시스템 언어를 따릅니다'**
  String get profile_deviceDefaultSubtitle;

  /// No description provided for @profile_zeroDay.
  ///
  /// In ko, this message translates to:
  /// **'0일'**
  String get profile_zeroDay;

  /// No description provided for @bhi_title.
  ///
  /// In ko, this message translates to:
  /// **'건강 점수'**
  String get bhi_title;

  /// No description provided for @bhi_noDataTitle.
  ///
  /// In ko, this message translates to:
  /// **'건강 데이터가 아직 없습니다'**
  String get bhi_noDataTitle;

  /// No description provided for @bhi_noDataSubtitle.
  ///
  /// In ko, this message translates to:
  /// **'체중, 사료 데이터를 입력해주세요'**
  String get bhi_noDataSubtitle;

  /// No description provided for @bhi_scoreComposition.
  ///
  /// In ko, this message translates to:
  /// **'점수 구성'**
  String get bhi_scoreComposition;

  /// No description provided for @bhi_healthScore.
  ///
  /// In ko, this message translates to:
  /// **'BHI 건강 점수'**
  String get bhi_healthScore;

  /// No description provided for @bhi_scoreMax.
  ///
  /// In ko, this message translates to:
  /// **'/100'**
  String get bhi_scoreMax;

  /// No description provided for @bhi_noData.
  ///
  /// In ko, this message translates to:
  /// **'데이터 없음'**
  String get bhi_noData;

  /// No description provided for @bhi_wciLevel.
  ///
  /// In ko, this message translates to:
  /// **'WCI 레벨'**
  String get bhi_wciLevel;

  /// No description provided for @bhi_growthStage.
  ///
  /// In ko, this message translates to:
  /// **'성장 단계'**
  String get bhi_growthStage;

  /// No description provided for @bhi_stageNumber.
  ///
  /// In ko, this message translates to:
  /// **'{stage}단계'**
  String bhi_stageNumber(int stage);

  /// No description provided for @bhi_accuracyHint.
  ///
  /// In ko, this message translates to:
  /// **'기록을 오래 할수록 더 정확한 건강 점수를 확인할 수 있어요.'**
  String get bhi_accuracyHint;

  /// No description provided for @bhi_baseDate.
  ///
  /// In ko, this message translates to:
  /// **'기준 날짜: {date}'**
  String bhi_baseDate(String date);

  /// No description provided for @bhi_statusHealthy.
  ///
  /// In ko, this message translates to:
  /// **'건강한 상태'**
  String get bhi_statusHealthy;

  /// No description provided for @bhi_statusStable.
  ///
  /// In ko, this message translates to:
  /// **'안정적인 상태'**
  String get bhi_statusStable;

  /// No description provided for @bhi_statusCaution.
  ///
  /// In ko, this message translates to:
  /// **'주의가 필요해요'**
  String get bhi_statusCaution;

  /// No description provided for @bhi_statusManagement.
  ///
  /// In ko, this message translates to:
  /// **'관리가 필요해요'**
  String get bhi_statusManagement;

  /// No description provided for @bhi_statusInsufficient.
  ///
  /// In ko, this message translates to:
  /// **'데이터 부족'**
  String get bhi_statusInsufficient;

  /// No description provided for @bhi_descHealthy.
  ///
  /// In ko, this message translates to:
  /// **'체중, 식사, 수분 모두 양호합니다.\n지금 습관을 유지해 주세요.'**
  String get bhi_descHealthy;

  /// No description provided for @bhi_descStable.
  ///
  /// In ko, this message translates to:
  /// **'전반적으로 괜찮지만\n일부 항목을 확인해 보세요.'**
  String get bhi_descStable;

  /// No description provided for @bhi_descCaution.
  ///
  /// In ko, this message translates to:
  /// **'몇 가지 항목에서 변화가 감지되었어요.\n데이터를 확인해 보세요.'**
  String get bhi_descCaution;

  /// No description provided for @bhi_descManagement.
  ///
  /// In ko, this message translates to:
  /// **'건강 지표가 낮은 편이에요.\n식사량과 수분을 점검해 주세요.'**
  String get bhi_descManagement;

  /// No description provided for @bhi_descInsufficient.
  ///
  /// In ko, this message translates to:
  /// **'데이터를 입력하면 건강 점수를 확인할 수 있어요.'**
  String get bhi_descInsufficient;

  /// No description provided for @bhi_growthAdult.
  ///
  /// In ko, this message translates to:
  /// **'성체 (청년기)'**
  String get bhi_growthAdult;

  /// No description provided for @bhi_growthPostGrowth.
  ///
  /// In ko, this message translates to:
  /// **'후속 성장기'**
  String get bhi_growthPostGrowth;

  /// No description provided for @bhi_growthRapidGrowth.
  ///
  /// In ko, this message translates to:
  /// **'빠른 성장기'**
  String get bhi_growthRapidGrowth;

  /// No description provided for @food_title.
  ///
  /// In ko, this message translates to:
  /// **'사료'**
  String get food_title;

  /// No description provided for @food_addTitle.
  ///
  /// In ko, this message translates to:
  /// **'사료 추가'**
  String get food_addTitle;

  /// No description provided for @food_editTitle.
  ///
  /// In ko, this message translates to:
  /// **'사료 수정'**
  String get food_editTitle;

  /// No description provided for @food_nameLabel.
  ///
  /// In ko, this message translates to:
  /// **'사료 이름'**
  String get food_nameLabel;

  /// No description provided for @food_totalIntake.
  ///
  /// In ko, this message translates to:
  /// **'총 섭취량(g)'**
  String get food_totalIntake;

  /// No description provided for @food_targetAmount.
  ///
  /// In ko, this message translates to:
  /// **'목표 사료량(g)'**
  String get food_targetAmount;

  /// No description provided for @food_intakeCount.
  ///
  /// In ko, this message translates to:
  /// **'섭취 횟수(회)'**
  String get food_intakeCount;

  /// No description provided for @food_routine.
  ///
  /// In ko, this message translates to:
  /// **'사료 섭취 루틴'**
  String get food_routine;

  /// No description provided for @food_addFood.
  ///
  /// In ko, this message translates to:
  /// **'취식 중인 음식 등록하기'**
  String get food_addFood;

  /// No description provided for @food_dailyTarget.
  ///
  /// In ko, this message translates to:
  /// **'1일 목표 사료량'**
  String get food_dailyTarget;

  /// No description provided for @food_recommendedRange.
  ///
  /// In ko, this message translates to:
  /// **'권장 사료량: {min}~{max}g/일'**
  String food_recommendedRange(int min, int max);

  /// No description provided for @food_dailyCount.
  ///
  /// In ko, this message translates to:
  /// **'1일 섭취 횟수'**
  String get food_dailyCount;

  /// No description provided for @food_perMeal.
  ///
  /// In ko, this message translates to:
  /// **'1회 당: {amount}g씩'**
  String food_perMeal(int amount);

  /// No description provided for @food_timesCount.
  ///
  /// In ko, this message translates to:
  /// **'{count}회'**
  String food_timesCount(int count);

  /// No description provided for @pet_defaultName.
  ///
  /// In ko, this message translates to:
  /// **'새'**
  String get pet_defaultName;

  /// No description provided for @wciIndex_title.
  ///
  /// In ko, this message translates to:
  /// **'WCI 지수란?'**
  String get wciIndex_title;

  /// No description provided for @wciIndex_description.
  ///
  /// In ko, this message translates to:
  /// **'섭취 습관의 변화가 체중에 어떤 영향을 주고 있는지를\n백분율로 보여주는 건강 지표입니다.'**
  String get wciIndex_description;

  /// No description provided for @wciIndex_calculationMethod.
  ///
  /// In ko, this message translates to:
  /// **'계산 방법'**
  String get wciIndex_calculationMethod;

  /// No description provided for @wciIndex_levelCriteria.
  ///
  /// In ko, this message translates to:
  /// **'WCI 5단계 기준'**
  String get wciIndex_levelCriteria;

  /// No description provided for @chatbot_title.
  ///
  /// In ko, this message translates to:
  /// **'챗봇'**
  String get chatbot_title;

  /// No description provided for @chatbot_clearHistory.
  ///
  /// In ko, this message translates to:
  /// **'대화 내역 삭제'**
  String get chatbot_clearHistory;

  /// No description provided for @chatbot_clearHistoryConfirm.
  ///
  /// In ko, this message translates to:
  /// **'모든 대화 내역이 삭제됩니다. 계속하시겠습니까?'**
  String get chatbot_clearHistoryConfirm;

  /// No description provided for @chatbot_historyCleared.
  ///
  /// In ko, this message translates to:
  /// **'대화 내역이 삭제되었습니다.'**
  String get chatbot_historyCleared;

  /// No description provided for @chatbot_welcomeTitle.
  ///
  /// In ko, this message translates to:
  /// **'안녕하세요! 앵박사입니다!'**
  String get chatbot_welcomeTitle;

  /// No description provided for @chatbot_welcomeDescription.
  ///
  /// In ko, this message translates to:
  /// **'앵무새에 대해 궁금한 점이 있다면\n무엇이든 물어보세요!'**
  String get chatbot_welcomeDescription;

  /// No description provided for @chatbot_preparingAnswer.
  ///
  /// In ko, this message translates to:
  /// **'답변을 준비하고 있어요...'**
  String get chatbot_preparingAnswer;

  /// No description provided for @chatbot_aiError.
  ///
  /// In ko, this message translates to:
  /// **'AI 응답에 실패했어요. 잠시 후 다시 시도해 주세요.'**
  String get chatbot_aiError;

  /// No description provided for @chatbot_inputHint.
  ///
  /// In ko, this message translates to:
  /// **'궁금한 점을 입력하세요'**
  String get chatbot_inputHint;

  /// No description provided for @chatbot_suggestion1.
  ///
  /// In ko, this message translates to:
  /// **'초기 비타민 섭취량'**
  String get chatbot_suggestion1;

  /// No description provided for @chatbot_suggestion2.
  ///
  /// In ko, this message translates to:
  /// **'털 갈이 때 돌봄 방법'**
  String get chatbot_suggestion2;

  /// No description provided for @chatbot_suggestion3.
  ///
  /// In ko, this message translates to:
  /// **'건강검진 주기 추천'**
  String get chatbot_suggestion3;

  /// No description provided for @chatbot_suggestion4.
  ///
  /// In ko, this message translates to:
  /// **'체중 기록 팁'**
  String get chatbot_suggestion4;

  /// No description provided for @chatbot_aiCallFailed.
  ///
  /// In ko, this message translates to:
  /// **'AI 호출 실패: {error}'**
  String chatbot_aiCallFailed(String error);

  /// No description provided for @water_title.
  ///
  /// In ko, this message translates to:
  /// **'수분'**
  String get water_title;

  /// No description provided for @water_inputTitle.
  ///
  /// In ko, this message translates to:
  /// **'음수량 입력'**
  String get water_inputTitle;

  /// No description provided for @water_totalIntake.
  ///
  /// In ko, this message translates to:
  /// **'총 음수량(ml)'**
  String get water_totalIntake;

  /// No description provided for @water_intakeCount.
  ///
  /// In ko, this message translates to:
  /// **'섭취 횟수(회)'**
  String get water_intakeCount;

  /// No description provided for @water_routine.
  ///
  /// In ko, this message translates to:
  /// **'수분 섭취 루틴'**
  String get water_routine;

  /// No description provided for @water_water.
  ///
  /// In ko, this message translates to:
  /// **'물'**
  String get water_water;

  /// No description provided for @water_dailyTarget.
  ///
  /// In ko, this message translates to:
  /// **'1일 목표 음수량'**
  String get water_dailyTarget;

  /// No description provided for @water_recommendedRange.
  ///
  /// In ko, this message translates to:
  /// **'권장 음수량: {amount}ml/일'**
  String water_recommendedRange(String amount);

  /// No description provided for @water_dailyCount.
  ///
  /// In ko, this message translates to:
  /// **'1일 섭취 횟수'**
  String get water_dailyCount;

  /// No description provided for @water_perDrink.
  ///
  /// In ko, this message translates to:
  /// **'1회 당: {amount}ml씩'**
  String water_perDrink(String amount);

  /// No description provided for @water_timesCount.
  ///
  /// In ko, this message translates to:
  /// **'{count}회'**
  String water_timesCount(int count);

  /// No description provided for @water_tapToInput.
  ///
  /// In ko, this message translates to:
  /// **'탭하여 입력'**
  String get water_tapToInput;

  /// No description provided for @water_tapToEdit.
  ///
  /// In ko, this message translates to:
  /// **'탭하여 수정'**
  String get water_tapToEdit;

  /// No description provided for @weight_bodyWeight.
  ///
  /// In ko, this message translates to:
  /// **'몸무게*'**
  String get weight_bodyWeight;

  /// No description provided for @weight_addStickerHint.
  ///
  /// In ko, this message translates to:
  /// **'여기를 눌러 스티커를 추가해 보세요.'**
  String get weight_addStickerHint;

  /// No description provided for @weight_inputLabel.
  ///
  /// In ko, this message translates to:
  /// **'체중 입력 (g)'**
  String get weight_inputLabel;

  /// No description provided for @weight_recordSuccess.
  ///
  /// In ko, this message translates to:
  /// **'오늘의 체중이 기록되었습니다!'**
  String get weight_recordSuccess;

  /// No description provided for @weight_bcs1.
  ///
  /// In ko, this message translates to:
  /// **'뼈가 쉽게 만져지고 옆에서 봐도 매우 마른 모습이에요.\n조금 더 영양을 챙겨 주세요.'**
  String get weight_bcs1;

  /// No description provided for @weight_bcs2.
  ///
  /// In ko, this message translates to:
  /// **'갈비뼈가 잘 느껴지고 얇은 실루엣입니다.\n체중이 낮아진 편이라 조금 더 먹이를 늘려 주세요.'**
  String get weight_bcs2;

  /// No description provided for @weight_bcs3.
  ///
  /// In ko, this message translates to:
  /// **'갈비뼈가 보이진 않지만 살짝 만지면 쉽게 느껴져요.\n옆에서 봤을 때 배가 쑥 들어간 부분이 보여요.'**
  String get weight_bcs3;

  /// No description provided for @weight_bcs4.
  ///
  /// In ko, this message translates to:
  /// **'갈비뼈가 만져지지만 살짝 지방층이 느껴져요.\n옆모습이 둥글게 보이고 체중이 살짝 늘었어요.'**
  String get weight_bcs4;

  /// No description provided for @weight_bcs5.
  ///
  /// In ko, this message translates to:
  /// **'갈비뼈가 잘 만져지지 않고 옆모습이 동그랗게 보입니다.\n먹이량을 줄이고 활동량을 늘려 주세요.'**
  String get weight_bcs5;

  /// No description provided for @validation_enterWeight.
  ///
  /// In ko, this message translates to:
  /// **'체중을 입력해주세요.'**
  String get validation_enterWeight;

  /// No description provided for @validation_enterValidNumber.
  ///
  /// In ko, this message translates to:
  /// **'올바른 숫자를 입력해주세요.'**
  String get validation_enterValidNumber;

  /// No description provided for @validation_weightGreaterThanZero.
  ///
  /// In ko, this message translates to:
  /// **'체중은 0보다 커야 합니다.'**
  String get validation_weightGreaterThanZero;

  /// No description provided for @error_noPetFound.
  ///
  /// In ko, this message translates to:
  /// **'활성 펫을 찾을 수 없습니다.'**
  String get error_noPetFound;

  /// No description provided for @datetime_lunar.
  ///
  /// In ko, this message translates to:
  /// **'음력 {month}월 {day}일'**
  String datetime_lunar(int month, int day);

  /// No description provided for @datetime_weekdayFull_sun.
  ///
  /// In ko, this message translates to:
  /// **'일요일'**
  String get datetime_weekdayFull_sun;

  /// No description provided for @datetime_weekdayFull_mon.
  ///
  /// In ko, this message translates to:
  /// **'월요일'**
  String get datetime_weekdayFull_mon;

  /// No description provided for @datetime_weekdayFull_tue.
  ///
  /// In ko, this message translates to:
  /// **'화요일'**
  String get datetime_weekdayFull_tue;

  /// No description provided for @datetime_weekdayFull_wed.
  ///
  /// In ko, this message translates to:
  /// **'수요일'**
  String get datetime_weekdayFull_wed;

  /// No description provided for @datetime_weekdayFull_thu.
  ///
  /// In ko, this message translates to:
  /// **'목요일'**
  String get datetime_weekdayFull_thu;

  /// No description provided for @datetime_weekdayFull_fri.
  ///
  /// In ko, this message translates to:
  /// **'금요일'**
  String get datetime_weekdayFull_fri;

  /// No description provided for @datetime_weekdayFull_sat.
  ///
  /// In ko, this message translates to:
  /// **'토요일'**
  String get datetime_weekdayFull_sat;

  /// No description provided for @datetime_minutes.
  ///
  /// In ko, this message translates to:
  /// **'{minutes}분'**
  String datetime_minutes(int minutes);

  /// No description provided for @datetime_seconds.
  ///
  /// In ko, this message translates to:
  /// **'{seconds}초'**
  String datetime_seconds(int seconds);

  /// No description provided for @notification_title.
  ///
  /// In ko, this message translates to:
  /// **'알림'**
  String get notification_title;

  /// No description provided for @notification_markAllRead.
  ///
  /// In ko, this message translates to:
  /// **'모두 읽음'**
  String get notification_markAllRead;

  /// No description provided for @notification_empty.
  ///
  /// In ko, this message translates to:
  /// **'아직 알림이 없어요'**
  String get notification_empty;

  /// No description provided for @notification_deleteError.
  ///
  /// In ko, this message translates to:
  /// **'알림을 지우지 못했어요'**
  String get notification_deleteError;

  /// No description provided for @notification_emptyHint.
  ///
  /// In ko, this message translates to:
  /// **'새 소식이 오면 여기에서 볼 수 있어요'**
  String get notification_emptyHint;

  /// No description provided for @notification_loadFailed.
  ///
  /// In ko, this message translates to:
  /// **'알림을 불러오지 못했어요'**
  String get notification_loadFailed;

  /// No description provided for @notification_markReadFailed.
  ///
  /// In ko, this message translates to:
  /// **'읽음으로 바꾸지 못했어요'**
  String get notification_markReadFailed;

  /// No description provided for @notification_actionFailed.
  ///
  /// In ko, this message translates to:
  /// **'처리하지 못했어요. 다시 시도해 주세요'**
  String get notification_actionFailed;

  /// No description provided for @notification_today.
  ///
  /// In ko, this message translates to:
  /// **'오늘'**
  String get notification_today;

  /// No description provided for @notification_yesterday.
  ///
  /// In ko, this message translates to:
  /// **'어제'**
  String get notification_yesterday;

  /// No description provided for @notification_earlier.
  ///
  /// In ko, this message translates to:
  /// **'이전'**
  String get notification_earlier;

  /// No description provided for @notification_yesterdayAt.
  ///
  /// In ko, this message translates to:
  /// **'어제 {time}'**
  String notification_yesterdayAt(String time);

  /// No description provided for @notification_unread.
  ///
  /// In ko, this message translates to:
  /// **'읽지 않음'**
  String get notification_unread;

  /// No description provided for @notification_openUnread.
  ///
  /// In ko, this message translates to:
  /// **'알림, 읽지 않은 알림 있음'**
  String get notification_openUnread;

  /// No description provided for @notification_justNow.
  ///
  /// In ko, this message translates to:
  /// **'방금 전'**
  String get notification_justNow;

  /// No description provided for @notification_minutesAgo.
  ///
  /// In ko, this message translates to:
  /// **'{minutes}분 전'**
  String notification_minutesAgo(int minutes);

  /// No description provided for @notification_hoursAgo.
  ///
  /// In ko, this message translates to:
  /// **'{hours}시간 전'**
  String notification_hoursAgo(int hours);

  /// No description provided for @schedule_saveError.
  ///
  /// In ko, this message translates to:
  /// **'일정 저장 중 오류가 발생했습니다.'**
  String get schedule_saveError;

  /// No description provided for @schedule_deleted.
  ///
  /// In ko, this message translates to:
  /// **'일정이 삭제되었습니다.'**
  String get schedule_deleted;

  /// No description provided for @schedule_deleteError.
  ///
  /// In ko, this message translates to:
  /// **'일정 삭제 중 오류가 발생했습니다.'**
  String get schedule_deleteError;

  /// No description provided for @schedule_reminderMinutes.
  ///
  /// In ko, this message translates to:
  /// **'{minutes}분 전'**
  String schedule_reminderMinutes(int minutes);

  /// No description provided for @btn_save.
  ///
  /// In ko, this message translates to:
  /// **'저장'**
  String get btn_save;

  /// No description provided for @btn_saveRecord.
  ///
  /// In ko, this message translates to:
  /// **'저장하기'**
  String get btn_saveRecord;

  /// No description provided for @error_network.
  ///
  /// In ko, this message translates to:
  /// **'네트워크 연결을 확인해 주세요.'**
  String get error_network;

  /// No description provided for @error_server.
  ///
  /// In ko, this message translates to:
  /// **'서버에 일시적인 문제가 발생했습니다. 잠시 후 다시 시도해 주세요.'**
  String get error_server;

  /// No description provided for @error_authRequired.
  ///
  /// In ko, this message translates to:
  /// **'로그인이 필요합니다.'**
  String get error_authRequired;

  /// No description provided for @error_conflict.
  ///
  /// In ko, this message translates to:
  /// **'이미 등록된 정보가 있습니다.'**
  String get error_conflict;

  /// No description provided for @error_invalidData.
  ///
  /// In ko, this message translates to:
  /// **'입력 정보를 다시 확인해 주세요.'**
  String get error_invalidData;

  /// No description provided for @error_notFound.
  ///
  /// In ko, this message translates to:
  /// **'요청하신 정보를 찾을 수 없습니다.'**
  String get error_notFound;

  /// No description provided for @error_savePetFailed.
  ///
  /// In ko, this message translates to:
  /// **'펫 정보 저장에 실패했습니다. 다시 시도해 주세요.'**
  String get error_savePetFailed;

  /// No description provided for @error_saveWeightFailed.
  ///
  /// In ko, this message translates to:
  /// **'체중 기록 저장에 실패했습니다. 다시 시도해 주세요.'**
  String get error_saveWeightFailed;

  /// No description provided for @error_loginInvalidCredentials.
  ///
  /// In ko, this message translates to:
  /// **'이메일 또는 비밀번호가 맞지 않아요. Apple이나 Google로 가입했다면 그 방법으로 로그인해 주세요.'**
  String get error_loginInvalidCredentials;

  /// No description provided for @error_loginUserNotFound.
  ///
  /// In ko, this message translates to:
  /// **'등록되지 않은 이메일입니다.'**
  String get error_loginUserNotFound;

  /// No description provided for @error_signupEmailExists.
  ///
  /// In ko, this message translates to:
  /// **'이미 가입된 이메일입니다. 로그인해 주세요.'**
  String get error_signupEmailExists;

  /// No description provided for @error_signupInvalidData.
  ///
  /// In ko, this message translates to:
  /// **'입력 정보를 다시 확인해 주세요. (비밀번호는 8자 이상)'**
  String get error_signupInvalidData;

  /// No description provided for @error_forgotPasswordUserNotFound.
  ///
  /// In ko, this message translates to:
  /// **'해당 이메일로 가입된 계정이 없습니다.'**
  String get error_forgotPasswordUserNotFound;

  /// No description provided for @error_tooManyRequests.
  ///
  /// In ko, this message translates to:
  /// **'요청이 너무 많습니다. 잠시 후 다시 시도해 주세요.'**
  String get error_tooManyRequests;

  /// No description provided for @error_socialAccountConflict.
  ///
  /// In ko, this message translates to:
  /// **'이미 다른 계정에 연동된 소셜 계정입니다.'**
  String get error_socialAccountConflict;

  /// No description provided for @snackbar_savedOffline.
  ///
  /// In ko, this message translates to:
  /// **'오프라인으로 저장되었습니다. 연결 시 자동 동기화됩니다.'**
  String get snackbar_savedOffline;

  /// No description provided for @coach_wciCard_title.
  ///
  /// In ko, this message translates to:
  /// **'건강 상태'**
  String get coach_wciCard_title;

  /// No description provided for @coach_wciCard_body.
  ///
  /// In ko, this message translates to:
  /// **'WCI 건강 상태를 확인하세요.\n데이터가 쌓일수록 더 정확해져요!'**
  String get coach_wciCard_body;

  /// No description provided for @coach_weightCard_title.
  ///
  /// In ko, this message translates to:
  /// **'체중 기록'**
  String get coach_weightCard_title;

  /// No description provided for @coach_weightCard_body.
  ///
  /// In ko, this message translates to:
  /// **'여기서 체중을 기록해보세요!\n매일 기록하면 건강 변화를 추적할 수 있어요.'**
  String get coach_weightCard_body;

  /// No description provided for @coach_foodCard_title.
  ///
  /// In ko, this message translates to:
  /// **'사료 기록'**
  String get coach_foodCard_title;

  /// No description provided for @coach_foodCard_body.
  ///
  /// In ko, this message translates to:
  /// **'사료 취식량을 기록해보세요.\n정확한 건강 분석에 도움이 돼요.'**
  String get coach_foodCard_body;

  /// No description provided for @coach_healthSignalCard_title.
  ///
  /// In ko, this message translates to:
  /// **'오늘의 건강 신호'**
  String get coach_healthSignalCard_title;

  /// No description provided for @coach_healthSignalCard_body.
  ///
  /// In ko, this message translates to:
  /// **'AI가 분석한 건강 신호를 확인해보세요.'**
  String get coach_healthSignalCard_body;

  /// No description provided for @coach_waterCard_title.
  ///
  /// In ko, this message translates to:
  /// **'수분 기록'**
  String get coach_waterCard_title;

  /// No description provided for @coach_waterCard_body.
  ///
  /// In ko, this message translates to:
  /// **'음수량을 기록해보세요.\n수분 섭취도 건강 관리의 중요한 요소예요.'**
  String get coach_waterCard_body;

  /// No description provided for @coach_recordsView_title.
  ///
  /// In ko, this message translates to:
  /// **'지난 기록'**
  String get coach_recordsView_title;

  /// No description provided for @coach_recordsView_body.
  ///
  /// In ko, this message translates to:
  /// **'여기서 체중 변화와 일일 기록을\n한눈에 확인할 수 있어요.'**
  String get coach_recordsView_body;

  /// No description provided for @coach_chatbotTab_title.
  ///
  /// In ko, this message translates to:
  /// **'앵박사'**
  String get coach_chatbotTab_title;

  /// No description provided for @coach_chatbotTab_body.
  ///
  /// In ko, this message translates to:
  /// **'앵무새에 대해 궁금한 점이 있다면\nAI 앵박사에게 물어보세요!'**
  String get coach_chatbotTab_body;

  /// No description provided for @coach_aiHealthCheck_title.
  ///
  /// In ko, this message translates to:
  /// **'AI 건강체크'**
  String get coach_aiHealthCheck_title;

  /// No description provided for @coach_aiHealthCheck_body.
  ///
  /// In ko, this message translates to:
  /// **'사진 한 장으로 건강 상태를 AI가 분석해드려요.\n탭해서 바로 시작해보세요!'**
  String get coach_aiHealthCheck_body;

  /// No description provided for @coach_insights_title.
  ///
  /// In ko, this message translates to:
  /// **'주간 인사이트'**
  String get coach_insights_title;

  /// No description provided for @coach_insights_body.
  ///
  /// In ko, this message translates to:
  /// **'AI가 분석한 건강 인사이트를 확인하세요.\n기록이 쌓일수록 더 정확해져요.'**
  String get coach_insights_body;

  /// No description provided for @coach_recordToggle_title.
  ///
  /// In ko, this message translates to:
  /// **'기간 전환'**
  String get coach_recordToggle_title;

  /// No description provided for @coach_recordToggle_body.
  ///
  /// In ko, this message translates to:
  /// **'주간/월간 버튼을 눌러 기간별 체중 변화를 확인하세요.'**
  String get coach_recordToggle_body;

  /// No description provided for @coach_recordChart_title.
  ///
  /// In ko, this message translates to:
  /// **'체중 차트'**
  String get coach_recordChart_title;

  /// No description provided for @coach_recordChart_body.
  ///
  /// In ko, this message translates to:
  /// **'차트에서 체중 추이를 한눈에 확인할 수 있어요.'**
  String get coach_recordChart_body;

  /// No description provided for @coach_recordCalendar_title.
  ///
  /// In ko, this message translates to:
  /// **'캘린더'**
  String get coach_recordCalendar_title;

  /// No description provided for @coach_recordCalendar_body.
  ///
  /// In ko, this message translates to:
  /// **'날짜를 선택하면 해당 날의 기록을 볼 수 있어요.'**
  String get coach_recordCalendar_body;

  /// No description provided for @coach_recordAddBtn_title.
  ///
  /// In ko, this message translates to:
  /// **'기록 추가'**
  String get coach_recordAddBtn_title;

  /// No description provided for @coach_recordAddBtn_body.
  ///
  /// In ko, this message translates to:
  /// **'이 버튼을 눌러 일일 기록을 남기세요.'**
  String get coach_recordAddBtn_body;

  /// No description provided for @coach_recordSchedule_title.
  ///
  /// In ko, this message translates to:
  /// **'일정 관리'**
  String get coach_recordSchedule_title;

  /// No description provided for @coach_recordSchedule_body.
  ///
  /// In ko, this message translates to:
  /// **'선택한 날짜의 일정을 확인하고 관리하세요.\n병원 방문, 투약 일정 등을 기록할 수 있어요.'**
  String get coach_recordSchedule_body;

  /// No description provided for @coach_recordDailyRecord_title.
  ///
  /// In ko, this message translates to:
  /// **'일일 기록'**
  String get coach_recordDailyRecord_title;

  /// No description provided for @coach_recordDailyRecord_body.
  ///
  /// In ko, this message translates to:
  /// **'매일의 상태와 특이사항을 기록하세요.\n건강 패턴 파악에 도움이 돼요.'**
  String get coach_recordDailyRecord_body;

  /// No description provided for @coach_chatSuggestion_title.
  ///
  /// In ko, this message translates to:
  /// **'추천 질문'**
  String get coach_chatSuggestion_title;

  /// No description provided for @coach_chatSuggestion_body.
  ///
  /// In ko, this message translates to:
  /// **'궁금한 주제를 탭하면 바로 AI에게 물어볼 수 있어요.'**
  String get coach_chatSuggestion_body;

  /// No description provided for @coach_chatInput_title.
  ///
  /// In ko, this message translates to:
  /// **'질문 입력'**
  String get coach_chatInput_title;

  /// No description provided for @coach_chatInput_body.
  ///
  /// In ko, this message translates to:
  /// **'직접 질문을 입력해서 앵박사에게 물어보세요.'**
  String get coach_chatInput_body;

  /// No description provided for @coach_next.
  ///
  /// In ko, this message translates to:
  /// **'다음'**
  String get coach_next;

  /// No description provided for @coach_gotIt.
  ///
  /// In ko, this message translates to:
  /// **'알겠어요!'**
  String get coach_gotIt;

  /// No description provided for @coach_skip.
  ///
  /// In ko, this message translates to:
  /// **'건너뛰기'**
  String get coach_skip;

  /// No description provided for @coach_foodToggle_title.
  ///
  /// In ko, this message translates to:
  /// **'식단 유형'**
  String get coach_foodToggle_title;

  /// No description provided for @coach_foodToggle_body.
  ///
  /// In ko, this message translates to:
  /// **'배식과 취식을 전환해서 제공량과 섭취량을 모두 기록하세요.'**
  String get coach_foodToggle_body;

  /// No description provided for @coach_foodAdd_title.
  ///
  /// In ko, this message translates to:
  /// **'사료 추가'**
  String get coach_foodAdd_title;

  /// No description provided for @coach_foodAdd_body.
  ///
  /// In ko, this message translates to:
  /// **'여기를 탭해서 사료 이름, 양, 시간을 기록하세요.'**
  String get coach_foodAdd_body;

  /// No description provided for @coach_foodSave_title.
  ///
  /// In ko, this message translates to:
  /// **'변경사항 저장'**
  String get coach_foodSave_title;

  /// No description provided for @coach_foodSave_body.
  ///
  /// In ko, this message translates to:
  /// **'저장을 잊지 마세요! 온라인 시 자동으로 동기화됩니다.'**
  String get coach_foodSave_body;

  /// No description provided for @coach_waterIcon_title.
  ///
  /// In ko, this message translates to:
  /// **'음수량 기록'**
  String get coach_waterIcon_title;

  /// No description provided for @coach_waterIcon_body.
  ///
  /// In ko, this message translates to:
  /// **'물 아이콘을 탭해서 섭취량을 늘리세요. 길게 눌러 직접 입력할 수도 있어요.'**
  String get coach_waterIcon_body;

  /// No description provided for @coach_waterTarget_title.
  ///
  /// In ko, this message translates to:
  /// **'일일 목표'**
  String get coach_waterTarget_title;

  /// No description provided for @coach_waterTarget_body.
  ///
  /// In ko, this message translates to:
  /// **'권장 일일 음수량이 표시됩니다. 충분한 수분 섭취가 중요해요!'**
  String get coach_waterTarget_body;

  /// No description provided for @coach_weightGauge_title.
  ///
  /// In ko, this message translates to:
  /// **'체중 컨디션 지수'**
  String get coach_weightGauge_title;

  /// No description provided for @coach_weightGauge_body.
  ///
  /// In ko, this message translates to:
  /// **'품종별 건강 체중 범위를 확인할 수 있어요.'**
  String get coach_weightGauge_body;

  /// No description provided for @coach_weightInput_title.
  ///
  /// In ko, this message translates to:
  /// **'체중 입력'**
  String get coach_weightInput_title;

  /// No description provided for @coach_weightInput_body.
  ///
  /// In ko, this message translates to:
  /// **'그램 단위로 입력하세요. 아침에 측정하면 일관성 있게 기록할 수 있어요!'**
  String get coach_weightInput_body;

  /// No description provided for @coach_weightTime_title.
  ///
  /// In ko, this message translates to:
  /// **'측정 시간'**
  String get coach_weightTime_title;

  /// No description provided for @coach_weightTime_body.
  ///
  /// In ko, this message translates to:
  /// **'체중을 측정한 시간을 선택하세요. 하루에 여러 번 기록할 수 있어요.'**
  String get coach_weightTime_body;

  /// No description provided for @coach_weightSave_title.
  ///
  /// In ko, this message translates to:
  /// **'기록 저장'**
  String get coach_weightSave_title;

  /// No description provided for @coach_weightSave_body.
  ///
  /// In ko, this message translates to:
  /// **'탭해서 저장하세요. 데이터가 성장 추이와 건강 변화를 감지하는 데 도움이 돼요.'**
  String get coach_weightSave_body;

  /// No description provided for @coach_hcHistory_title.
  ///
  /// In ko, this message translates to:
  /// **'기록 보기'**
  String get coach_hcHistory_title;

  /// No description provided for @coach_hcHistory_body.
  ///
  /// In ko, this message translates to:
  /// **'과거 건강 체크 기록을 확인하세요. 시간에 따른 패턴을 추적할 수 있어요.'**
  String get coach_hcHistory_body;

  /// No description provided for @coach_hcModes_title.
  ///
  /// In ko, this message translates to:
  /// **'체크 유형 선택'**
  String get coach_hcModes_title;

  /// No description provided for @coach_hcModes_body.
  ///
  /// In ko, this message translates to:
  /// **'전체 건강은 Full Body, 특정 부위는 Part-Specific, 배설물/사료는 해당 모드를 선택하세요.'**
  String get coach_hcModes_body;

  /// No description provided for @coach_hcHistoryVet_title.
  ///
  /// In ko, this message translates to:
  /// **'수의사 리포트'**
  String get coach_hcHistoryVet_title;

  /// No description provided for @coach_hcHistoryVet_body.
  ///
  /// In ko, this message translates to:
  /// **'수의사용 종합 리포트를 받아보세요.'**
  String get coach_hcHistoryVet_body;

  /// No description provided for @coach_hcHistoryShare_title.
  ///
  /// In ko, this message translates to:
  /// **'리포트 공유'**
  String get coach_hcHistoryShare_title;

  /// No description provided for @coach_hcHistoryShare_body.
  ///
  /// In ko, this message translates to:
  /// **'이메일이나 메시징 앱으로 건강 리포트를 공유하세요.'**
  String get coach_hcHistoryShare_body;

  /// No description provided for @coach_hcHistorySwipe_title.
  ///
  /// In ko, this message translates to:
  /// **'스와이프 삭제'**
  String get coach_hcHistorySwipe_title;

  /// No description provided for @coach_hcHistorySwipe_body.
  ///
  /// In ko, this message translates to:
  /// **'기록 카드를 왼쪽으로 밀어 삭제하세요. 삭제는 되돌릴 수 없으니 주의하세요!'**
  String get coach_hcHistorySwipe_body;

  /// No description provided for @coach_hcResultConfidence_title.
  ///
  /// In ko, this message translates to:
  /// **'신뢰도 점수'**
  String get coach_hcResultConfidence_title;

  /// No description provided for @coach_hcResultConfidence_body.
  ///
  /// In ko, this message translates to:
  /// **'AI 분석의 신뢰도를 나타냅니다. 높을수록 좋지만, 우려 사항은 항상 수의사와 상담하세요.'**
  String get coach_hcResultConfidence_body;

  /// No description provided for @coach_hcResultFindings_title.
  ///
  /// In ko, this message translates to:
  /// **'분석 결과'**
  String get coach_hcResultFindings_title;

  /// No description provided for @coach_hcResultFindings_body.
  ///
  /// In ko, this message translates to:
  /// **'AI 건강 체크의 세부 관찰 내용입니다. 카드를 탭해 자세히 보세요.'**
  String get coach_hcResultFindings_body;

  /// No description provided for @coach_hcResultRecheck_title.
  ///
  /// In ko, this message translates to:
  /// **'재검사 가능'**
  String get coach_hcResultRecheck_title;

  /// No description provided for @coach_hcResultRecheck_body.
  ///
  /// In ko, this message translates to:
  /// **'만족스럽지 않으세요? 다른 사진을 찍어 즉시 재검사할 수 있어요.'**
  String get coach_hcResultRecheck_body;

  /// No description provided for @coach_bhiRing_title.
  ///
  /// In ko, this message translates to:
  /// **'건강 지수'**
  String get coach_bhiRing_title;

  /// No description provided for @coach_bhiRing_body.
  ///
  /// In ko, this message translates to:
  /// **'체중, 사료, 수분 데이터로 계산된 100점 만점 건강 점수입니다.'**
  String get coach_bhiRing_body;

  /// No description provided for @coach_bhiBreakdown_title.
  ///
  /// In ko, this message translates to:
  /// **'점수 구성'**
  String get coach_bhiBreakdown_title;

  /// No description provided for @coach_bhiBreakdown_body.
  ///
  /// In ko, this message translates to:
  /// **'체중(60점), 사료(25점), 수분(15점)이 총점에 어떻게 기여하는지 확인하세요.'**
  String get coach_bhiBreakdown_body;

  /// No description provided for @coach_profileAddPet_title.
  ///
  /// In ko, this message translates to:
  /// **'반려동물 추가'**
  String get coach_profileAddPet_title;

  /// No description provided for @coach_profileAddPet_body.
  ///
  /// In ko, this message translates to:
  /// **'여러 마리를 키우시나요? 여기서 추가하고 프로필을 쉽게 전환하세요.'**
  String get coach_profileAddPet_body;

  /// No description provided for @coach_profilePetCard_title.
  ///
  /// In ko, this message translates to:
  /// **'활성 반려동물 선택'**
  String get coach_profilePetCard_title;

  /// No description provided for @coach_profilePetCard_body.
  ///
  /// In ko, this message translates to:
  /// **'펫 카드를 탭해 전환하세요. 활성 펫의 데이터가 앱 전체에 표시됩니다.'**
  String get coach_profilePetCard_body;

  /// No description provided for @coach_petDetailImage_title.
  ///
  /// In ko, this message translates to:
  /// **'펫 사진 추가'**
  String get coach_petDetailImage_title;

  /// No description provided for @coach_petDetailImage_body.
  ///
  /// In ko, this message translates to:
  /// **'탭해서 반려조의 사진을 업로드하세요. 한눈에 식별하는 데 도움이 돼요!'**
  String get coach_petDetailImage_body;

  /// No description provided for @coach_petDetailInfo_title.
  ///
  /// In ko, this message translates to:
  /// **'기본 정보'**
  String get coach_petDetailInfo_title;

  /// No description provided for @coach_petDetailInfo_body.
  ///
  /// In ko, this message translates to:
  /// **'성별, 생년월일, 품종을 입력하면 더 정확한 건강 권장사항을 받을 수 있어요.'**
  String get coach_petDetailInfo_body;

  /// No description provided for @coach_petDetailSave_title.
  ///
  /// In ko, this message translates to:
  /// **'프로필 저장'**
  String get coach_petDetailSave_title;

  /// No description provided for @coach_petDetailSave_body.
  ///
  /// In ko, this message translates to:
  /// **'변경사항을 저장하세요! 모든 기기에서 동기화됩니다.'**
  String get coach_petDetailSave_body;

  /// No description provided for @weight_selectTime.
  ///
  /// In ko, this message translates to:
  /// **'측정 시간'**
  String get weight_selectTime;

  /// No description provided for @weight_timeNotRecorded.
  ///
  /// In ko, this message translates to:
  /// **'시간 미기록'**
  String get weight_timeNotRecorded;

  /// No description provided for @weight_dailyAverage.
  ///
  /// In ko, this message translates to:
  /// **'일평균'**
  String get weight_dailyAverage;

  /// No description provided for @weight_multipleRecords.
  ///
  /// In ko, this message translates to:
  /// **'{count}회 측정'**
  String weight_multipleRecords(int count);

  /// No description provided for @weight_addAnother.
  ///
  /// In ko, this message translates to:
  /// **'추가 기록'**
  String get weight_addAnother;

  /// No description provided for @weight_deleteRecord.
  ///
  /// In ko, this message translates to:
  /// **'이 기록을 삭제하시겠습니까?'**
  String get weight_deleteRecord;

  /// No description provided for @weight_deleteConfirm.
  ///
  /// In ko, this message translates to:
  /// **'삭제'**
  String get weight_deleteConfirm;

  /// No description provided for @weight_amPeriod.
  ///
  /// In ko, this message translates to:
  /// **'오전'**
  String get weight_amPeriod;

  /// No description provided for @weight_pmPeriod.
  ///
  /// In ko, this message translates to:
  /// **'오후'**
  String get weight_pmPeriod;

  /// No description provided for @diet_serving.
  ///
  /// In ko, this message translates to:
  /// **'배식'**
  String get diet_serving;

  /// No description provided for @diet_eating.
  ///
  /// In ko, this message translates to:
  /// **'취식'**
  String get diet_eating;

  /// No description provided for @diet_addServing.
  ///
  /// In ko, this message translates to:
  /// **'배식 기록 추가'**
  String get diet_addServing;

  /// No description provided for @diet_addEating.
  ///
  /// In ko, this message translates to:
  /// **'취식 기록 추가'**
  String get diet_addEating;

  /// No description provided for @diet_addRecord.
  ///
  /// In ko, this message translates to:
  /// **'기록 추가'**
  String get diet_addRecord;

  /// No description provided for @diet_editRecord.
  ///
  /// In ko, this message translates to:
  /// **'기록 수정'**
  String get diet_editRecord;

  /// No description provided for @diet_recentFoods.
  ///
  /// In ko, this message translates to:
  /// **'최근 음식'**
  String get diet_recentFoods;

  /// No description provided for @diet_totalServed.
  ///
  /// In ko, this message translates to:
  /// **'총 배식량'**
  String get diet_totalServed;

  /// No description provided for @diet_totalEaten.
  ///
  /// In ko, this message translates to:
  /// **'총 취식량'**
  String get diet_totalEaten;

  /// No description provided for @diet_eatingRate.
  ///
  /// In ko, this message translates to:
  /// **'취식률'**
  String get diet_eatingRate;

  /// No description provided for @diet_eatingRateValue.
  ///
  /// In ko, this message translates to:
  /// **'{rate}%'**
  String diet_eatingRateValue(int rate);

  /// No description provided for @diet_selectTime.
  ///
  /// In ko, this message translates to:
  /// **'급여/섭취 시간'**
  String get diet_selectTime;

  /// No description provided for @diet_servingSummary.
  ///
  /// In ko, this message translates to:
  /// **'배식 {count}회 · {grams}g'**
  String diet_servingSummary(int count, String grams);

  /// No description provided for @diet_eatingSummary.
  ///
  /// In ko, this message translates to:
  /// **'취식 {count}회 · {grams}g'**
  String diet_eatingSummary(int count, String grams);

  /// No description provided for @diet_selectType.
  ///
  /// In ko, this message translates to:
  /// **'기록 유형'**
  String get diet_selectType;

  /// No description provided for @diet_foodName.
  ///
  /// In ko, this message translates to:
  /// **'음식 이름'**
  String get diet_foodName;

  /// No description provided for @diet_amount.
  ///
  /// In ko, this message translates to:
  /// **'양(g)'**
  String get diet_amount;

  /// No description provided for @diet_memo.
  ///
  /// In ko, this message translates to:
  /// **'메모 (선택)'**
  String get diet_memo;

  /// No description provided for @diet_noServingExists.
  ///
  /// In ko, this message translates to:
  /// **'배식 기록이 없습니다. 취식 기록을 추가하려면 먼저 배식을 등록해 주세요.'**
  String get diet_noServingExists;

  /// No description provided for @diet_eatingExceedsServing.
  ///
  /// In ko, this message translates to:
  /// **'취식량이 배식량을 초과할 수 없습니다. (남은 배식량: {remaining}g)'**
  String diet_eatingExceedsServing(String remaining);

  /// No description provided for @faq_title.
  ///
  /// In ko, this message translates to:
  /// **'자주 묻는 질문'**
  String get faq_title;

  /// No description provided for @faq_categoryGeneral.
  ///
  /// In ko, this message translates to:
  /// **'일반'**
  String get faq_categoryGeneral;

  /// No description provided for @faq_categoryUsage.
  ///
  /// In ko, this message translates to:
  /// **'기능 사용법'**
  String get faq_categoryUsage;

  /// No description provided for @faq_categoryAccount.
  ///
  /// In ko, this message translates to:
  /// **'계정 관리'**
  String get faq_categoryAccount;

  /// No description provided for @faq_categoryPet.
  ///
  /// In ko, this message translates to:
  /// **'반려동물 관리'**
  String get faq_categoryPet;

  /// No description provided for @faq_q1.
  ///
  /// In ko, this message translates to:
  /// **'이 앱은 무료인가요?'**
  String get faq_q1;

  /// No description provided for @faq_a1.
  ///
  /// In ko, this message translates to:
  /// **'네, Perch Care는 무료로 이용할 수 있어요. 앵박사 질문과 사진 확인도 무료이고, 매달 쓸 수 있는 횟수는 매월 1일에 다시 채워져요. 이번 달 남은 질문 수는 앵박사 탭에서 볼 수 있어요.'**
  String get faq_a1;

  /// No description provided for @faq_q2.
  ///
  /// In ko, this message translates to:
  /// **'AI 건강 분석은 얼마나 정확한가요?'**
  String get faq_q2;

  /// No description provided for @faq_a2.
  ///
  /// In ko, this message translates to:
  /// **'AI 분석은 참고용이며, 정확한 진단을 대체하지 않습니다. 반려동물의 건강에 이상이 있다면 반드시 수의사와 상담해 주세요.'**
  String get faq_a2;

  /// No description provided for @faq_q3.
  ///
  /// In ko, this message translates to:
  /// **'데이터는 안전하게 보존되나요?'**
  String get faq_q3;

  /// No description provided for @faq_a3.
  ///
  /// In ko, this message translates to:
  /// **'모든 데이터는 암호화되어 안전하게 서버에 저장됩니다. 기기를 변경하더라도 로그인하면 데이터가 복원됩니다.'**
  String get faq_a3;

  /// No description provided for @faq_q4.
  ///
  /// In ko, this message translates to:
  /// **'체중은 어떻게 기록하나요?'**
  String get faq_q4;

  /// No description provided for @faq_a4.
  ///
  /// In ko, this message translates to:
  /// **'기록 탭에서 체중 카드를 탭한 뒤 날짜를 선택하고 체중(g)을 입력하면 됩니다.'**
  String get faq_a4;

  /// No description provided for @faq_q5.
  ///
  /// In ko, this message translates to:
  /// **'사료 기록은 어떻게 하나요?'**
  String get faq_q5;

  /// No description provided for @faq_a5.
  ///
  /// In ko, this message translates to:
  /// **'기록 탭의 사료 카드를 탭하면 기록 화면으로 이동합니다. 각 항목을 추가하고 저장하세요.'**
  String get faq_a5;

  /// No description provided for @faq_q6.
  ///
  /// In ko, this message translates to:
  /// **'BHI(건강지수)는 무엇인가요?'**
  String get faq_q6;

  /// No description provided for @faq_a6.
  ///
  /// In ko, this message translates to:
  /// **'BHI(Bird Health Index)는 체중, 사료, 수분 기록을 종합하여 반려조의 건강 상태를 점수로 보여주는 지표입니다.'**
  String get faq_a6;

  /// No description provided for @faq_q7.
  ///
  /// In ko, this message translates to:
  /// **'기록을 수정하거나 삭제할 수 있나요?'**
  String get faq_q7;

  /// No description provided for @faq_a7.
  ///
  /// In ko, this message translates to:
  /// **'네, 사료 기록은 항목을 탭하면 수정할 수 있습니다. 삭제는 항목을 왼쪽으로 스와이프하면 됩니다.'**
  String get faq_a7;

  /// No description provided for @faq_q8.
  ///
  /// In ko, this message translates to:
  /// **'언어를 변경하려면 어떻게 하나요?'**
  String get faq_q8;

  /// No description provided for @faq_a8.
  ///
  /// In ko, this message translates to:
  /// **'프로필 화면의 \'언어 설정\'에서 한국어, English, 中文 중 선택할 수 있습니다.'**
  String get faq_a8;

  /// No description provided for @faq_q9.
  ///
  /// In ko, this message translates to:
  /// **'소셜 계정을 연동하거나 해제하려면?'**
  String get faq_q9;

  /// No description provided for @faq_a9.
  ///
  /// In ko, this message translates to:
  /// **'프로필 화면의 \'소셜 계정 연동\'에서 Google, Apple 계정을 연동하거나 해제할 수 있습니다.'**
  String get faq_a9;

  /// No description provided for @faq_q10.
  ///
  /// In ko, this message translates to:
  /// **'회원 탈퇴하면 데이터는 어떻게 되나요?'**
  String get faq_q10;

  /// No description provided for @faq_a10.
  ///
  /// In ko, this message translates to:
  /// **'탈퇴 시 모든 개인정보와 반려동물 기록이 영구적으로 삭제되며 복구할 수 없습니다.'**
  String get faq_a10;

  /// No description provided for @faq_q11.
  ///
  /// In ko, this message translates to:
  /// **'반려동물을 추가하거나 삭제하려면?'**
  String get faq_q11;

  /// No description provided for @faq_a11.
  ///
  /// In ko, this message translates to:
  /// **'프로필 화면의 \'나의 반려가족\'에서 (+) 버튼으로 추가하고, (X) 버튼으로 삭제할 수 있습니다.'**
  String get faq_a11;

  /// No description provided for @faq_q12.
  ///
  /// In ko, this message translates to:
  /// **'어떤 종을 지원하나요?'**
  String get faq_q12;

  /// No description provided for @faq_a12.
  ///
  /// In ko, this message translates to:
  /// **'현재 앵무새류(사랑앵무, 왕관앵무 등)를 지원하고 있으며, 다른 조류 종은 추후 지원 예정입니다.'**
  String get faq_a12;

  /// No description provided for @faq_q13.
  ///
  /// In ko, this message translates to:
  /// **'Android나 HarmonyOS도 지원하나요?'**
  String get faq_q13;

  /// No description provided for @faq_a13.
  ///
  /// In ko, this message translates to:
  /// **'현재는 iOS만 지원하고 있습니다. Android 및 HarmonyOS 버전은 개발 중이며, 추후 출시 예정입니다.'**
  String get faq_a13;

  /// No description provided for @faq_q17.
  ///
  /// In ko, this message translates to:
  /// **'AI 비전 건강체크는 어떻게 사용하나요?'**
  String get faq_q17;

  /// No description provided for @faq_a17.
  ///
  /// In ko, this message translates to:
  /// **'기록 탭의 \'AI 건강체크\' 버튼을 탭한 후, 분석 유형(전체 외형/부위별/배변/먹이)을 선택하고 사진을 촬영하거나 앨범에서 선택하세요.'**
  String get faq_a17;

  /// No description provided for @faq_q18.
  ///
  /// In ko, this message translates to:
  /// **'어떤 부위를 분석할 수 있나요?'**
  String get faq_q18;

  /// No description provided for @faq_a18.
  ///
  /// In ko, this message translates to:
  /// **'전체 외형, 눈, 부리, 깃털, 발을 개별적으로 분석할 수 있으며, 배변 상태 및 먹이 안전성도 확인할 수 있습니다.'**
  String get faq_a18;

  /// No description provided for @faq_q19.
  ///
  /// In ko, this message translates to:
  /// **'건강체크 기록은 어디서 볼 수 있나요?'**
  String get faq_q19;

  /// No description provided for @faq_a19.
  ///
  /// In ko, this message translates to:
  /// **'AI 건강체크 화면 상단의 \'기록\' 버튼을 탭하면 건강체크 결과를 확인할 수 있습니다.'**
  String get faq_a19;

  /// No description provided for @faq_q20.
  ///
  /// In ko, this message translates to:
  /// **'AI 백과사전(챗봇)은 어떻게 사용하나요?'**
  String get faq_q20;

  /// No description provided for @faq_a20.
  ///
  /// In ko, this message translates to:
  /// **'앵박사 탭에서 반려조 관련 질문을 할 수 있습니다. 앱을 열면 가장 먼저 보이는 화면이에요.'**
  String get faq_a20;

  /// No description provided for @faq_q21.
  ///
  /// In ko, this message translates to:
  /// **'채팅 기록은 저장되나요?'**
  String get faq_q21;

  /// No description provided for @faq_a21.
  ///
  /// In ko, this message translates to:
  /// **'네, 채팅 기록은 서버에 안전하게 저장됩니다. 로그아웃 후 다시 로그인해도 이전 대화를 확인할 수 있습니다.'**
  String get faq_a21;

  /// No description provided for @faq_q22.
  ///
  /// In ko, this message translates to:
  /// **'품종별 표준 체중 정보는 어디서 확인하나요?'**
  String get faq_q22;

  /// No description provided for @faq_a22.
  ///
  /// In ko, this message translates to:
  /// **'체중 기록 화면에서 품종별 표준 체중 범위가 차트에 표시됩니다. 반려동물 프로필에서 품종을 설정하세요.'**
  String get faq_a22;

  /// No description provided for @hc_title.
  ///
  /// In ko, this message translates to:
  /// **'AI 건강체크'**
  String get hc_title;

  /// No description provided for @hc_photoSubtitle.
  ///
  /// In ko, this message translates to:
  /// **'사진 한 장으로 건강 상태를 확인하세요'**
  String get hc_photoSubtitle;

  /// No description provided for @hc_selectTarget.
  ///
  /// In ko, this message translates to:
  /// **'분석 대상을 선택해주세요'**
  String get hc_selectTarget;

  /// No description provided for @hc_analyze.
  ///
  /// In ko, this message translates to:
  /// **'분석하기'**
  String get hc_analyze;

  /// No description provided for @hc_modeFullBody.
  ///
  /// In ko, this message translates to:
  /// **'전체 외형'**
  String get hc_modeFullBody;

  /// No description provided for @hc_modeFullBodyDesc.
  ///
  /// In ko, this message translates to:
  /// **'전체 모습을 촬영하여 외형을 분석합니다'**
  String get hc_modeFullBodyDesc;

  /// No description provided for @hc_modePartSpecific.
  ///
  /// In ko, this message translates to:
  /// **'부위별 검사'**
  String get hc_modePartSpecific;

  /// No description provided for @hc_modePartSpecificDesc.
  ///
  /// In ko, this message translates to:
  /// **'눈, 부리, 깃털, 발 등 특정 부위를 분석합니다'**
  String get hc_modePartSpecificDesc;

  /// No description provided for @hc_modeDroppings.
  ///
  /// In ko, this message translates to:
  /// **'배변 분석'**
  String get hc_modeDroppings;

  /// No description provided for @hc_modeDroppingsDesc.
  ///
  /// In ko, this message translates to:
  /// **'배변 사진으로 건강 상태를 확인합니다'**
  String get hc_modeDroppingsDesc;

  /// No description provided for @hc_modeFood.
  ///
  /// In ko, this message translates to:
  /// **'먹이 안전성'**
  String get hc_modeFood;

  /// No description provided for @hc_modeFoodDesc.
  ///
  /// In ko, this message translates to:
  /// **'먹이 사진으로 급여 가능 여부를 확인합니다'**
  String get hc_modeFoodDesc;

  /// No description provided for @hc_partEye.
  ///
  /// In ko, this message translates to:
  /// **'눈'**
  String get hc_partEye;

  /// No description provided for @hc_partBeak.
  ///
  /// In ko, this message translates to:
  /// **'부리'**
  String get hc_partBeak;

  /// No description provided for @hc_partFeather.
  ///
  /// In ko, this message translates to:
  /// **'깃털'**
  String get hc_partFeather;

  /// No description provided for @hc_partFoot.
  ///
  /// In ko, this message translates to:
  /// **'발'**
  String get hc_partFoot;

  /// No description provided for @hc_imageSizeExceeded.
  ///
  /// In ko, this message translates to:
  /// **'이미지 크기가 10MB를 초과합니다'**
  String get hc_imageSizeExceeded;

  /// No description provided for @hc_imagePickError.
  ///
  /// In ko, this message translates to:
  /// **'이미지 선택 중 오류가 발생했습니다: {error}'**
  String hc_imagePickError(String error);

  /// No description provided for @hc_takePhoto.
  ///
  /// In ko, this message translates to:
  /// **'촬영하기'**
  String get hc_takePhoto;

  /// No description provided for @hc_selectFromAlbum.
  ///
  /// In ko, this message translates to:
  /// **'앨범에서 선택'**
  String get hc_selectFromAlbum;

  /// No description provided for @hc_photoHint.
  ///
  /// In ko, this message translates to:
  /// **'사진을 촬영하거나\n앨범에서 선택해주세요'**
  String get hc_photoHint;

  /// No description provided for @hc_registerPetFirst.
  ///
  /// In ko, this message translates to:
  /// **'펫을 먼저 등록해주세요'**
  String get hc_registerPetFirst;

  /// No description provided for @hc_analysisError.
  ///
  /// In ko, this message translates to:
  /// **'분석 중 오류가 발생했습니다.\n다시 시도해주세요.'**
  String get hc_analysisError;

  /// No description provided for @hc_cancelAnalysis.
  ///
  /// In ko, this message translates to:
  /// **'분석 취소'**
  String get hc_cancelAnalysis;

  /// No description provided for @hc_cancelAnalysisConfirm.
  ///
  /// In ko, this message translates to:
  /// **'분석을 취소하시겠습니까?'**
  String get hc_cancelAnalysisConfirm;

  /// No description provided for @hc_continueAnalysis.
  ///
  /// In ko, this message translates to:
  /// **'계속 분석'**
  String get hc_continueAnalysis;

  /// No description provided for @hc_analyzing.
  ///
  /// In ko, this message translates to:
  /// **'분석 중입니다...'**
  String get hc_analyzing;

  /// No description provided for @hc_aiAnalyzing.
  ///
  /// In ko, this message translates to:
  /// **'AI가 이미지를 분석하고 있어요'**
  String get hc_aiAnalyzing;

  /// No description provided for @hc_analysisErrorTitle.
  ///
  /// In ko, this message translates to:
  /// **'분석 중 오류가 발생했습니다'**
  String get hc_analysisErrorTitle;

  /// No description provided for @hc_retry.
  ///
  /// In ko, this message translates to:
  /// **'다시 시도'**
  String get hc_retry;

  /// No description provided for @hc_goBack.
  ///
  /// In ko, this message translates to:
  /// **'돌아가기'**
  String get hc_goBack;

  /// No description provided for @hc_resultTitle.
  ///
  /// In ko, this message translates to:
  /// **'분석 결과'**
  String get hc_resultTitle;

  /// No description provided for @hc_analysisItems.
  ///
  /// In ko, this message translates to:
  /// **'분석 항목'**
  String get hc_analysisItems;

  /// No description provided for @hc_recommendations.
  ///
  /// In ko, this message translates to:
  /// **'권장 사항'**
  String get hc_recommendations;

  /// No description provided for @hc_overallStatus.
  ///
  /// In ko, this message translates to:
  /// **'종합 상태'**
  String get hc_overallStatus;

  /// No description provided for @hc_confidence.
  ///
  /// In ko, this message translates to:
  /// **'신뢰도'**
  String get hc_confidence;

  /// No description provided for @hc_vetVisitRecommended.
  ///
  /// In ko, this message translates to:
  /// **'수의사 방문을 권장합니다'**
  String get hc_vetVisitRecommended;

  /// No description provided for @hc_possibleCauses.
  ///
  /// In ko, this message translates to:
  /// **'가능한 원인'**
  String get hc_possibleCauses;

  /// No description provided for @hc_possibleCausesPrefix.
  ///
  /// In ko, this message translates to:
  /// **'가능 원인: '**
  String get hc_possibleCausesPrefix;

  /// No description provided for @hc_nutritionBalance.
  ///
  /// In ko, this message translates to:
  /// **'영양 균형'**
  String get hc_nutritionBalance;

  /// No description provided for @hc_goHome.
  ///
  /// In ko, this message translates to:
  /// **'홈으로'**
  String get hc_goHome;

  /// No description provided for @hc_recheckButton.
  ///
  /// In ko, this message translates to:
  /// **'다시 체크하기'**
  String get hc_recheckButton;

  /// No description provided for @hc_colorTexture.
  ///
  /// In ko, this message translates to:
  /// **'색상: {color}, 질감: {texture}'**
  String hc_colorTexture(String color, String texture);

  /// No description provided for @hc_severityNormal.
  ///
  /// In ko, this message translates to:
  /// **'정상'**
  String get hc_severityNormal;

  /// No description provided for @hc_severityCaution.
  ///
  /// In ko, this message translates to:
  /// **'주의'**
  String get hc_severityCaution;

  /// No description provided for @hc_severityWarning.
  ///
  /// In ko, this message translates to:
  /// **'경고'**
  String get hc_severityWarning;

  /// No description provided for @hc_severityCritical.
  ///
  /// In ko, this message translates to:
  /// **'위험'**
  String get hc_severityCritical;

  /// No description provided for @hc_severityUnknown.
  ///
  /// In ko, this message translates to:
  /// **'확인 필요'**
  String get hc_severityUnknown;

  /// No description provided for @hc_areaFeather.
  ///
  /// In ko, this message translates to:
  /// **'깃털 상태'**
  String get hc_areaFeather;

  /// No description provided for @hc_areaPosture.
  ///
  /// In ko, this message translates to:
  /// **'자세/균형'**
  String get hc_areaPosture;

  /// No description provided for @hc_areaEye.
  ///
  /// In ko, this message translates to:
  /// **'눈 상태'**
  String get hc_areaEye;

  /// No description provided for @hc_areaBeak.
  ///
  /// In ko, this message translates to:
  /// **'부리 상태'**
  String get hc_areaBeak;

  /// No description provided for @hc_areaFoot.
  ///
  /// In ko, this message translates to:
  /// **'발/발톱'**
  String get hc_areaFoot;

  /// No description provided for @hc_areaBodyShape.
  ///
  /// In ko, this message translates to:
  /// **'체형'**
  String get hc_areaBodyShape;

  /// No description provided for @hc_areaFeces.
  ///
  /// In ko, this message translates to:
  /// **'변'**
  String get hc_areaFeces;

  /// No description provided for @hc_areaUrates.
  ///
  /// In ko, this message translates to:
  /// **'요산'**
  String get hc_areaUrates;

  /// No description provided for @hc_areaUrine.
  ///
  /// In ko, this message translates to:
  /// **'소변'**
  String get hc_areaUrine;

  /// No description provided for @hc_areaInjuryDetected.
  ///
  /// In ko, this message translates to:
  /// **'부상 감지'**
  String get hc_areaInjuryDetected;

  /// No description provided for @hc_aspectPlantarSurface.
  ///
  /// In ko, this message translates to:
  /// **'발바닥 상태'**
  String get hc_aspectPlantarSurface;

  /// No description provided for @hc_aspectNailLength.
  ///
  /// In ko, this message translates to:
  /// **'발톱 길이'**
  String get hc_aspectNailLength;

  /// No description provided for @hc_aspectSwelling.
  ///
  /// In ko, this message translates to:
  /// **'부종'**
  String get hc_aspectSwelling;

  /// No description provided for @hc_aspectSkinTexture.
  ///
  /// In ko, this message translates to:
  /// **'피부 질감'**
  String get hc_aspectSkinTexture;

  /// No description provided for @hc_aspectGripStrength.
  ///
  /// In ko, this message translates to:
  /// **'쥐는 힘'**
  String get hc_aspectGripStrength;

  /// No description provided for @hc_aspectToeAlignment.
  ///
  /// In ko, this message translates to:
  /// **'발가락 정렬'**
  String get hc_aspectToeAlignment;

  /// No description provided for @hc_aspectBurns.
  ///
  /// In ko, this message translates to:
  /// **'화상'**
  String get hc_aspectBurns;

  /// No description provided for @hc_aspectLacerations.
  ///
  /// In ko, this message translates to:
  /// **'열상'**
  String get hc_aspectLacerations;

  /// No description provided for @hc_aspectFractures.
  ///
  /// In ko, this message translates to:
  /// **'골절'**
  String get hc_aspectFractures;

  /// No description provided for @hc_aspectBiteWounds.
  ///
  /// In ko, this message translates to:
  /// **'교상'**
  String get hc_aspectBiteWounds;

  /// No description provided for @hc_aspectBandInjuries.
  ///
  /// In ko, this message translates to:
  /// **'밴드 손상'**
  String get hc_aspectBandInjuries;

  /// No description provided for @hc_aspectDischarge.
  ///
  /// In ko, this message translates to:
  /// **'분비물'**
  String get hc_aspectDischarge;

  /// No description provided for @hc_aspectPupilResponse.
  ///
  /// In ko, this message translates to:
  /// **'동공 반응'**
  String get hc_aspectPupilResponse;

  /// No description provided for @hc_aspectCornealClarity.
  ///
  /// In ko, this message translates to:
  /// **'각막 투명도'**
  String get hc_aspectCornealClarity;

  /// No description provided for @hc_aspectPeriorbitalArea.
  ///
  /// In ko, this message translates to:
  /// **'눈 주변부'**
  String get hc_aspectPeriorbitalArea;

  /// No description provided for @hc_aspectSymmetry.
  ///
  /// In ko, this message translates to:
  /// **'대칭성'**
  String get hc_aspectSymmetry;

  /// No description provided for @hc_aspectCornealScratches.
  ///
  /// In ko, this message translates to:
  /// **'각막 손상'**
  String get hc_aspectCornealScratches;

  /// No description provided for @hc_aspectForeignBody.
  ///
  /// In ko, this message translates to:
  /// **'이물질'**
  String get hc_aspectForeignBody;

  /// No description provided for @hc_aspectColor.
  ///
  /// In ko, this message translates to:
  /// **'색상'**
  String get hc_aspectColor;

  /// No description provided for @hc_aspectTexture.
  ///
  /// In ko, this message translates to:
  /// **'질감'**
  String get hc_aspectTexture;

  /// No description provided for @hc_aspectOvergrowth.
  ///
  /// In ko, this message translates to:
  /// **'과성장'**
  String get hc_aspectOvergrowth;

  /// No description provided for @hc_aspectCracks.
  ///
  /// In ko, this message translates to:
  /// **'갈라짐'**
  String get hc_aspectCracks;

  /// No description provided for @hc_aspectPeeling.
  ///
  /// In ko, this message translates to:
  /// **'벗겨짐'**
  String get hc_aspectPeeling;

  /// No description provided for @hc_aspectCereCondition.
  ///
  /// In ko, this message translates to:
  /// **'코비늘 상태'**
  String get hc_aspectCereCondition;

  /// No description provided for @hc_aspectAlignment.
  ///
  /// In ko, this message translates to:
  /// **'정렬 상태'**
  String get hc_aspectAlignment;

  /// No description provided for @hc_aspectDensity.
  ///
  /// In ko, this message translates to:
  /// **'밀도'**
  String get hc_aspectDensity;

  /// No description provided for @hc_aspectLuster.
  ///
  /// In ko, this message translates to:
  /// **'윤기'**
  String get hc_aspectLuster;

  /// No description provided for @hc_aspectDiscoloration.
  ///
  /// In ko, this message translates to:
  /// **'변색'**
  String get hc_aspectDiscoloration;

  /// No description provided for @hc_aspectDamagePatterns.
  ///
  /// In ko, this message translates to:
  /// **'손상 패턴'**
  String get hc_aspectDamagePatterns;

  /// No description provided for @hc_aspectPluckingSigns.
  ///
  /// In ko, this message translates to:
  /// **'깃털 뽑기 흔적'**
  String get hc_aspectPluckingSigns;

  /// No description provided for @hc_aspectPinFeathers.
  ///
  /// In ko, this message translates to:
  /// **'솜깃털'**
  String get hc_aspectPinFeathers;

  /// No description provided for @hc_aspectStressBars.
  ///
  /// In ko, this message translates to:
  /// **'스트레스 바'**
  String get hc_aspectStressBars;

  /// No description provided for @hc_aspectMoltingStatus.
  ///
  /// In ko, this message translates to:
  /// **'환우 상태'**
  String get hc_aspectMoltingStatus;

  /// No description provided for @hc_firstAidTitle.
  ///
  /// In ko, this message translates to:
  /// **'응급 처치'**
  String get hc_firstAidTitle;

  /// No description provided for @hc_notesHint.
  ///
  /// In ko, this message translates to:
  /// **'부상이나 사고 상황을 설명해 주세요 (선택사항)'**
  String get hc_notesHint;

  /// No description provided for @hc_notesHintFullBody.
  ///
  /// In ko, this message translates to:
  /// **'전반적인 건강 상태나 특이사항을 설명해 주세요 (선택사항)'**
  String get hc_notesHintFullBody;

  /// No description provided for @hc_notesHintDroppings.
  ///
  /// In ko, this message translates to:
  /// **'배변의 색상, 형태, 빈도 등 특이사항을 설명해 주세요 (선택사항)'**
  String get hc_notesHintDroppings;

  /// No description provided for @hc_notesHintFood.
  ///
  /// In ko, this message translates to:
  /// **'먹이 종류, 섭취량, 식욕 변화 등을 설명해 주세요 (선택사항)'**
  String get hc_notesHintFood;

  /// No description provided for @ai_petInfoPrefix.
  ///
  /// In ko, this message translates to:
  /// **'이름'**
  String get ai_petInfoPrefix;

  /// No description provided for @ai_breedPrefix.
  ///
  /// In ko, this message translates to:
  /// **'품종'**
  String get ai_breedPrefix;

  /// No description provided for @ai_agePrefix.
  ///
  /// In ko, this message translates to:
  /// **'나이'**
  String get ai_agePrefix;

  /// No description provided for @ai_birthdayPrefix.
  ///
  /// In ko, this message translates to:
  /// **'생일'**
  String get ai_birthdayPrefix;

  /// No description provided for @ai_genderMale.
  ///
  /// In ko, this message translates to:
  /// **'수컷'**
  String get ai_genderMale;

  /// No description provided for @ai_genderFemale.
  ///
  /// In ko, this message translates to:
  /// **'암컷'**
  String get ai_genderFemale;

  /// No description provided for @ai_genderUnknown.
  ///
  /// In ko, this message translates to:
  /// **'성별 미상'**
  String get ai_genderUnknown;

  /// No description provided for @ai_petContextInstruction.
  ///
  /// In ko, this message translates to:
  /// **'사용자가 다중 프로필에서 선택한 앵무새 정보를 참고해.'**
  String get ai_petContextInstruction;

  /// No description provided for @ai_petContextAdvice.
  ///
  /// In ko, this message translates to:
  /// **'가능한 한 위 앵무새 조건(특히 품종)을 기준으로 맞춤 조언을 제공해.'**
  String get ai_petContextAdvice;

  /// No description provided for @ai_ageYears.
  ///
  /// In ko, this message translates to:
  /// **'{years}세'**
  String ai_ageYears(int years);

  /// No description provided for @ai_ageMonths.
  ///
  /// In ko, this message translates to:
  /// **'{months}개월'**
  String ai_ageMonths(int months);

  /// No description provided for @ai_ageLessThanMonth.
  ///
  /// In ko, this message translates to:
  /// **'1개월 미만'**
  String get ai_ageLessThanMonth;

  /// No description provided for @hc_history.
  ///
  /// In ko, this message translates to:
  /// **'기록'**
  String get hc_history;

  /// No description provided for @hc_historyTitle.
  ///
  /// In ko, this message translates to:
  /// **'건강체크 기록'**
  String get hc_historyTitle;

  /// No description provided for @hc_historyEmpty.
  ///
  /// In ko, this message translates to:
  /// **'아직 건강체크 기록이 없어요'**
  String get hc_historyEmpty;

  /// No description provided for @hc_historyEmptyDesc.
  ///
  /// In ko, this message translates to:
  /// **'AI 건강체크를 통해 앵무새의 건강을 확인해보세요'**
  String get hc_historyEmptyDesc;

  /// No description provided for @hc_savedSuccessfully.
  ///
  /// In ko, this message translates to:
  /// **'결과가 저장되었습니다'**
  String get hc_savedSuccessfully;

  /// No description provided for @hc_deleteConfirm.
  ///
  /// In ko, this message translates to:
  /// **'이 기록을 삭제하시겠습니까?'**
  String get hc_deleteConfirm;

  /// No description provided for @hc_deleteSuccess.
  ///
  /// In ko, this message translates to:
  /// **'기록이 삭제되었습니다'**
  String get hc_deleteSuccess;

  /// No description provided for @hc_dateToday.
  ///
  /// In ko, this message translates to:
  /// **'오늘'**
  String get hc_dateToday;

  /// No description provided for @hc_dateYesterday.
  ///
  /// In ko, this message translates to:
  /// **'어제'**
  String get hc_dateYesterday;

  /// No description provided for @hc_dateLast7Days.
  ///
  /// In ko, this message translates to:
  /// **'최근 7일'**
  String get hc_dateLast7Days;

  /// No description provided for @hc_dateEarlier.
  ///
  /// In ko, this message translates to:
  /// **'이전'**
  String get hc_dateEarlier;

  /// No description provided for @report_shareFailed.
  ///
  /// In ko, this message translates to:
  /// **'공유 링크 생성에 실패했습니다.'**
  String get report_shareFailed;

  /// No description provided for @report_shareHealth.
  ///
  /// In ko, this message translates to:
  /// **'건강 리포트 공유'**
  String get report_shareHealth;

  /// No description provided for @report_vetSummary.
  ///
  /// In ko, this message translates to:
  /// **'병원 방문 요약'**
  String get report_vetSummary;

  /// No description provided for @report_vetShareButton.
  ///
  /// In ko, this message translates to:
  /// **'요약 링크 공유하기'**
  String get report_vetShareButton;

  /// No description provided for @home_healthSummaryTitle.
  ///
  /// In ko, this message translates to:
  /// **'건강 변화 요약'**
  String get home_healthSummaryTitle;

  /// No description provided for @home_healthSummaryWeightChange.
  ///
  /// In ko, this message translates to:
  /// **'체중 변화'**
  String get home_healthSummaryWeightChange;

  /// No description provided for @home_healthSummaryAbnormal.
  ///
  /// In ko, this message translates to:
  /// **'이상 소견 (30일)'**
  String get home_healthSummaryAbnormal;

  /// No description provided for @home_healthSummaryFoodConsistency.
  ///
  /// In ko, this message translates to:
  /// **'급여 일관성'**
  String get home_healthSummaryFoodConsistency;

  /// No description provided for @home_healthSummaryWaterConsistency.
  ///
  /// In ko, this message translates to:
  /// **'음수 일관성'**
  String get home_healthSummaryWaterConsistency;

  /// No description provided for @home_insightsTitle.
  ///
  /// In ko, this message translates to:
  /// **'이번 주 인사이트'**
  String get home_insightsTitle;

  /// No description provided for @home_insightsEmpty.
  ///
  /// In ko, this message translates to:
  /// **'아직 인사이트가 없습니다'**
  String get home_insightsEmpty;

  /// No description provided for @home_insightsRecommendations.
  ///
  /// In ko, this message translates to:
  /// **'추천 사항'**
  String get home_insightsRecommendations;

  /// No description provided for @dailyRecord_title.
  ///
  /// In ko, this message translates to:
  /// **'일일 기록'**
  String get dailyRecord_title;

  /// No description provided for @dailyRecord_mood.
  ///
  /// In ko, this message translates to:
  /// **'기분'**
  String get dailyRecord_mood;

  /// No description provided for @dailyRecord_activity.
  ///
  /// In ko, this message translates to:
  /// **'활동량'**
  String get dailyRecord_activity;

  /// No description provided for @dailyRecord_notes.
  ///
  /// In ko, this message translates to:
  /// **'메모'**
  String get dailyRecord_notes;

  /// No description provided for @dailyRecord_notesHint.
  ///
  /// In ko, this message translates to:
  /// **'오늘 반려조의 특이사항을 기록하세요'**
  String get dailyRecord_notesHint;

  /// No description provided for @dailyRecord_moodGreat.
  ///
  /// In ko, this message translates to:
  /// **'최고'**
  String get dailyRecord_moodGreat;

  /// No description provided for @dailyRecord_moodGood.
  ///
  /// In ko, this message translates to:
  /// **'좋음'**
  String get dailyRecord_moodGood;

  /// No description provided for @dailyRecord_moodNormal.
  ///
  /// In ko, this message translates to:
  /// **'보통'**
  String get dailyRecord_moodNormal;

  /// No description provided for @dailyRecord_moodBad.
  ///
  /// In ko, this message translates to:
  /// **'나쁨'**
  String get dailyRecord_moodBad;

  /// No description provided for @dailyRecord_moodSick.
  ///
  /// In ko, this message translates to:
  /// **'아픔'**
  String get dailyRecord_moodSick;

  /// No description provided for @dailyRecord_saved.
  ///
  /// In ko, this message translates to:
  /// **'일일 기록이 저장되었습니다'**
  String get dailyRecord_saved;

  /// No description provided for @dailyRecord_deleted.
  ///
  /// In ko, this message translates to:
  /// **'일일 기록이 삭제되었습니다'**
  String get dailyRecord_deleted;

  /// No description provided for @dailyRecord_saveError.
  ///
  /// In ko, this message translates to:
  /// **'일일 기록 저장 중 오류가 발생했습니다'**
  String get dailyRecord_saveError;

  /// No description provided for @dailyRecord_deleteError.
  ///
  /// In ko, this message translates to:
  /// **'일일 기록 삭제 중 오류가 발생했습니다'**
  String get dailyRecord_deleteError;

  /// No description provided for @weightDetail_monthDailyRecord.
  ///
  /// In ko, this message translates to:
  /// **'이번 달 일일 기록'**
  String get weightDetail_monthDailyRecord;

  /// No description provided for @weightDetail_dateDailyRecord.
  ///
  /// In ko, this message translates to:
  /// **'{month}월 {day}일 일일 기록'**
  String weightDetail_dateDailyRecord(int month, int day);

  /// No description provided for @weightDetail_noDailyRecord.
  ///
  /// In ko, this message translates to:
  /// **'등록된 일일 기록이 없습니다'**
  String get weightDetail_noDailyRecord;

  /// No description provided for @weightDetail_noDailyRecordOnDate.
  ///
  /// In ko, this message translates to:
  /// **'이 날에 등록된 일일 기록이 없습니다'**
  String get weightDetail_noDailyRecordOnDate;

  /// No description provided for @weightDetail_addDailyRecordHint.
  ///
  /// In ko, this message translates to:
  /// **'아래 버튼을 눌러 기록을 추가해보세요'**
  String get weightDetail_addDailyRecordHint;

  /// No description provided for @btn_addSchedule.
  ///
  /// In ko, this message translates to:
  /// **'일정 추가'**
  String get btn_addSchedule;

  /// No description provided for @btn_addDailyRecord.
  ///
  /// In ko, this message translates to:
  /// **'일일 기록 추가'**
  String get btn_addDailyRecord;

  /// No description provided for @profileSetup_title.
  ///
  /// In ko, this message translates to:
  /// **'프로필 설정'**
  String get profileSetup_title;

  /// No description provided for @profileSetup_emailNone.
  ///
  /// In ko, this message translates to:
  /// **'등록된 이메일이 없습니다'**
  String get profileSetup_emailNone;

  /// No description provided for @profileSetup_complete.
  ///
  /// In ko, this message translates to:
  /// **'입력완료'**
  String get profileSetup_complete;

  /// No description provided for @profileSetup_saveError.
  ///
  /// In ko, this message translates to:
  /// **'프로필 저장 중 오류가 발생했습니다.'**
  String get profileSetup_saveError;

  /// No description provided for @timePicker_title.
  ///
  /// In ko, this message translates to:
  /// **'시간을 선택해주세요'**
  String get timePicker_title;

  /// No description provided for @timePicker_confirm.
  ///
  /// In ko, this message translates to:
  /// **'선택 완료'**
  String get timePicker_confirm;

  /// No description provided for @datetime_am.
  ///
  /// In ko, this message translates to:
  /// **'오전'**
  String get datetime_am;

  /// No description provided for @datetime_pm.
  ///
  /// In ko, this message translates to:
  /// **'오후'**
  String get datetime_pm;

  /// No description provided for @datetime_yearMonth.
  ///
  /// In ko, this message translates to:
  /// **'{year}년 {month}월'**
  String datetime_yearMonth(int year, int month);

  /// No description provided for @schedule_noPetInfo.
  ///
  /// In ko, this message translates to:
  /// **'펫 정보가 없습니다.'**
  String get schedule_noPetInfo;

  /// No description provided for @schedule_noTitle.
  ///
  /// In ko, this message translates to:
  /// **'제목 없음'**
  String get schedule_noTitle;

  /// No description provided for @schedule_endTimeAfterStart.
  ///
  /// In ko, this message translates to:
  /// **'종료 시간은 시작 시간 이후여야 합니다.'**
  String get schedule_endTimeAfterStart;

  /// No description provided for @schedule_titleHint.
  ///
  /// In ko, this message translates to:
  /// **'제목'**
  String get schedule_titleHint;

  /// No description provided for @bottomNav_angbaksa.
  ///
  /// In ko, this message translates to:
  /// **'앵박사'**
  String get bottomNav_angbaksa;

  /// No description provided for @bottomNav_records.
  ///
  /// In ko, this message translates to:
  /// **'기록'**
  String get bottomNav_records;

  /// No description provided for @bottomNav_profile.
  ///
  /// In ko, this message translates to:
  /// **'프로필'**
  String get bottomNav_profile;

  /// No description provided for @hc_analysisTimeout.
  ///
  /// In ko, this message translates to:
  /// **'분석 시간이 너무 오래 걸려요. 네트워크를 확인하고 다시 시도해주세요.'**
  String get hc_analysisTimeout;

  /// No description provided for @quota_limitReachedTitle.
  ///
  /// In ko, this message translates to:
  /// **'사용 한도 도달'**
  String get quota_limitReachedTitle;

  /// No description provided for @quota_limitReachedMessage.
  ///
  /// In ko, this message translates to:
  /// **'이번 달 사용 한도에 도달했어요. 다음 달에 다시 이용할 수 있어요.'**
  String get quota_limitReachedMessage;

  /// No description provided for @common_defaultPetName.
  ///
  /// In ko, this message translates to:
  /// **'사랑이'**
  String get common_defaultPetName;

  /// No description provided for @profile_ageYears.
  ///
  /// In ko, this message translates to:
  /// **'{years}년'**
  String profile_ageYears(int years);

  /// No description provided for @profile_ageMonths.
  ///
  /// In ko, this message translates to:
  /// **'{months}개월'**
  String profile_ageMonths(int months);

  /// No description provided for @profile_ageDays.
  ///
  /// In ko, this message translates to:
  /// **'{days}일'**
  String profile_ageDays(int days);

  /// No description provided for @a11y_goBack.
  ///
  /// In ko, this message translates to:
  /// **'뒤로 가기'**
  String get a11y_goBack;

  /// No description provided for @a11y_close.
  ///
  /// In ko, this message translates to:
  /// **'닫기'**
  String get a11y_close;

  /// No description provided for @a11y_dismissKeyboard.
  ///
  /// In ko, this message translates to:
  /// **'키보드 닫기'**
  String get a11y_dismissKeyboard;

  /// No description provided for @a11y_previousMonth.
  ///
  /// In ko, this message translates to:
  /// **'이전 달'**
  String get a11y_previousMonth;

  /// No description provided for @a11y_nextMonth.
  ///
  /// In ko, this message translates to:
  /// **'다음 달'**
  String get a11y_nextMonth;

  /// No description provided for @a11y_selectDate.
  ///
  /// In ko, this message translates to:
  /// **'날짜 선택'**
  String get a11y_selectDate;

  /// No description provided for @a11y_selectColor.
  ///
  /// In ko, this message translates to:
  /// **'색상 선택'**
  String get a11y_selectColor;

  /// No description provided for @a11y_sendMessage.
  ///
  /// In ko, this message translates to:
  /// **'메시지 보내기'**
  String get a11y_sendMessage;

  /// No description provided for @a11y_editFoodRecord.
  ///
  /// In ko, this message translates to:
  /// **'사료 기록 수정'**
  String get a11y_editFoodRecord;

  /// No description provided for @a11y_deleteFoodRecord.
  ///
  /// In ko, this message translates to:
  /// **'사료 기록 삭제'**
  String get a11y_deleteFoodRecord;

  /// No description provided for @a11y_editDailyRecord.
  ///
  /// In ko, this message translates to:
  /// **'일일 기록 수정'**
  String get a11y_editDailyRecord;

  /// No description provided for @a11y_editProfilePhoto.
  ///
  /// In ko, this message translates to:
  /// **'프로필 사진 수정'**
  String get a11y_editProfilePhoto;

  /// No description provided for @a11y_editPetProfilePhoto.
  ///
  /// In ko, this message translates to:
  /// **'펫 프로필 사진 수정'**
  String get a11y_editPetProfilePhoto;

  /// No description provided for @a11y_toggleInputSheet.
  ///
  /// In ko, this message translates to:
  /// **'입력 시트 펼치기/접기'**
  String get a11y_toggleInputSheet;

  /// No description provided for @a11y_selectPet.
  ///
  /// In ko, this message translates to:
  /// **'펫 선택'**
  String get a11y_selectPet;

  /// No description provided for @a11y_wciHealthStatus.
  ///
  /// In ko, this message translates to:
  /// **'WCI 건강 상태'**
  String get a11y_wciHealthStatus;

  /// No description provided for @a11y_selectLanguage.
  ///
  /// In ko, this message translates to:
  /// **'언어 선택'**
  String get a11y_selectLanguage;

  /// No description provided for @a11y_editProfile.
  ///
  /// In ko, this message translates to:
  /// **'프로필 수정'**
  String get a11y_editProfile;

  /// No description provided for @a11y_editPetProfile.
  ///
  /// In ko, this message translates to:
  /// **'펫 프로필 수정'**
  String get a11y_editPetProfile;

  /// No description provided for @a11y_removeSelectedImage.
  ///
  /// In ko, this message translates to:
  /// **'선택한 이미지 제거'**
  String get a11y_removeSelectedImage;

  /// No description provided for @a11y_addBird.
  ///
  /// In ko, this message translates to:
  /// **'새 추가'**
  String get a11y_addBird;

  /// No description provided for @a11y_recordedToday.
  ///
  /// In ko, this message translates to:
  /// **'오늘 기록함'**
  String get a11y_recordedToday;

  /// No description provided for @notificationSettings_title.
  ///
  /// In ko, this message translates to:
  /// **'알림 설정'**
  String get notificationSettings_title;

  /// No description provided for @notificationSettings_recordReminder.
  ///
  /// In ko, this message translates to:
  /// **'기록 알림'**
  String get notificationSettings_recordReminder;

  /// No description provided for @notificationSettings_recordReminderHint.
  ///
  /// In ko, this message translates to:
  /// **'잊지 않게 매일 알려 드려요'**
  String get notificationSettings_recordReminderHint;

  /// No description provided for @notificationSettings_reminderTime.
  ///
  /// In ko, this message translates to:
  /// **'알림 시간'**
  String get notificationSettings_reminderTime;

  /// No description provided for @notificationSettings_everyDayAt.
  ///
  /// In ko, this message translates to:
  /// **'매일 {time}'**
  String notificationSettings_everyDayAt(String time);

  /// No description provided for @notificationSettings_friendNews.
  ///
  /// In ko, this message translates to:
  /// **'친구 소식'**
  String get notificationSettings_friendNews;

  /// No description provided for @notificationSettings_friendNewsHint.
  ///
  /// In ko, this message translates to:
  /// **'콕 찌르기 · 응원 · 친구 요청'**
  String get notificationSettings_friendNewsHint;

  /// No description provided for @notificationSettings_togetherStreak.
  ///
  /// In ko, this message translates to:
  /// **'함께 연속 기록'**
  String get notificationSettings_togetherStreak;

  /// No description provided for @notificationSettings_answerArrived.
  ///
  /// In ko, this message translates to:
  /// **'앵박사 답 도착'**
  String get notificationSettings_answerArrived;

  /// No description provided for @notificationSettings_weeklySummary.
  ///
  /// In ko, this message translates to:
  /// **'주간 요약'**
  String get notificationSettings_weeklySummary;

  /// No description provided for @notificationSettings_weeklySummaryHint.
  ///
  /// In ko, this message translates to:
  /// **'한 주의 기록을 정리해 알려 드려요'**
  String get notificationSettings_weeklySummaryHint;

  /// No description provided for @notificationSettings_marketing.
  ///
  /// In ko, this message translates to:
  /// **'소식 · 혜택 알림'**
  String get notificationSettings_marketing;

  /// No description provided for @notificationSettings_loadFailed.
  ///
  /// In ko, this message translates to:
  /// **'알림 설정을 불러오지 못했어요'**
  String get notificationSettings_loadFailed;

  /// No description provided for @notificationSettings_saveFailed.
  ///
  /// In ko, this message translates to:
  /// **'바꾸지 못했어요. 다시 시도해 주세요'**
  String get notificationSettings_saveFailed;

  /// No description provided for @notificationPermission_deniedTitle.
  ///
  /// In ko, this message translates to:
  /// **'휴대폰에서 알림이 꺼져 있어요'**
  String get notificationPermission_deniedTitle;

  /// No description provided for @notificationPermission_deniedBody.
  ///
  /// In ko, this message translates to:
  /// **'휴대폰 설정에서 알림을 켜야 받을 수 있어요'**
  String get notificationPermission_deniedBody;

  /// No description provided for @notificationPermission_openSettings.
  ///
  /// In ko, this message translates to:
  /// **'휴대폰 설정 열기'**
  String get notificationPermission_openSettings;

  /// No description provided for @notificationPermission_notAskedTitle.
  ///
  /// In ko, this message translates to:
  /// **'아직 알림을 받지 않고 있어요'**
  String get notificationPermission_notAskedTitle;

  /// No description provided for @notificationPermission_notAskedBody.
  ///
  /// In ko, this message translates to:
  /// **'알림을 허용하면 정한 시간에 알려 드려요'**
  String get notificationPermission_notAskedBody;

  /// No description provided for @notificationPermission_allow.
  ///
  /// In ko, this message translates to:
  /// **'알림 받기'**
  String get notificationPermission_allow;

  /// No description provided for @reminderSheet_title.
  ///
  /// In ko, this message translates to:
  /// **'언제 알려 드릴까요?'**
  String get reminderSheet_title;

  /// No description provided for @reminderSheet_message.
  ///
  /// In ko, this message translates to:
  /// **'매일 같은 시간에 1분만 기록해요'**
  String get reminderSheet_message;

  /// No description provided for @reminderSheet_morning.
  ///
  /// In ko, this message translates to:
  /// **'오전 9시'**
  String get reminderSheet_morning;

  /// No description provided for @reminderSheet_evening.
  ///
  /// In ko, this message translates to:
  /// **'오후 8시'**
  String get reminderSheet_evening;

  /// No description provided for @reminderSheet_custom.
  ///
  /// In ko, this message translates to:
  /// **'직접 고르기'**
  String get reminderSheet_custom;

  /// No description provided for @reminderSheet_saved.
  ///
  /// In ko, this message translates to:
  /// **'매일 {time}에 알려 드릴게요'**
  String reminderSheet_saved(String time);

  /// No description provided for @birdRegister_add.
  ///
  /// In ko, this message translates to:
  /// **'새 추가'**
  String get birdRegister_add;

  /// No description provided for @birdRegister_first.
  ///
  /// In ko, this message translates to:
  /// **'첫 새 등록'**
  String get birdRegister_first;

  /// No description provided for @birdRegister_progress.
  ///
  /// In ko, this message translates to:
  /// **'4단계 중 {step}단계'**
  String birdRegister_progress(int step);

  /// No description provided for @birdRegister_nameTitle.
  ///
  /// In ko, this message translates to:
  /// **'새 이름을 알려 주세요'**
  String get birdRegister_nameTitle;

  /// No description provided for @birdRegister_nameLabel.
  ///
  /// In ko, this message translates to:
  /// **'이름'**
  String get birdRegister_nameLabel;

  /// 한국어에서는 조사를 붙인 이름을 넣는다 (utils/korean_particle.dart)
  ///
  /// In ko, this message translates to:
  /// **'{name} 어떤 앵무새예요?'**
  String birdRegister_speciesTitle(String name);

  /// No description provided for @birdRegister_speciesSearch.
  ///
  /// In ko, this message translates to:
  /// **'종 이름으로 검색'**
  String get birdRegister_speciesSearch;

  /// No description provided for @birdRegister_speciesUnknown.
  ///
  /// In ko, this message translates to:
  /// **'잘 모르겠어요'**
  String get birdRegister_speciesUnknown;

  /// No description provided for @birdRegister_speciesCustom.
  ///
  /// In ko, this message translates to:
  /// **'‘{name}’ 그대로 쓰기'**
  String birdRegister_speciesCustom(String name);

  /// No description provided for @birdRegister_speciesExhibition.
  ///
  /// In ko, this message translates to:
  /// **'{name} (전시형)'**
  String birdRegister_speciesExhibition(String name);

  /// No description provided for @birdRegister_speciesLoadError.
  ///
  /// In ko, this message translates to:
  /// **'종 목록을 불러오지 못했어요'**
  String get birdRegister_speciesLoadError;

  /// 한국어에서는 조사를 붙인 이름을 넣는다 (utils/korean_particle.dart)
  ///
  /// In ko, this message translates to:
  /// **'{name} 언제 태어났어요?'**
  String birdRegister_birthTitle(String name);

  /// No description provided for @birdRegister_birthLabel.
  ///
  /// In ko, this message translates to:
  /// **'생일'**
  String get birdRegister_birthLabel;

  /// No description provided for @birdRegister_birthHint.
  ///
  /// In ko, this message translates to:
  /// **'태어난 달을 골라 주세요'**
  String get birdRegister_birthHint;

  /// No description provided for @birdRegister_birthHelp.
  ///
  /// In ko, this message translates to:
  /// **'날짜는 몰라도 돼요'**
  String get birdRegister_birthHelp;

  /// No description provided for @birdRegister_birthUnsure.
  ///
  /// In ko, this message translates to:
  /// **'정확히 몰라요'**
  String get birdRegister_birthUnsure;

  /// No description provided for @birdRegister_birthEnter.
  ///
  /// In ko, this message translates to:
  /// **'생일 직접 입력하기'**
  String get birdRegister_birthEnter;

  /// No description provided for @birdRegister_dayUnknown.
  ///
  /// In ko, this message translates to:
  /// **'모름'**
  String get birdRegister_dayUnknown;

  /// No description provided for @birdRegister_adoptionLabel.
  ///
  /// In ko, this message translates to:
  /// **'가족이 된 날 (선택)'**
  String get birdRegister_adoptionLabel;

  /// No description provided for @birdRegister_adoptionTitle.
  ///
  /// In ko, this message translates to:
  /// **'가족이 된 날'**
  String get birdRegister_adoptionTitle;

  /// No description provided for @birdRegister_adoptionNone.
  ///
  /// In ko, this message translates to:
  /// **'선택 안 함'**
  String get birdRegister_adoptionNone;

  /// No description provided for @birdRegister_adoptionConflict.
  ///
  /// In ko, this message translates to:
  /// **'가족이 된 날({date})이 태어난 때보다 빨라요. 둘 중 하나를 고쳐 주세요.'**
  String birdRegister_adoptionConflict(String date);

  /// No description provided for @birdRegister_roughTitle.
  ///
  /// In ko, this message translates to:
  /// **'어느 정도 자랐나요?'**
  String get birdRegister_roughTitle;

  /// No description provided for @birdRegister_roughUnderOne.
  ///
  /// In ko, this message translates to:
  /// **'1살 미만'**
  String get birdRegister_roughUnderOne;

  /// No description provided for @birdRegister_roughOneToThree.
  ///
  /// In ko, this message translates to:
  /// **'1~3살'**
  String get birdRegister_roughOneToThree;

  /// No description provided for @birdRegister_roughThreeOrMore.
  ///
  /// In ko, this message translates to:
  /// **'3살 이상'**
  String get birdRegister_roughThreeOrMore;

  /// No description provided for @birdRegister_genderTitle.
  ///
  /// In ko, this message translates to:
  /// **'{name}의 성별을 알고 있나요?'**
  String birdRegister_genderTitle(String name);

  /// No description provided for @birdRegister_next.
  ///
  /// In ko, this message translates to:
  /// **'다음'**
  String get birdRegister_next;

  /// No description provided for @birdRegister_skip.
  ///
  /// In ko, this message translates to:
  /// **'건너뛰기'**
  String get birdRegister_skip;

  /// 한국어에서는 조사를 붙인 이름을 넣는다 (utils/korean_particle.dart)
  ///
  /// In ko, this message translates to:
  /// **'{name} 등록했어요'**
  String birdRegister_doneTitle(String name);

  /// No description provided for @birdRegister_doneMessage.
  ///
  /// In ko, this message translates to:
  /// **'첫 체중을 기록하면 {name} 모습이 나타나요'**
  String birdRegister_doneMessage(String name);

  /// No description provided for @birdRegister_firstWeight.
  ///
  /// In ko, this message translates to:
  /// **'첫 체중 기록하기'**
  String get birdRegister_firstWeight;

  /// No description provided for @birdRegister_later.
  ///
  /// In ko, this message translates to:
  /// **'나중에'**
  String get birdRegister_later;

  /// No description provided for @records_title.
  ///
  /// In ko, this message translates to:
  /// **'기록'**
  String get records_title;

  /// No description provided for @records_recordWeight.
  ///
  /// In ko, this message translates to:
  /// **'체중 기록하기'**
  String get records_recordWeight;

  /// No description provided for @records_recordFood.
  ///
  /// In ko, this message translates to:
  /// **'사료 기록하기'**
  String get records_recordFood;

  /// No description provided for @records_writeMemo.
  ///
  /// In ko, this message translates to:
  /// **'메모 남기기'**
  String get records_writeMemo;

  /// No description provided for @records_recordNextBird.
  ///
  /// In ko, this message translates to:
  /// **'{name}도 기록하기'**
  String records_recordNextBird(String name);

  /// No description provided for @records_doneToday.
  ///
  /// In ko, this message translates to:
  /// **'오늘 {name} 기록 완료'**
  String records_doneToday(String name);

  /// No description provided for @records_weightToday.
  ///
  /// In ko, this message translates to:
  /// **'오늘 {weight}g'**
  String records_weightToday(String weight);

  /// No description provided for @records_weightLast.
  ///
  /// In ko, this message translates to:
  /// **'지난 기록 {weight}g · {date}'**
  String records_weightLast(String weight, String date);

  /// No description provided for @records_weightNone.
  ///
  /// In ko, this message translates to:
  /// **'아직 체중 기록이 없어요'**
  String get records_weightNone;

  /// No description provided for @records_sameAsYesterday.
  ///
  /// In ko, this message translates to:
  /// **'어제와 같아요'**
  String get records_sameAsYesterday;

  /// No description provided for @records_lessThanYesterday.
  ///
  /// In ko, this message translates to:
  /// **'어제보다 {diff}g 줄었어요'**
  String records_lessThanYesterday(String diff);

  /// No description provided for @records_moreThanYesterday.
  ///
  /// In ko, this message translates to:
  /// **'어제보다 {diff}g 늘었어요'**
  String records_moreThanYesterday(String diff);

  /// No description provided for @records_sameAsLast.
  ///
  /// In ko, this message translates to:
  /// **'지난 기록과 같아요'**
  String get records_sameAsLast;

  /// No description provided for @records_lessThanLast.
  ///
  /// In ko, this message translates to:
  /// **'지난 기록보다 {diff}g 줄었어요'**
  String records_lessThanLast(String diff);

  /// No description provided for @records_moreThanLast.
  ///
  /// In ko, this message translates to:
  /// **'지난 기록보다 {diff}g 늘었어요'**
  String records_moreThanLast(String diff);

  /// No description provided for @records_noBird.
  ///
  /// In ko, this message translates to:
  /// **'새를 등록하면 기록을 시작할 수 있어요'**
  String get records_noBird;

  /// No description provided for @health_stable.
  ///
  /// In ko, this message translates to:
  /// **'평소와 비슷해요'**
  String get health_stable;

  /// No description provided for @health_changed.
  ///
  /// In ko, this message translates to:
  /// **'평소와 달라요'**
  String get health_changed;

  /// No description provided for @health_reweigh.
  ///
  /// In ko, this message translates to:
  /// **'한 번 더 재볼까요?'**
  String get health_reweigh;

  /// No description provided for @health_notDiagnosis.
  ///
  /// In ko, this message translates to:
  /// **'기록을 비교한 결과이며 진단이 아니에요'**
  String get health_notDiagnosis;

  /// No description provided for @health_trackingOnly.
  ///
  /// In ko, this message translates to:
  /// **'자라는 시기라 체중 추이만 보여 드려요'**
  String get health_trackingOnly;

  /// No description provided for @health_needRecords.
  ///
  /// In ko, this message translates to:
  /// **'{count}번 더 기록하면 평소와 비교할 수 있어요'**
  String health_needRecords(int count);

  /// No description provided for @bodyShape_step.
  ///
  /// In ko, this message translates to:
  /// **'체형 {number}단계 · {name}'**
  String bodyShape_step(int number, String name);

  /// No description provided for @bodyShape_row.
  ///
  /// In ko, this message translates to:
  /// **'{number}단계 · {name}'**
  String bodyShape_row(int number, String name);

  /// No description provided for @bodyShape_thin.
  ///
  /// In ko, this message translates to:
  /// **'마름'**
  String get bodyShape_thin;

  /// No description provided for @bodyShape_slightlyLight.
  ///
  /// In ko, this message translates to:
  /// **'조금 가벼움'**
  String get bodyShape_slightlyLight;

  /// No description provided for @bodyShape_justRight.
  ///
  /// In ko, this message translates to:
  /// **'알맞음'**
  String get bodyShape_justRight;

  /// No description provided for @bodyShape_slightlyPlump.
  ///
  /// In ko, this message translates to:
  /// **'조금 통통함'**
  String get bodyShape_slightlyPlump;

  /// No description provided for @bodyShape_overweight.
  ///
  /// In ko, this message translates to:
  /// **'과체중'**
  String get bodyShape_overweight;

  /// No description provided for @bodyShape_below.
  ///
  /// In ko, this message translates to:
  /// **'{grams}g 미만'**
  String bodyShape_below(String grams);

  /// No description provided for @bodyShape_range.
  ///
  /// In ko, this message translates to:
  /// **'{low}~{high}g'**
  String bodyShape_range(String low, String high);

  /// No description provided for @bodyShape_above.
  ///
  /// In ko, this message translates to:
  /// **'{grams}g 초과'**
  String bodyShape_above(String grams);

  /// No description provided for @bodyShape_trend.
  ///
  /// In ko, this message translates to:
  /// **'체중 추이'**
  String get bodyShape_trend;

  /// No description provided for @bodyShape_howTo.
  ///
  /// In ko, this message translates to:
  /// **'단계와 계산 방법 보기'**
  String get bodyShape_howTo;

  /// No description provided for @bodyShape_similar.
  ///
  /// In ko, this message translates to:
  /// **'최근 체중 {weight}g은 알맞은 범위와 비슷해요'**
  String bodyShape_similar(String weight);

  /// No description provided for @bodyShape_lighter.
  ///
  /// In ko, this message translates to:
  /// **'최근 체중 {weight}g은 알맞은 범위보다 {percent}% 가벼워요'**
  String bodyShape_lighter(String weight, int percent);

  /// No description provided for @bodyShape_heavier.
  ///
  /// In ko, this message translates to:
  /// **'최근 체중 {weight}g은 알맞은 범위보다 {percent}% 무거워요'**
  String bodyShape_heavier(String weight, int percent);

  /// No description provided for @bodyShape_edge.
  ///
  /// In ko, this message translates to:
  /// **'최근 체중 {weight}g은 알맞은 범위의 끝에 가까워요'**
  String bodyShape_edge(String weight);

  /// No description provided for @bodyShape_method.
  ///
  /// In ko, this message translates to:
  /// **'계산 방법: 같은 품종 성체의 참고 체중 범위와 최근 체중을 비교해요. 성별이나 타고난 몸집은 반영하지 않아요.'**
  String get bodyShape_method;

  /// No description provided for @bodyShape_median.
  ///
  /// In ko, this message translates to:
  /// **'최근 체중은 마지막으로 잰 {count}일의 가운데 값이에요. 한 번 무겁거나 잘못 잰 값으로는 단계가 쉽게 바뀌지 않고, 경계 근처에서는 확실히 넘어야 바뀌어요.'**
  String bodyShape_median(int count);

  /// No description provided for @bodyShape_fewWeights.
  ///
  /// In ko, this message translates to:
  /// **'아직 {count}일 기록으로 본 단계라 더 재면 바뀔 수 있어요.'**
  String bodyShape_fewWeights(int count);

  /// No description provided for @bodyShape_growing.
  ///
  /// In ko, this message translates to:
  /// **'자라는 시기라 체형 단계 대신 체중 추이를 보여 드려요'**
  String get bodyShape_growing;

  /// No description provided for @bodyShape_noReference.
  ///
  /// In ko, this message translates to:
  /// **'참고할 품종 체중이 없어서 체중 추이만 보여 드려요'**
  String get bodyShape_noReference;

  /// No description provided for @bodyShape_underReview.
  ///
  /// In ko, this message translates to:
  /// **'이 품종의 체중 기준을 확인하고 있어요. 지금은 체중 추이만 보여 드려요'**
  String get bodyShape_underReview;

  /// No description provided for @bodyShape_ageUnknown.
  ///
  /// In ko, this message translates to:
  /// **'생일이나 대략 나이를 등록하면 체형도 보여 드려요'**
  String get bodyShape_ageUnknown;

  /// No description provided for @bodyShape_noRecentWeight.
  ///
  /// In ko, this message translates to:
  /// **'최근에 잰 체중이 없어요. 다시 재면 체형을 보여 드려요'**
  String get bodyShape_noRecentWeight;

  /// No description provided for @bodyShape_firstWeight.
  ///
  /// In ko, this message translates to:
  /// **'첫 체중을 기록하면 체형을 알려 드려요'**
  String get bodyShape_firstWeight;

  /// No description provided for @angbaksa_pastChats.
  ///
  /// In ko, this message translates to:
  /// **'지난 대화'**
  String get angbaksa_pastChats;

  /// No description provided for @angbaksa_photo.
  ///
  /// In ko, this message translates to:
  /// **'사진으로 확인하기'**
  String get angbaksa_photo;

  /// No description provided for @angbaksa_detach.
  ///
  /// In ko, this message translates to:
  /// **'붙인 것 빼기'**
  String get angbaksa_detach;

  /// No description provided for @angbaksa_aboutDay.
  ///
  /// In ko, this message translates to:
  /// **'{date} 기록에 대해'**
  String angbaksa_aboutDay(String date);

  /// No description provided for @angbaksa_photoDeleted.
  ///
  /// In ko, this message translates to:
  /// **'지운 사진 결과예요'**
  String get angbaksa_photoDeleted;

  /// No description provided for @angbaksa_photoCannotAttach.
  ///
  /// In ko, this message translates to:
  /// **'이 결과는 대화에 붙일 수 없어요. 궁금한 점을 글로 물어보세요'**
  String get angbaksa_photoCannotAttach;

  /// No description provided for @angbaksa_photoGone.
  ///
  /// In ko, this message translates to:
  /// **'붙인 사진 결과가 없어 질문을 보내지 않았어요. 사진 없이 다시 보낼 수 있어요'**
  String get angbaksa_photoGone;

  /// No description provided for @angbaksa_recordsDay.
  ///
  /// In ko, this message translates to:
  /// **'{date} 기록도 봤어요'**
  String angbaksa_recordsDay(String date);

  /// No description provided for @angbaksa_recordsDayNone.
  ///
  /// In ko, this message translates to:
  /// **'{date}에는 기록이 없었어요'**
  String angbaksa_recordsDayNone(String date);

  /// No description provided for @angbaksa_judgmentOwner.
  ///
  /// In ko, this message translates to:
  /// **'알려 주신 것: {lines}'**
  String angbaksa_judgmentOwner(String lines);

  /// No description provided for @angbaksa_judgmentPhoto.
  ///
  /// In ko, this message translates to:
  /// **'사진에서 본 것: {lines}'**
  String angbaksa_judgmentPhoto(String lines);

  /// No description provided for @angbaksa_judgmentRecords.
  ///
  /// In ko, this message translates to:
  /// **'기록에서 본 것: {lines}'**
  String angbaksa_judgmentRecords(String lines);

  /// No description provided for @angbaksa_nearbyHospital.
  ///
  /// In ko, this message translates to:
  /// **'가까운 조류 병원'**
  String get angbaksa_nearbyHospital;

  /// No description provided for @angbaksa_photoWhich.
  ///
  /// In ko, this message translates to:
  /// **'어느 새의 사진인가요?'**
  String get angbaksa_photoWhich;

  /// No description provided for @angbaksa_twoBirdsMax.
  ///
  /// In ko, this message translates to:
  /// **'한 번에 두 마리까지 물어볼 수 있어요'**
  String get angbaksa_twoBirdsMax;

  /// No description provided for @angbaksa_notWeighed.
  ///
  /// In ko, this message translates to:
  /// **'{name} 오늘 체중을 아직 안 쟀어요. 같이 기록해 볼까요?'**
  String angbaksa_notWeighed(String name);

  /// No description provided for @angbaksa_firstWeight.
  ///
  /// In ko, this message translates to:
  /// **'{name} 체중 기록이 아직 없어요. 첫 체중을 재볼까요?'**
  String angbaksa_firstWeight(String name);

  /// No description provided for @angbaksa_lastWeightDiffers.
  ///
  /// In ko, this message translates to:
  /// **'{name} 최근 체중이 평소와 달라요. 오늘 체중도 재볼까요?'**
  String angbaksa_lastWeightDiffers(String name);

  /// No description provided for @angbaksa_lastRecordsDiffer.
  ///
  /// In ko, this message translates to:
  /// **'{name} 최근 기록이 평소와 달라요. 오늘 체중도 재볼까요?'**
  String angbaksa_lastRecordsDiffer(String name);

  /// No description provided for @angbaksa_noEnergyWeigh.
  ///
  /// In ko, this message translates to:
  /// **'{name} 최근에 기운이 없다고 기록했어요. 오늘 체중도 재볼까요?'**
  String angbaksa_noEnergyWeigh(String name);

  /// No description provided for @angbaksa_noEnergyAsk.
  ///
  /// In ko, this message translates to:
  /// **'{name} 최근에 기운이 없다고 기록했어요. 같이 살펴볼까요?'**
  String angbaksa_noEnergyAsk(String name);

  /// No description provided for @angbaksa_reweigh.
  ///
  /// In ko, this message translates to:
  /// **'{name} 오늘 체중 {weight}g이 평소와 달라요. 한 번 더 재볼까요?'**
  String angbaksa_reweigh(String name, String weight);

  /// No description provided for @angbaksa_weightLess.
  ///
  /// In ko, this message translates to:
  /// **'{name} 체중이 평소와 달라요. {days}일 동안 {grams}g 줄었어요. 같이 살펴볼까요?'**
  String angbaksa_weightLess(String name, int days, String grams);

  /// No description provided for @angbaksa_weightMore.
  ///
  /// In ko, this message translates to:
  /// **'{name} 체중이 평소와 달라요. {days}일 동안 {grams}g 늘었어요. 같이 살펴볼까요?'**
  String angbaksa_weightMore(String name, int days, String grams);

  /// No description provided for @angbaksa_weightDiffers.
  ///
  /// In ko, this message translates to:
  /// **'{name} 체중이 평소와 달라요. 같이 살펴볼까요?'**
  String angbaksa_weightDiffers(String name);

  /// No description provided for @angbaksa_recordsDiffer.
  ///
  /// In ko, this message translates to:
  /// **'{name} 최근 기록이 평소와 달라요. 같이 살펴볼까요?'**
  String angbaksa_recordsDiffer(String name);

  /// No description provided for @angbaksa_weighedToday.
  ///
  /// In ko, this message translates to:
  /// **'{name} 오늘 체중은 {weight}g이에요.'**
  String angbaksa_weighedToday(String name, String weight);

  /// No description provided for @angbaksa_bothWeighed.
  ///
  /// In ko, this message translates to:
  /// **'{names} 오늘 체중을 모두 쟀어요.'**
  String angbaksa_bothWeighed(String names);

  /// No description provided for @angbaksa_shelterWeighed.
  ///
  /// In ko, this message translates to:
  /// **'{time}에 Lopi 쉼터가 {name} 체중을 {weight}g으로 쟀어요. 사료도 기록할까요?'**
  String angbaksa_shelterWeighed(String time, String name, String weight);

  /// No description provided for @angbaksa_continueRecord.
  ///
  /// In ko, this message translates to:
  /// **'이어서 기록하기'**
  String get angbaksa_continueRecord;

  /// No description provided for @angbaksa_goRecord.
  ///
  /// In ko, this message translates to:
  /// **'기록하러 가기'**
  String get angbaksa_goRecord;

  /// No description provided for @angbaksa_weighAgain.
  ///
  /// In ko, this message translates to:
  /// **'다시 재기'**
  String get angbaksa_weighAgain;

  /// No description provided for @angbaksa_viewRecords.
  ///
  /// In ko, this message translates to:
  /// **'기록 보기'**
  String get angbaksa_viewRecords;

  /// No description provided for @angbaksa_lookTogether.
  ///
  /// In ko, this message translates to:
  /// **'같이 보기'**
  String get angbaksa_lookTogether;

  /// No description provided for @angbaksa_lookQuestion.
  ///
  /// In ko, this message translates to:
  /// **'최근 기록이 평소와 어떻게 다른지 같이 봐 주세요'**
  String get angbaksa_lookQuestion;

  /// No description provided for @angbaksa_quickTitle.
  ///
  /// In ko, this message translates to:
  /// **'자주 묻는 질문'**
  String get angbaksa_quickTitle;

  /// No description provided for @angbaksa_quickPlucking.
  ///
  /// In ko, this message translates to:
  /// **'깃털을 뽑아요'**
  String get angbaksa_quickPlucking;

  /// No description provided for @angbaksa_quickDroppings.
  ///
  /// In ko, this message translates to:
  /// **'변 색이 이상해요'**
  String get angbaksa_quickDroppings;

  /// No description provided for @angbaksa_quickNoEnergy.
  ///
  /// In ko, this message translates to:
  /// **'기운이 없어요'**
  String get angbaksa_quickNoEnergy;

  /// No description provided for @angbaksa_quickWeightNormal.
  ///
  /// In ko, this message translates to:
  /// **'이 체중 정상이에요?'**
  String get angbaksa_quickWeightNormal;

  /// No description provided for @angbaksa_quickWeightLess.
  ///
  /// In ko, this message translates to:
  /// **'체중이 줄었어요'**
  String get angbaksa_quickWeightLess;

  /// No description provided for @angbaksa_quickWeightMore.
  ///
  /// In ko, this message translates to:
  /// **'체중이 늘었어요'**
  String get angbaksa_quickWeightMore;

  /// No description provided for @angbaksa_quickRecordsDiffer.
  ///
  /// In ko, this message translates to:
  /// **'최근 기록이 평소와 달라요'**
  String get angbaksa_quickRecordsDiffer;

  /// No description provided for @angbaksa_quickGrowing.
  ///
  /// In ko, this message translates to:
  /// **'이 시기에는 체중이 어떻게 변해요?'**
  String get angbaksa_quickGrowing;

  /// No description provided for @angbaksa_quickHowToWeigh.
  ///
  /// In ko, this message translates to:
  /// **'체중은 언제, 어떻게 재요?'**
  String get angbaksa_quickHowToWeigh;

  /// No description provided for @angbaksa_remaining.
  ///
  /// In ko, this message translates to:
  /// **'이번 달 남은 질문 {count}번'**
  String angbaksa_remaining(int count);

  /// No description provided for @angbaksa_limitTitle.
  ///
  /// In ko, this message translates to:
  /// **'이번 달 질문 {count}번을 다 썼어요'**
  String angbaksa_limitTitle(int count);

  /// No description provided for @angbaksa_findHospital.
  ///
  /// In ko, this message translates to:
  /// **'가까운 조류 병원 찾기'**
  String get angbaksa_findHospital;

  /// No description provided for @angbaksa_inputHint.
  ///
  /// In ko, this message translates to:
  /// **'{name}에 대해 무엇이든 물어보세요'**
  String angbaksa_inputHint(String name);

  /// No description provided for @angbaksa_inputHintNoBird.
  ///
  /// In ko, this message translates to:
  /// **'무엇이든 물어보세요'**
  String get angbaksa_inputHintNoBird;

  /// No description provided for @angbaksa_talkingAbout.
  ///
  /// In ko, this message translates to:
  /// **'{names}에 대해 이야기 중'**
  String angbaksa_talkingAbout(String names);

  /// No description provided for @angbaksa_followUpHint.
  ///
  /// In ko, this message translates to:
  /// **'추가 증상이나 질문을 입력해 주세요'**
  String get angbaksa_followUpHint;

  /// No description provided for @angbaksa_visitSummary.
  ///
  /// In ko, this message translates to:
  /// **'병원에 보여줄 요약'**
  String get angbaksa_visitSummary;

  /// No description provided for @angbaksa_visitSummaryWhich.
  ///
  /// In ko, this message translates to:
  /// **'어느 새의 요약을 볼까요?'**
  String get angbaksa_visitSummaryWhich;

  /// No description provided for @angbaksa_birdDeleted.
  ///
  /// In ko, this message translates to:
  /// **'지운 새예요'**
  String get angbaksa_birdDeleted;

  /// No description provided for @angbaksa_recordsTitle.
  ///
  /// In ko, this message translates to:
  /// **'{name} · 최근 {days}일 기록'**
  String angbaksa_recordsTitle(String name, int days);

  /// No description provided for @angbaksa_recordsNone.
  ///
  /// In ko, this message translates to:
  /// **'답에 쓸 기록이 없었어요'**
  String get angbaksa_recordsNone;

  /// No description provided for @angbaksa_recordsWeight.
  ///
  /// In ko, this message translates to:
  /// **'체중 {grams}g'**
  String angbaksa_recordsWeight(String grams);

  /// No description provided for @angbaksa_recordsMeals.
  ///
  /// In ko, this message translates to:
  /// **'먹은 양 {count}일'**
  String angbaksa_recordsMeals(int count);

  /// No description provided for @angbaksa_recordsNotes.
  ///
  /// In ko, this message translates to:
  /// **'기운·메모 {count}일'**
  String angbaksa_recordsNotes(int count);

  /// No description provided for @angbaksa_recordsPhotos.
  ///
  /// In ko, this message translates to:
  /// **'사진 확인 {count}번'**
  String angbaksa_recordsPhotos(int count);

  /// No description provided for @angbaksa_recordsFew.
  ///
  /// In ko, this message translates to:
  /// **'평소와 비교하려면 기록이 더 필요해요'**
  String get angbaksa_recordsFew;

  /// No description provided for @angbaksa_recordsSame.
  ///
  /// In ko, this message translates to:
  /// **'앞의 답과 같은 기록을 봤어요'**
  String get angbaksa_recordsSame;

  /// No description provided for @angbaksa_fromRecords.
  ///
  /// In ko, this message translates to:
  /// **'기록에서 보이는 것'**
  String get angbaksa_fromRecords;

  /// No description provided for @angbaksa_care.
  ///
  /// In ko, this message translates to:
  /// **'이렇게 돌봐 주세요'**
  String get angbaksa_care;

  /// No description provided for @angbaksa_seeVet.
  ///
  /// In ko, this message translates to:
  /// **'병원에 갈 때'**
  String get angbaksa_seeVet;

  /// No description provided for @angbaksa_more.
  ///
  /// In ko, this message translates to:
  /// **'더보기'**
  String get angbaksa_more;

  /// No description provided for @angbaksa_answerNote.
  ///
  /// In ko, this message translates to:
  /// **'앵박사의 답은 기록과 일반적인 돌봄 정보예요. 진단이 아니에요'**
  String get angbaksa_answerNote;

  /// No description provided for @angbaksa_notAnswered.
  ///
  /// In ko, this message translates to:
  /// **'답을 받지 못했어요. 이 질문은 횟수에 세지 않았어요'**
  String get angbaksa_notAnswered;

  /// No description provided for @angbaksa_noResponse.
  ///
  /// In ko, this message translates to:
  /// **'답을 아직 받지 못했어요. 잠시 뒤 대화를 다시 열어 확인해 주세요'**
  String get angbaksa_noResponse;

  /// No description provided for @angbaksa_lateTitle.
  ///
  /// In ko, this message translates to:
  /// **'답이 늦어지고 있어요'**
  String get angbaksa_lateTitle;

  /// No description provided for @angbaksa_lateBody.
  ///
  /// In ko, this message translates to:
  /// **'답이 오면 여기에 보여 드려요. 화면을 나가도 답은 이 대화에 저장돼요. 연결이 끊긴 것 같으면 다시 보내 보세요.'**
  String get angbaksa_lateBody;

  /// No description provided for @angbaksa_offlineBody.
  ///
  /// In ko, this message translates to:
  /// **'인터넷에 연결되지 않아 답을 확인하지 못했어요. 연결되면 이어서 확인할게요.'**
  String get angbaksa_offlineBody;

  /// No description provided for @angbaksa_failedTitle.
  ///
  /// In ko, this message translates to:
  /// **'답을 받지 못했어요'**
  String get angbaksa_failedTitle;

  /// No description provided for @angbaksa_failedBody.
  ///
  /// In ko, this message translates to:
  /// **'이 질문은 횟수에 세지 않았어요. 잠시 뒤 다시 보내 보세요.'**
  String get angbaksa_failedBody;

  /// No description provided for @angbaksa_resend.
  ///
  /// In ko, this message translates to:
  /// **'다시 보내기'**
  String get angbaksa_resend;

  /// No description provided for @angbaksa_urgentTitle.
  ///
  /// In ko, this message translates to:
  /// **'위급하면 기다리지 마세요'**
  String get angbaksa_urgentTitle;

  /// No description provided for @angbaksa_urgentBody.
  ///
  /// In ko, this message translates to:
  /// **'바로 조류를 진료하는 병원에 연락해 주세요.'**
  String get angbaksa_urgentBody;

  /// No description provided for @angbaksa_arrived.
  ///
  /// In ko, this message translates to:
  /// **'답이 도착했어요'**
  String get angbaksa_arrived;

  /// No description provided for @angbaksa_notFound.
  ///
  /// In ko, this message translates to:
  /// **'지웠거나 찾을 수 없는 대화예요'**
  String get angbaksa_notFound;

  /// No description provided for @angbaksa_loadFailed.
  ///
  /// In ko, this message translates to:
  /// **'대화를 불러오지 못했어요'**
  String get angbaksa_loadFailed;

  /// No description provided for @angbaksa_delete.
  ///
  /// In ko, this message translates to:
  /// **'대화 지우기'**
  String get angbaksa_delete;

  /// No description provided for @angbaksa_deleteTitle.
  ///
  /// In ko, this message translates to:
  /// **'이 대화를 지울까요?'**
  String get angbaksa_deleteTitle;

  /// No description provided for @angbaksa_deleteBody.
  ///
  /// In ko, this message translates to:
  /// **'지운 대화는 되돌릴 수 없어요. 새의 기록은 그대로 남아요'**
  String get angbaksa_deleteBody;

  /// No description provided for @angbaksa_deleteFailed.
  ///
  /// In ko, this message translates to:
  /// **'대화를 지우지 못했어요. 다시 시도해 주세요'**
  String get angbaksa_deleteFailed;

  /// No description provided for @angbaksa_pastEmpty.
  ///
  /// In ko, this message translates to:
  /// **'아직 나눈 대화가 없어요'**
  String get angbaksa_pastEmpty;

  /// No description provided for @angbaksa_pastEmptyHint.
  ///
  /// In ko, this message translates to:
  /// **'앵박사에게 물어보면 여기에서 다시 볼 수 있어요'**
  String get angbaksa_pastEmptyHint;

  /// No description provided for @angbaksa_pastAsk.
  ///
  /// In ko, this message translates to:
  /// **'물어보러 가기'**
  String get angbaksa_pastAsk;

  /// No description provided for @angbaksa_pastLoadFailed.
  ///
  /// In ko, this message translates to:
  /// **'지난 대화를 불러오지 못했어요'**
  String get angbaksa_pastLoadFailed;

  /// No description provided for @angbaksa_pastLoadFailedHint.
  ///
  /// In ko, this message translates to:
  /// **'인터넷 연결을 확인하고 다시 시도해 주세요'**
  String get angbaksa_pastLoadFailedHint;

  /// No description provided for @angbaksa_untitled.
  ///
  /// In ko, this message translates to:
  /// **'제목 없는 대화'**
  String get angbaksa_untitled;

  /// No description provided for @angbaksa_earlier.
  ///
  /// In ko, this message translates to:
  /// **'이전 대화 더 보기'**
  String get angbaksa_earlier;

  /// No description provided for @angbaksa_oldChat.
  ///
  /// In ko, this message translates to:
  /// **'예전 앱에서 나눈 대화예요. 답은 참고로만 봐 주세요. 이어서 물으면 새 대화로 시작하고, 앵박사는 이 대화를 보지 않아요'**
  String get angbaksa_oldChat;

  /// No description provided for @angbaksa_askInNewChat.
  ///
  /// In ko, this message translates to:
  /// **'이어서 묻기'**
  String get angbaksa_askInNewChat;

  /// No description provided for @angbaksa_switchFailed.
  ///
  /// In ko, this message translates to:
  /// **'새를 바꾸지 못했어요. 다시 시도해 주세요'**
  String get angbaksa_switchFailed;

  /// No description provided for @weightSheet_title.
  ///
  /// In ko, this message translates to:
  /// **'{name} 체중'**
  String weightSheet_title(String name);

  /// No description provided for @weightSheet_centerToday.
  ///
  /// In ko, this message translates to:
  /// **'가운데 = 오늘 {weight}g'**
  String weightSheet_centerToday(String weight);

  /// No description provided for @weightSheet_centerYesterday.
  ///
  /// In ko, this message translates to:
  /// **'가운데 = 어제 {weight}g'**
  String weightSheet_centerYesterday(String weight);

  /// No description provided for @weightSheet_centerLast.
  ///
  /// In ko, this message translates to:
  /// **'가운데 = 지난 기록 {weight}g'**
  String weightSheet_centerLast(String weight);

  /// No description provided for @weightSheet_first.
  ///
  /// In ko, this message translates to:
  /// **'첫 기록이에요'**
  String get weightSheet_first;

  /// No description provided for @weightSheet_changeTime.
  ///
  /// In ko, this message translates to:
  /// **'{time} · 시간 바꾸기'**
  String weightSheet_changeTime(String time);

  /// No description provided for @weightSheet_chooseTime.
  ///
  /// In ko, this message translates to:
  /// **'시간 선택'**
  String get weightSheet_chooseTime;

  /// No description provided for @weightSheet_futureTime.
  ///
  /// In ko, this message translates to:
  /// **'지금보다 늦은 시간은 고를 수 없어요'**
  String get weightSheet_futureTime;

  /// No description provided for @a11y_weightDial.
  ///
  /// In ko, this message translates to:
  /// **'체중 다이얼'**
  String get a11y_weightDial;

  /// No description provided for @a11y_typeWeight.
  ///
  /// In ko, this message translates to:
  /// **'숫자로 입력하기'**
  String get a11y_typeWeight;

  /// No description provided for @foodSheet_title.
  ///
  /// In ko, this message translates to:
  /// **'{name} 사료'**
  String foodSheet_title(String name);

  /// No description provided for @foodSheet_addFood.
  ///
  /// In ko, this message translates to:
  /// **'사료 등록'**
  String get foodSheet_addFood;

  /// No description provided for @foodSheet_empty.
  ///
  /// In ko, this message translates to:
  /// **'먹는 사료를 등록하면 다음부터는 골라서 g만 기록해요'**
  String get foodSheet_empty;

  /// No description provided for @foodSheet_today.
  ///
  /// In ko, this message translates to:
  /// **'오늘 {grams}g · {food}'**
  String foodSheet_today(String grams, String food);

  /// No description provided for @foodSheet_yesterday.
  ///
  /// In ko, this message translates to:
  /// **'어제 {grams}g · {food}'**
  String foodSheet_yesterday(String grams, String food);

  /// No description provided for @foodSheet_last.
  ///
  /// In ko, this message translates to:
  /// **'{date} {grams}g · {food}'**
  String foodSheet_last(String date, String grams, String food);

  /// No description provided for @foodSheet_first.
  ///
  /// In ko, this message translates to:
  /// **'{food} 첫 기록이에요'**
  String foodSheet_first(String food);

  /// No description provided for @memoSheet_title.
  ///
  /// In ko, this message translates to:
  /// **'오늘 메모'**
  String get memoSheet_title;

  /// No description provided for @memoSheet_mood.
  ///
  /// In ko, this message translates to:
  /// **'오늘 기운'**
  String get memoSheet_mood;

  /// No description provided for @memoSheet_notes.
  ///
  /// In ko, this message translates to:
  /// **'메모'**
  String get memoSheet_notes;

  /// No description provided for @memoSheet_hint.
  ///
  /// In ko, this message translates to:
  /// **'오늘 눈에 띈 점을 적어 주세요'**
  String get memoSheet_hint;

  /// No description provided for @memoSheet_askAngbaksa.
  ///
  /// In ko, this message translates to:
  /// **'기운 없는 날이 이어지면 앵박사에게 물어보세요'**
  String get memoSheet_askAngbaksa;

  /// No description provided for @mood_great.
  ///
  /// In ko, this message translates to:
  /// **'쌩쌩해요'**
  String get mood_great;

  /// No description provided for @mood_good.
  ///
  /// In ko, this message translates to:
  /// **'좋아요'**
  String get mood_good;

  /// No description provided for @mood_normal.
  ///
  /// In ko, this message translates to:
  /// **'보통'**
  String get mood_normal;

  /// No description provided for @mood_bad.
  ///
  /// In ko, this message translates to:
  /// **'처져요'**
  String get mood_bad;

  /// No description provided for @mood_sick.
  ///
  /// In ko, this message translates to:
  /// **'없어요'**
  String get mood_sick;

  /// No description provided for @mood_ofDay.
  ///
  /// In ko, this message translates to:
  /// **'기운: {mood}'**
  String mood_ofDay(String mood);

  /// No description provided for @foodForm_manualTitle.
  ///
  /// In ko, this message translates to:
  /// **'직접 입력하기'**
  String get foodForm_manualTitle;

  /// No description provided for @foodForm_name.
  ///
  /// In ko, this message translates to:
  /// **'사료 이름'**
  String get foodForm_name;

  /// No description provided for @foodForm_nameHint.
  ///
  /// In ko, this message translates to:
  /// **'예: 소형 펠릿'**
  String get foodForm_nameHint;

  /// No description provided for @foodForm_nameRequired.
  ///
  /// In ko, this message translates to:
  /// **'사료 이름을 입력해 주세요'**
  String get foodForm_nameRequired;

  /// No description provided for @foodForm_kind.
  ///
  /// In ko, this message translates to:
  /// **'사료 종류'**
  String get foodForm_kind;

  /// No description provided for @foodForm_kindPellet.
  ///
  /// In ko, this message translates to:
  /// **'펠릿'**
  String get foodForm_kindPellet;

  /// No description provided for @foodForm_kindSeed.
  ///
  /// In ko, this message translates to:
  /// **'씨앗'**
  String get foodForm_kindSeed;

  /// No description provided for @foodForm_kindFormula.
  ///
  /// In ko, this message translates to:
  /// **'이유식'**
  String get foodForm_kindFormula;

  /// No description provided for @foodForm_kindTreat.
  ///
  /// In ko, this message translates to:
  /// **'간식'**
  String get foodForm_kindTreat;

  /// No description provided for @foodForm_nutrients.
  ///
  /// In ko, this message translates to:
  /// **'성분표'**
  String get foodForm_nutrients;

  /// No description provided for @foodForm_nutrientsOptional.
  ///
  /// In ko, this message translates to:
  /// **'모르는 성분은 비워 두세요'**
  String get foodForm_nutrientsOptional;

  /// No description provided for @foodForm_columnNutrient.
  ///
  /// In ko, this message translates to:
  /// **'성분'**
  String get foodForm_columnNutrient;

  /// No description provided for @foodForm_columnLabel.
  ///
  /// In ko, this message translates to:
  /// **'표기'**
  String get foodForm_columnLabel;

  /// No description provided for @foodForm_columnPerGram.
  ///
  /// In ko, this message translates to:
  /// **'1g당'**
  String get foodForm_columnPerGram;

  /// No description provided for @foodForm_protein.
  ///
  /// In ko, this message translates to:
  /// **'조단백질'**
  String get foodForm_protein;

  /// No description provided for @foodForm_fat.
  ///
  /// In ko, this message translates to:
  /// **'조지방'**
  String get foodForm_fat;

  /// No description provided for @foodForm_fiber.
  ///
  /// In ko, this message translates to:
  /// **'조섬유'**
  String get foodForm_fiber;

  /// No description provided for @foodForm_ash.
  ///
  /// In ko, this message translates to:
  /// **'조회분'**
  String get foodForm_ash;

  /// No description provided for @foodForm_calcium.
  ///
  /// In ko, this message translates to:
  /// **'칼슘'**
  String get foodForm_calcium;

  /// No description provided for @foodForm_phosphorus.
  ///
  /// In ko, this message translates to:
  /// **'인'**
  String get foodForm_phosphorus;

  /// No description provided for @foodForm_moisture.
  ///
  /// In ko, this message translates to:
  /// **'수분'**
  String get foodForm_moisture;

  /// No description provided for @foodForm_energy.
  ///
  /// In ko, this message translates to:
  /// **'열량'**
  String get foodForm_energy;

  /// No description provided for @foodForm_atLeast.
  ///
  /// In ko, this message translates to:
  /// **'{amount} 이상'**
  String foodForm_atLeast(String amount);

  /// No description provided for @foodForm_atMost.
  ///
  /// In ko, this message translates to:
  /// **'{amount} 이하'**
  String foodForm_atMost(String amount);

  /// No description provided for @foodForm_example.
  ///
  /// In ko, this message translates to:
  /// **'예: {amount}'**
  String foodForm_example(String amount);

  /// No description provided for @foodForm_percentTooBig.
  ///
  /// In ko, this message translates to:
  /// **'{nutrient}: 100%를 넘을 수 없어요'**
  String foodForm_percentTooBig(String nutrient);

  /// No description provided for @foodForm_energyTooBig.
  ///
  /// In ko, this message translates to:
  /// **'열량은 1g당 값이에요. kcal/kg이면 1000으로 나눠 주세요'**
  String get foodForm_energyTooBig;

  /// No description provided for @foodForm_saved.
  ///
  /// In ko, this message translates to:
  /// **'사료를 등록했어요'**
  String get foodForm_saved;

  /// No description provided for @foodForm_saveFailed.
  ///
  /// In ko, this message translates to:
  /// **'사료를 등록하지 못했어요. 다시 시도해 주세요'**
  String get foodForm_saveFailed;

  /// No description provided for @foodForm_boundMin.
  ///
  /// In ko, this message translates to:
  /// **'이상'**
  String get foodForm_boundMin;

  /// No description provided for @foodForm_boundMax.
  ///
  /// In ko, this message translates to:
  /// **'이하'**
  String get foodForm_boundMax;

  /// No description provided for @foodForm_boundNone.
  ///
  /// In ko, this message translates to:
  /// **'없음'**
  String get foodForm_boundNone;

  /// No description provided for @foodForm_changeBound.
  ///
  /// In ko, this message translates to:
  /// **'이상·이하 바꾸기'**
  String get foodForm_changeBound;

  /// No description provided for @foodLabel_heading.
  ///
  /// In ko, this message translates to:
  /// **'사료 봉지 뒷면의\n성분표를 찍어 주세요'**
  String get foodLabel_heading;

  /// No description provided for @foodLabel_exampleTitle.
  ///
  /// In ko, this message translates to:
  /// **'등록성분량 · Guaranteed Analysis'**
  String get foodLabel_exampleTitle;

  /// No description provided for @foodLabel_exampleNote.
  ///
  /// In ko, this message translates to:
  /// **'\'등록성분량\' 또는 \'Guaranteed Analysis\'라고 적힌 표'**
  String get foodLabel_exampleNote;

  /// No description provided for @foodLabel_aiNote.
  ///
  /// In ko, this message translates to:
  /// **'AI가 읽어서 1g당 영양으로 저장해요'**
  String get foodLabel_aiNote;

  /// No description provided for @foodLabel_remaining.
  ///
  /// In ko, this message translates to:
  /// **'오늘 {limit}번 중 {count}번 남았어요'**
  String foodLabel_remaining(int limit, int count);

  /// No description provided for @foodLabel_take.
  ///
  /// In ko, this message translates to:
  /// **'성분표 찍기'**
  String get foodLabel_take;

  /// No description provided for @foodLabel_frameGuide.
  ///
  /// In ko, this message translates to:
  /// **'글자가 화면을 가득 채우게 담아 주세요'**
  String get foodLabel_frameGuide;

  /// No description provided for @foodLabel_badge.
  ///
  /// In ko, this message translates to:
  /// **'성분표가 네모 안에 들어오게 찍어 주세요'**
  String get foodLabel_badge;

  /// No description provided for @foodLabel_runningTitle.
  ///
  /// In ko, this message translates to:
  /// **'성분표 읽는 중'**
  String get foodLabel_runningTitle;

  /// No description provided for @foodLabel_runningHeading.
  ///
  /// In ko, this message translates to:
  /// **'성분표를 읽고 있어요'**
  String get foodLabel_runningHeading;

  /// No description provided for @foodLabel_runningBody.
  ///
  /// In ko, this message translates to:
  /// **'영양 성분을 정리하고 있어요'**
  String get foodLabel_runningBody;

  /// No description provided for @foodLabel_confirmTitle.
  ///
  /// In ko, this message translates to:
  /// **'성분표 확인'**
  String get foodLabel_confirmTitle;

  /// No description provided for @foodLabel_readValues.
  ///
  /// In ko, this message translates to:
  /// **'성분표에서 읽은 값'**
  String get foodLabel_readValues;

  /// No description provided for @foodLabel_someMissing.
  ///
  /// In ko, this message translates to:
  /// **'읽지 못했거나 적혀 있지 않은 성분은 비워 두었어요'**
  String get foodLabel_someMissing;

  /// No description provided for @foodLabel_notRead.
  ///
  /// In ko, this message translates to:
  /// **'못 읽었어요'**
  String get foodLabel_notRead;

  /// No description provided for @foodLabel_canEdit.
  ///
  /// In ko, this message translates to:
  /// **'잘못 읽은 값은 눌러서 고칠 수 있어요'**
  String get foodLabel_canEdit;

  /// No description provided for @foodLabel_compare.
  ///
  /// In ko, this message translates to:
  /// **'AI가 읽은 값이에요. 봉지 표기와 한 번 비교해 주세요'**
  String get foodLabel_compare;

  /// No description provided for @foodLabel_unreadableTitle.
  ///
  /// In ko, this message translates to:
  /// **'성분표 글자가 잘 안 보여요'**
  String get foodLabel_unreadableTitle;

  /// No description provided for @foodLabel_unreadableBody.
  ///
  /// In ko, this message translates to:
  /// **'밝은 곳에서 글자가 화면을 가득 채우게 찍어 주세요'**
  String get foodLabel_unreadableBody;

  /// No description provided for @foodLabel_limitTitle.
  ///
  /// In ko, this message translates to:
  /// **'오늘 성분표 읽기 {count}번을\n다 썼어요'**
  String foodLabel_limitTitle(int count);

  /// No description provided for @foodLabel_failuresTitle.
  ///
  /// In ko, this message translates to:
  /// **'오늘은 성분표를\n더 읽을 수 없어요'**
  String get foodLabel_failuresTitle;

  /// No description provided for @foodLabel_failuresBody.
  ///
  /// In ko, this message translates to:
  /// **'읽지 못한 사진이 많았어요. 내일 다시 찍을 수 있어요.\n그동안은 직접 입력할 수 있어요'**
  String get foodLabel_failuresBody;

  /// No description provided for @foodLabel_limitBody.
  ///
  /// In ko, this message translates to:
  /// **'내일 다시 찍을 수 있어요.\n그동안은 직접 입력할 수 있어요'**
  String get foodLabel_limitBody;

  /// No description provided for @foodLabel_errorTitle.
  ///
  /// In ko, this message translates to:
  /// **'성분표를 읽지 못했어요'**
  String get foodLabel_errorTitle;

  /// No description provided for @error_saveFoodFailed.
  ///
  /// In ko, this message translates to:
  /// **'사료 기록을 저장하지 못했어요. 다시 시도해 주세요'**
  String get error_saveFoodFailed;

  /// No description provided for @error_saveMemoFailed.
  ///
  /// In ko, this message translates to:
  /// **'메모를 저장하지 못했어요. 다시 시도해 주세요'**
  String get error_saveMemoFailed;

  /// No description provided for @a11y_foodWheel.
  ///
  /// In ko, this message translates to:
  /// **'사료 양'**
  String get a11y_foodWheel;

  /// No description provided for @calendar_title.
  ///
  /// In ko, this message translates to:
  /// **'캘린더'**
  String get calendar_title;

  /// No description provided for @calendar_locked.
  ///
  /// In ko, this message translates to:
  /// **'잠김'**
  String get calendar_locked;

  /// No description provided for @calendar_lockedMessage.
  ///
  /// In ko, this message translates to:
  /// **'{name} 오늘 체중을 재면\n지난 기록이 열려요'**
  String calendar_lockedMessage(String name);

  /// No description provided for @calendar_weigh.
  ///
  /// In ko, this message translates to:
  /// **'체중 재기'**
  String get calendar_weigh;

  /// No description provided for @calendar_dayEmpty.
  ///
  /// In ko, this message translates to:
  /// **'{date} · 기록 없음'**
  String calendar_dayEmpty(String date);

  /// No description provided for @calendar_weight.
  ///
  /// In ko, this message translates to:
  /// **'체중 {weight}g'**
  String calendar_weight(String weight);

  /// No description provided for @calendar_noWeight.
  ///
  /// In ko, this message translates to:
  /// **'체중 기록이 없어요'**
  String get calendar_noWeight;

  /// No description provided for @calendar_sameAsDayBefore.
  ///
  /// In ko, this message translates to:
  /// **'전날과 같아요'**
  String get calendar_sameAsDayBefore;

  /// No description provided for @calendar_lessThanDayBefore.
  ///
  /// In ko, this message translates to:
  /// **'전날보다 {diff}g 줄었어요'**
  String calendar_lessThanDayBefore(String diff);

  /// No description provided for @calendar_moreThanDayBefore.
  ///
  /// In ko, this message translates to:
  /// **'전날보다 {diff}g 늘었어요'**
  String calendar_moreThanDayBefore(String diff);

  /// No description provided for @calendar_food.
  ///
  /// In ko, this message translates to:
  /// **'사료 {grams}g'**
  String calendar_food(String grams);

  /// No description provided for @calendar_foodRecorded.
  ///
  /// In ko, this message translates to:
  /// **'사료 기록 있음'**
  String get calendar_foodRecorded;

  /// No description provided for @calendar_activity.
  ///
  /// In ko, this message translates to:
  /// **'활동량 {level}/5'**
  String calendar_activity(String level);

  /// No description provided for @calendar_memo.
  ///
  /// In ko, this message translates to:
  /// **'메모: {memo}'**
  String calendar_memo(String memo);

  /// No description provided for @calendar_loadFailed.
  ///
  /// In ko, this message translates to:
  /// **'사료와 메모를 불러오지 못했어요'**
  String get calendar_loadFailed;

  /// No description provided for @calendar_openDay.
  ///
  /// In ko, this message translates to:
  /// **'이 날 자세히 보기'**
  String get calendar_openDay;

  /// No description provided for @dayDetail_addRecord.
  ///
  /// In ko, this message translates to:
  /// **'이 날 기록 추가'**
  String get dayDetail_addRecord;

  /// No description provided for @dayDetail_pastHint.
  ///
  /// In ko, this message translates to:
  /// **'지난 날 기록은 연속 기록에 들어가지 않아요'**
  String get dayDetail_pastHint;

  /// No description provided for @dayDetail_openToday.
  ///
  /// In ko, this message translates to:
  /// **'오늘 기록 보기·추가'**
  String get dayDetail_openToday;

  /// No description provided for @dayDetail_weight.
  ///
  /// In ko, this message translates to:
  /// **'체중'**
  String get dayDetail_weight;

  /// No description provided for @dayDetail_food.
  ///
  /// In ko, this message translates to:
  /// **'사료'**
  String get dayDetail_food;

  /// No description provided for @dayDetail_memo.
  ///
  /// In ko, this message translates to:
  /// **'기운과 메모'**
  String get dayDetail_memo;

  /// No description provided for @dayDetail_photos.
  ///
  /// In ko, this message translates to:
  /// **'사진 확인'**
  String get dayDetail_photos;

  /// No description provided for @dayDetail_addWeight.
  ///
  /// In ko, this message translates to:
  /// **'체중 추가'**
  String get dayDetail_addWeight;

  /// No description provided for @dayDetail_addFood.
  ///
  /// In ko, this message translates to:
  /// **'사료 추가'**
  String get dayDetail_addFood;

  /// No description provided for @dayDetail_addPhoto.
  ///
  /// In ko, this message translates to:
  /// **'사진 추가'**
  String get dayDetail_addPhoto;

  /// No description provided for @dayDetail_noFood.
  ///
  /// In ko, this message translates to:
  /// **'사료 기록이 없어요'**
  String get dayDetail_noFood;

  /// No description provided for @dayDetail_noMemo.
  ///
  /// In ko, this message translates to:
  /// **'남긴 메모가 없어요'**
  String get dayDetail_noMemo;

  /// No description provided for @dayDetail_unknownTime.
  ///
  /// In ko, this message translates to:
  /// **'시각 모름'**
  String get dayDetail_unknownTime;

  /// No description provided for @dayDetail_shelter.
  ///
  /// In ko, this message translates to:
  /// **'Lopi 쉼터 기록'**
  String get dayDetail_shelter;

  /// No description provided for @dayDetail_representative.
  ///
  /// In ko, this message translates to:
  /// **'이날의 대표 체중'**
  String get dayDetail_representative;

  /// No description provided for @dayDetail_served.
  ///
  /// In ko, this message translates to:
  /// **'준 양'**
  String get dayDetail_served;

  /// No description provided for @dayDetail_edited.
  ///
  /// In ko, this message translates to:
  /// **'수정했어요'**
  String get dayDetail_edited;

  /// No description provided for @dayDetail_deleted.
  ///
  /// In ko, this message translates to:
  /// **'지웠어요'**
  String get dayDetail_deleted;

  /// No description provided for @dayDetail_excluded.
  ///
  /// In ko, this message translates to:
  /// **'이 측정을 뺐어요'**
  String get dayDetail_excluded;

  /// No description provided for @dayDetail_exclude.
  ///
  /// In ko, this message translates to:
  /// **'이 측정 빼기'**
  String get dayDetail_exclude;

  /// No description provided for @dayDetail_excludeConfirm.
  ///
  /// In ko, this message translates to:
  /// **'이 측정을 뺄까요?'**
  String get dayDetail_excludeConfirm;

  /// No description provided for @dayDetail_excludeMessage.
  ///
  /// In ko, this message translates to:
  /// **'쉼터가 잰 값은 고칠 수 없고 뺄 수만 있어요. 뺀 측정은 쉼터가 연결되어 있는 동안 \'쉼터 측정\'에서 다시 넣을 수 있어요.'**
  String get dayDetail_excludeMessage;

  /// No description provided for @dayDetail_excludeAction.
  ///
  /// In ko, this message translates to:
  /// **'빼기'**
  String get dayDetail_excludeAction;

  /// No description provided for @dayDetail_deleteMessage.
  ///
  /// In ko, this message translates to:
  /// **'지운 기록은 되돌릴 수 없어요.'**
  String get dayDetail_deleteMessage;

  /// No description provided for @dayDetail_deleteAction.
  ///
  /// In ko, this message translates to:
  /// **'지우기'**
  String get dayDetail_deleteAction;

  /// No description provided for @dayDetail_changeFailed.
  ///
  /// In ko, this message translates to:
  /// **'기록을 바꾸지 못했어요. 다시 시도해 주세요'**
  String get dayDetail_changeFailed;

  /// No description provided for @dayDetail_ask.
  ///
  /// In ko, this message translates to:
  /// **'앵박사에게 이날 물어보기'**
  String get dayDetail_ask;

  /// No description provided for @dayDetail_collapse.
  ///
  /// In ko, this message translates to:
  /// **'달력으로 돌아가기'**
  String get dayDetail_collapse;

  /// No description provided for @dayDetail_added.
  ///
  /// In ko, this message translates to:
  /// **'{date} 기록을 추가했어요'**
  String dayDetail_added(String date);

  /// No description provided for @dayDetail_weightTitle.
  ///
  /// In ko, this message translates to:
  /// **'{date} 체중'**
  String dayDetail_weightTitle(String date);

  /// No description provided for @dayDetail_foodTitle.
  ///
  /// In ko, this message translates to:
  /// **'{date} 사료'**
  String dayDetail_foodTitle(String date);

  /// No description provided for @dayDetail_memoTitle.
  ///
  /// In ko, this message translates to:
  /// **'{date} 메모'**
  String dayDetail_memoTitle(String date);

  /// No description provided for @dayDetail_editWeightTitle.
  ///
  /// In ko, this message translates to:
  /// **'{date} 체중 수정'**
  String dayDetail_editWeightTitle(String date);

  /// No description provided for @dayDetail_editFoodTitle.
  ///
  /// In ko, this message translates to:
  /// **'{date} 사료 수정'**
  String dayDetail_editFoodTitle(String date);

  /// No description provided for @dayDetail_deleteWeightConfirm.
  ///
  /// In ko, this message translates to:
  /// **'{date} 체중 기록을 지울까요?'**
  String dayDetail_deleteWeightConfirm(String date);

  /// No description provided for @dayDetail_deleteFoodConfirm.
  ///
  /// In ko, this message translates to:
  /// **'{date} 사료 기록을 지울까요?'**
  String dayDetail_deleteFoodConfirm(String date);

  /// No description provided for @dayDetail_deleteMemoConfirm.
  ///
  /// In ko, this message translates to:
  /// **'{date} 기운과 메모를 지울까요?'**
  String dayDetail_deleteMemoConfirm(String date);

  /// No description provided for @dayDetail_recordedAt.
  ///
  /// In ko, this message translates to:
  /// **'{time} 기록'**
  String dayDetail_recordedAt(String time);

  /// No description provided for @dayDetail_foodTotal.
  ///
  /// In ko, this message translates to:
  /// **'모두 {grams}g'**
  String dayDetail_foodTotal(String grams);

  /// No description provided for @dayDetail_photoOf.
  ///
  /// In ko, this message translates to:
  /// **'{target} 사진 확인'**
  String dayDetail_photoOf(String target);

  /// No description provided for @dayDetail_more.
  ///
  /// In ko, this message translates to:
  /// **'{record} 더 보기'**
  String dayDetail_more(String record);

  /// No description provided for @dayDetail_centerOriginal.
  ///
  /// In ko, this message translates to:
  /// **'가운데 = 원래 {weight}g'**
  String dayDetail_centerOriginal(String weight);

  /// No description provided for @dayDetail_centerThatDay.
  ///
  /// In ko, this message translates to:
  /// **'가운데 = 그날 {weight}g'**
  String dayDetail_centerThatDay(String weight);

  /// No description provided for @dayDetail_centerDayBefore.
  ///
  /// In ko, this message translates to:
  /// **'가운데 = 전날 {weight}g'**
  String dayDetail_centerDayBefore(String weight);

  /// No description provided for @dayDetail_centerLater.
  ///
  /// In ko, this message translates to:
  /// **'가운데 = 이후 기록 {weight}g'**
  String dayDetail_centerLater(String weight);

  /// No description provided for @foodSheet_original.
  ///
  /// In ko, this message translates to:
  /// **'원래 {grams}g · {food}'**
  String foodSheet_original(String grams, String food);

  /// No description provided for @memoSheet_moodOnDay.
  ///
  /// In ko, this message translates to:
  /// **'기운'**
  String get memoSheet_moodOnDay;

  /// No description provided for @memoSheet_hintOnDay.
  ///
  /// In ko, this message translates to:
  /// **'눈에 띈 점을 적어 주세요'**
  String get memoSheet_hintOnDay;

  /// No description provided for @calendar_dayRecorded.
  ///
  /// In ko, this message translates to:
  /// **'기록 있음'**
  String get calendar_dayRecorded;

  /// No description provided for @photo_title.
  ///
  /// In ko, this message translates to:
  /// **'사진으로 확인'**
  String get photo_title;

  /// No description provided for @photo_frameGuide.
  ///
  /// In ko, this message translates to:
  /// **'궁금한 부분을 화면 안에 담아 주세요'**
  String get photo_frameGuide;

  /// No description provided for @photo_noNeedToPick.
  ///
  /// In ko, this message translates to:
  /// **'부위는 고르지 않아도 돼요'**
  String get photo_noNeedToPick;

  /// No description provided for @photo_shutter.
  ///
  /// In ko, this message translates to:
  /// **'사진 찍기'**
  String get photo_shutter;

  /// No description provided for @photo_album.
  ///
  /// In ko, this message translates to:
  /// **'앨범에서 고르기'**
  String get photo_album;

  /// No description provided for @photo_accessDeniedTitle.
  ///
  /// In ko, this message translates to:
  /// **'카메라나 사진을 쓸 수 없어요'**
  String get photo_accessDeniedTitle;

  /// No description provided for @photo_accessDeniedBody.
  ///
  /// In ko, this message translates to:
  /// **'설정에서 허용하거나 앨범에서 사진을 골라 주세요'**
  String get photo_accessDeniedBody;

  /// No description provided for @photo_openSettings.
  ///
  /// In ko, this message translates to:
  /// **'설정 열기'**
  String get photo_openSettings;

  /// No description provided for @photo_pickFailed.
  ///
  /// In ko, this message translates to:
  /// **'사진을 가져오지 못했어요. 다시 해 보거나 앨범에서 골라 주세요'**
  String get photo_pickFailed;

  /// No description provided for @photo_runningTitle.
  ///
  /// In ko, this message translates to:
  /// **'사진 확인 중'**
  String get photo_runningTitle;

  /// No description provided for @photo_runningHeading.
  ///
  /// In ko, this message translates to:
  /// **'사진을 보고 있어요'**
  String get photo_runningHeading;

  /// No description provided for @photo_runningBody.
  ///
  /// In ko, this message translates to:
  /// **'사진에서 보이는 점을 찾고 있어요'**
  String get photo_runningBody;

  /// No description provided for @photo_resultTitle.
  ///
  /// In ko, this message translates to:
  /// **'사진 확인 결과'**
  String get photo_resultTitle;

  /// No description provided for @photo_retakeBlurryTitle.
  ///
  /// In ko, this message translates to:
  /// **'사진이 흐려서 판단하기 어려워요'**
  String get photo_retakeBlurryTitle;

  /// No description provided for @photo_retakeBlurryBody.
  ///
  /// In ko, this message translates to:
  /// **'밝은 곳에서 조금 더 가까이 찍어 주세요'**
  String get photo_retakeBlurryBody;

  /// No description provided for @photo_retakeNoSubjectTitle.
  ///
  /// In ko, this message translates to:
  /// **'사진에서 새나 배설물을 찾지 못했어요'**
  String get photo_retakeNoSubjectTitle;

  /// No description provided for @photo_retakeNoSubjectBody.
  ///
  /// In ko, this message translates to:
  /// **'궁금한 부분이 크게 보이게 찍어 주세요. 잘못 봤다면 부위를 직접 골라 주세요'**
  String get photo_retakeNoSubjectBody;

  /// No description provided for @photo_retakeNotVisibleTitle.
  ///
  /// In ko, this message translates to:
  /// **'살펴볼 부분이 잘 보이지 않아요'**
  String get photo_retakeNotVisibleTitle;

  /// No description provided for @photo_retakeNotCounted.
  ///
  /// In ko, this message translates to:
  /// **'이번 사진은 횟수에 세지 않았어요'**
  String get photo_retakeNotCounted;

  /// No description provided for @photo_retake.
  ///
  /// In ko, this message translates to:
  /// **'다시 찍기'**
  String get photo_retake;

  /// No description provided for @photo_pickTarget.
  ///
  /// In ko, this message translates to:
  /// **'부위 직접 고르기'**
  String get photo_pickTarget;

  /// No description provided for @photo_askInText.
  ///
  /// In ko, this message translates to:
  /// **'앵박사에게 글로 물어보기'**
  String get photo_askInText;

  /// No description provided for @photo_askMore.
  ///
  /// In ko, this message translates to:
  /// **'앵박사에게 이어서 묻기'**
  String get photo_askMore;

  /// No description provided for @photo_retry.
  ///
  /// In ko, this message translates to:
  /// **'다시 시도'**
  String get photo_retry;

  /// No description provided for @photo_limitTitle.
  ///
  /// In ko, this message translates to:
  /// **'이번 달 사진 확인\n{count}번을 다 썼어요'**
  String photo_limitTitle(int count);

  /// No description provided for @photo_limitBody.
  ///
  /// In ko, this message translates to:
  /// **'{date}부터 다시 쓸 수 있어요'**
  String photo_limitBody(DateTime date);

  /// No description provided for @photo_errorTitle.
  ///
  /// In ko, this message translates to:
  /// **'사진을 확인하지 못했어요'**
  String get photo_errorTitle;

  /// No description provided for @photo_errorFailed.
  ///
  /// In ko, this message translates to:
  /// **'인터넷 연결을 확인하고 잠시 뒤 다시 시도해 주세요'**
  String get photo_errorFailed;

  /// No description provided for @photo_errorTooLarge.
  ///
  /// In ko, this message translates to:
  /// **'사진이 너무 커요. 10MB보다 작은 사진을 골라 주세요'**
  String get photo_errorTooLarge;

  /// No description provided for @photo_errorUnreadable.
  ///
  /// In ko, this message translates to:
  /// **'열 수 없는 사진이에요. 다른 사진을 골라 주세요'**
  String get photo_errorUnreadable;

  /// No description provided for @photo_errorTooMany.
  ///
  /// In ko, this message translates to:
  /// **'짧은 시간에 여러 번 확인했어요. 잠시 후 다시 시도해 주세요'**
  String get photo_errorTooMany;

  /// No description provided for @photo_targetName.
  ///
  /// In ko, this message translates to:
  /// **'{target, select, full_body{전체 모습} eye{눈} beak{부리} feather{깃털} foot{발} droppings{배설물} other{사진}}'**
  String photo_targetName(String target);

  /// No description provided for @photo_checkedAs.
  ///
  /// In ko, this message translates to:
  /// **'{target, select, full_body{전체 모습으로} eye{눈으로} beak{부리로} feather{깃털로} foot{발로} droppings{배설물로} other{사진으로}} 분석했어요'**
  String photo_checkedAs(String target);

  /// No description provided for @photo_change.
  ///
  /// In ko, this message translates to:
  /// **'바꾸기'**
  String get photo_change;

  /// No description provided for @photo_changeTitle.
  ///
  /// In ko, this message translates to:
  /// **'어떤 부분인가요?'**
  String get photo_changeTitle;

  /// No description provided for @photo_changeNotice.
  ///
  /// In ko, this message translates to:
  /// **'같은 사진은 부위를 바꿔도 한 번만 세요'**
  String get photo_changeNotice;

  /// No description provided for @photo_changeNotVisible.
  ///
  /// In ko, this message translates to:
  /// **'이 사진에서는 고른 부분이 잘 보이지 않아요'**
  String get photo_changeNotVisible;

  /// No description provided for @photo_changeFailed.
  ///
  /// In ko, this message translates to:
  /// **'부위를 바꾸지 못했어요. 다시 시도해 주세요'**
  String get photo_changeFailed;

  /// No description provided for @photo_seen.
  ///
  /// In ko, this message translates to:
  /// **'사진에서 보이는 점'**
  String get photo_seen;

  /// No description provided for @photo_possibleCauses.
  ///
  /// In ko, this message translates to:
  /// **'가능한 원인'**
  String get photo_possibleCauses;

  /// No description provided for @photo_nextStep.
  ///
  /// In ko, this message translates to:
  /// **'이렇게 해 보세요'**
  String get photo_nextStep;

  /// No description provided for @photo_noticeNotable.
  ///
  /// In ko, this message translates to:
  /// **'살펴볼 점이 있었어요. 조류를 진료하는 병원에 사진을 보여 주고 물어보세요.'**
  String get photo_noticeNotable;

  /// No description provided for @photo_noticeNothing.
  ///
  /// In ko, this message translates to:
  /// **'눈에 띄는 점은 찾지 못했어요. 평소와 다른 모습이 있으면 조류를 진료하는 병원에 물어보세요.'**
  String get photo_noticeNothing;

  /// No description provided for @photo_noticeUnclear.
  ///
  /// In ko, this message translates to:
  /// **'사진만으로는 알기 어려웠어요. 걱정되는 점이 있으면 조류를 진료하는 병원에 물어보세요.'**
  String get photo_noticeUnclear;

  /// No description provided for @photo_statusNotable.
  ///
  /// In ko, this message translates to:
  /// **'살펴볼 점 있음'**
  String get photo_statusNotable;

  /// No description provided for @photo_statusNothing.
  ///
  /// In ko, this message translates to:
  /// **'눈에 띄는 점 없음'**
  String get photo_statusNothing;

  /// No description provided for @photo_statusUnclear.
  ///
  /// In ko, this message translates to:
  /// **'알기 어려움'**
  String get photo_statusUnclear;

  /// No description provided for @photo_disclaimer.
  ///
  /// In ko, this message translates to:
  /// **'사진 한 장만 보고 적은 내용이에요. 진단이 아니에요.'**
  String get photo_disclaimer;

  /// No description provided for @streak_days.
  ///
  /// In ko, this message translates to:
  /// **'{count}일째'**
  String streak_days(int count);

  /// No description provided for @streak_gained.
  ///
  /// In ko, this message translates to:
  /// **'+1'**
  String get streak_gained;

  /// No description provided for @streak_birdsToday.
  ///
  /// In ko, this message translates to:
  /// **'오늘 {total}마리 중 {done}마리 기록'**
  String streak_birdsToday(int total, int done);

  /// No description provided for @streak_start.
  ///
  /// In ko, this message translates to:
  /// **'오늘 기록하면 연속 기록이 시작돼요'**
  String get streak_start;

  /// No description provided for @streak_best.
  ///
  /// In ko, this message translates to:
  /// **'최고 기록 {count}일'**
  String streak_best(int count);

  /// No description provided for @streak_milestoneWeek.
  ///
  /// In ko, this message translates to:
  /// **'7일 연속 기록했어요! 일주일이 쌓였어요'**
  String get streak_milestoneWeek;

  /// No description provided for @streak_milestoneMonth.
  ///
  /// In ko, this message translates to:
  /// **'30일 연속 기록했어요! 한 달이 쌓였어요'**
  String get streak_milestoneMonth;

  /// No description provided for @streak_milestone.
  ///
  /// In ko, this message translates to:
  /// **'{count}일 연속 기록했어요!'**
  String streak_milestone(int count);

  /// No description provided for @streak_rule.
  ///
  /// In ko, this message translates to:
  /// **'체중을 잰 그날 바로 기록해야 이어져요. 지난 날짜를 나중에 채우면 기록은 남지만 연속 기록에는 들어가지 않아요.'**
  String get streak_rule;

  /// No description provided for @streak_startedAfterUpdate.
  ///
  /// In ko, this message translates to:
  /// **'업데이트하기 전 기록은 언제 입력했는지 알 수 없어 세지 않았어요. 기록은 그대로 남아 있어요.'**
  String get streak_startedAfterUpdate;

  /// No description provided for @streak_dayCounted.
  ///
  /// In ko, this message translates to:
  /// **'{day} 기록함'**
  String streak_dayCounted(String day);

  /// No description provided for @streak_dayNotCounted.
  ///
  /// In ko, this message translates to:
  /// **'{day} 연속 기록 없음'**
  String streak_dayNotCounted(String day);

  /// No description provided for @shelter_name.
  ///
  /// In ko, this message translates to:
  /// **'Lopi 쉼터'**
  String get shelter_name;

  /// No description provided for @shelter_nameWithCode.
  ///
  /// In ko, this message translates to:
  /// **'Lopi 쉼터 · {code}'**
  String shelter_nameWithCode(String code);

  /// No description provided for @shelter_introTitle.
  ///
  /// In ko, this message translates to:
  /// **'들어가 쉬기만 하면\n체중이 기록돼요'**
  String get shelter_introTitle;

  /// No description provided for @shelter_introHandsFree.
  ///
  /// In ko, this message translates to:
  /// **'손대지 않아도 들어갈 때마다 재요'**
  String get shelter_introHandsFree;

  /// No description provided for @shelter_introManyBirds.
  ///
  /// In ko, this message translates to:
  /// **'여러 마리면 체중으로 구분하고, 헷갈리면 물어봐요'**
  String get shelter_introManyBirds;

  /// No description provided for @shelter_introCarry.
  ///
  /// In ko, this message translates to:
  /// **'병원 갈 땐 닫아서 그대로 들고 가요'**
  String get shelter_introCarry;

  /// No description provided for @shelter_introConnect.
  ///
  /// In ko, this message translates to:
  /// **'이미 있어요 · 연결하기'**
  String get shelter_introConnect;

  /// No description provided for @shelter_progress.
  ///
  /// In ko, this message translates to:
  /// **'{total}단계 중 {step}단계'**
  String shelter_progress(int step, int total);

  /// No description provided for @shelter_prepareTitle.
  ///
  /// In ko, this message translates to:
  /// **'허브 전원 버튼을\n3초 눌러 주세요'**
  String get shelter_prepareTitle;

  /// No description provided for @shelter_prepareBody.
  ///
  /// In ko, this message translates to:
  /// **'초록 불 세 개가 깜박이면 준비됐어요'**
  String get shelter_prepareBody;

  /// No description provided for @shelter_prepareCharge.
  ///
  /// In ko, this message translates to:
  /// **'배터리가 없으면 USB-C로 충전하면서 해도 돼요'**
  String get shelter_prepareCharge;

  /// No description provided for @shelter_prepareDone.
  ///
  /// In ko, this message translates to:
  /// **'불이 깜박여요'**
  String get shelter_prepareDone;

  /// No description provided for @shelter_searchTitle.
  ///
  /// In ko, this message translates to:
  /// **'가까이 있는 Lopi 쉼터를\n찾고 있어요'**
  String get shelter_searchTitle;

  /// No description provided for @shelter_searchGiveUp.
  ///
  /// In ko, this message translates to:
  /// **'찾지 못했어요'**
  String get shelter_searchGiveUp;

  /// No description provided for @shelter_notFoundTitle.
  ///
  /// In ko, this message translates to:
  /// **'Lopi 쉼터가\n보이지 않아요'**
  String get shelter_notFoundTitle;

  /// No description provided for @shelter_notFoundLights.
  ///
  /// In ko, this message translates to:
  /// **'초록 불이 깜박이나요'**
  String get shelter_notFoundLights;

  /// No description provided for @shelter_notFoundBluetooth.
  ///
  /// In ko, this message translates to:
  /// **'휴대폰 블루투스가 켜져 있나요'**
  String get shelter_notFoundBluetooth;

  /// No description provided for @shelter_notFoundNear.
  ///
  /// In ko, this message translates to:
  /// **'허브와 1m 안에 있나요'**
  String get shelter_notFoundNear;

  /// No description provided for @shelter_searchAgain.
  ///
  /// In ko, this message translates to:
  /// **'다시 찾기'**
  String get shelter_searchAgain;

  /// No description provided for @shelter_foundTitle.
  ///
  /// In ko, this message translates to:
  /// **'가까이 있는 쉼터를 찾았어요'**
  String get shelter_foundTitle;

  /// No description provided for @shelter_connect.
  ///
  /// In ko, this message translates to:
  /// **'연결'**
  String get shelter_connect;

  /// No description provided for @shelter_errorTaken.
  ///
  /// In ko, this message translates to:
  /// **'다른 계정에 등록된 쉼터예요. 그 계정에서 연결을 끊은 뒤 다시 시도해 주세요'**
  String get shelter_errorTaken;

  /// No description provided for @shelter_errorConnect.
  ///
  /// In ko, this message translates to:
  /// **'쉼터를 연결하지 못했어요. 인터넷과 쉼터를 확인하고 다시 시도해 주세요'**
  String get shelter_errorConnect;

  /// No description provided for @shelter_wifiTitle.
  ///
  /// In ko, this message translates to:
  /// **'집 와이파이에 연결해요'**
  String get shelter_wifiTitle;

  /// No description provided for @shelter_wifiBody.
  ///
  /// In ko, this message translates to:
  /// **'휴대폰이 없을 때도 기록이 올라가요'**
  String get shelter_wifiBody;

  /// No description provided for @shelter_wifiUnsupported.
  ///
  /// In ko, this message translates to:
  /// **'연결 안 돼요'**
  String get shelter_wifiUnsupported;

  /// No description provided for @shelter_wifi5GHz.
  ///
  /// In ko, this message translates to:
  /// **'5GHz 와이파이에는 연결되지 않아요'**
  String get shelter_wifi5GHz;

  /// No description provided for @shelter_wifiNone.
  ///
  /// In ko, this message translates to:
  /// **'쉼터가 와이파이를 찾지 못했어요'**
  String get shelter_wifiNone;

  /// No description provided for @shelter_wifiPasswordTitle.
  ///
  /// In ko, this message translates to:
  /// **'{network} 비밀번호'**
  String shelter_wifiPasswordTitle(String network);

  /// No description provided for @shelter_wifiPasswordHint.
  ///
  /// In ko, this message translates to:
  /// **'와이파이 비밀번호'**
  String get shelter_wifiPasswordHint;

  /// No description provided for @shelter_wifiPasswordPrivacy.
  ///
  /// In ko, this message translates to:
  /// **'비밀번호는 쉼터에만 전해요. 앱이나 서버에 저장하지 않아요'**
  String get shelter_wifiPasswordPrivacy;

  /// No description provided for @shelter_errorWifiPassword.
  ///
  /// In ko, this message translates to:
  /// **'비밀번호를 확인해 주세요'**
  String get shelter_errorWifiPassword;

  /// No description provided for @shelter_errorWifi.
  ///
  /// In ko, this message translates to:
  /// **'와이파이에 연결하지 못했어요. 다시 시도해 주세요'**
  String get shelter_errorWifi;

  /// No description provided for @shelter_installTitle.
  ///
  /// In ko, this message translates to:
  /// **'새장 천장에 걸어 주세요'**
  String get shelter_installTitle;

  /// No description provided for @shelter_installScrew.
  ///
  /// In ko, this message translates to:
  /// **'허브 고정 나사를 단단히 조였어요'**
  String get shelter_installScrew;

  /// No description provided for @shelter_installWire.
  ///
  /// In ko, this message translates to:
  /// **'와이어 길이를 맞췄어요'**
  String get shelter_installWire;

  /// No description provided for @shelter_installOpening.
  ///
  /// In ko, this message translates to:
  /// **'입구가 열린 쪽(띠 0°)으로 돌려 두었어요'**
  String get shelter_installOpening;

  /// No description provided for @shelter_installDone.
  ///
  /// In ko, this message translates to:
  /// **'다 했어요'**
  String get shelter_installDone;

  /// No description provided for @shelter_zeroTitle.
  ///
  /// In ko, this message translates to:
  /// **'쉼터를 비워 두고\n잠시 기다려 주세요'**
  String get shelter_zeroTitle;

  /// No description provided for @shelter_zeroBody.
  ///
  /// In ko, this message translates to:
  /// **'빈 쉼터 무게를 0으로 맞춰요'**
  String get shelter_zeroBody;

  /// No description provided for @shelter_zeroNotEmptyTitle.
  ///
  /// In ko, this message translates to:
  /// **'쉼터 안에\n무언가 있어요'**
  String get shelter_zeroNotEmptyTitle;

  /// No description provided for @shelter_zeroNotEmptyBody.
  ///
  /// In ko, this message translates to:
  /// **'새와 장난감을 꺼내고 다시 맞춰 주세요'**
  String get shelter_zeroNotEmptyBody;

  /// No description provided for @shelter_zeroFailedTitle.
  ///
  /// In ko, this message translates to:
  /// **'영점을 맞추지 못했어요'**
  String get shelter_zeroFailedTitle;

  /// No description provided for @shelter_zeroFailedBody.
  ///
  /// In ko, this message translates to:
  /// **'쉼터가 흔들리지 않는지, 가까이 있는지 확인해 주세요'**
  String get shelter_zeroFailedBody;

  /// No description provided for @shelter_zeroRetry.
  ///
  /// In ko, this message translates to:
  /// **'다시 맞추기'**
  String get shelter_zeroRetry;

  /// No description provided for @shelter_zeroDoneTitle.
  ///
  /// In ko, this message translates to:
  /// **'영점을 맞췄어요'**
  String get shelter_zeroDoneTitle;

  /// No description provided for @shelter_next.
  ///
  /// In ko, this message translates to:
  /// **'다음'**
  String get shelter_next;

  /// No description provided for @shelter_birdsTitle.
  ///
  /// In ko, this message translates to:
  /// **'이 쉼터에 들어갈\n새를 골라 주세요'**
  String get shelter_birdsTitle;

  /// No description provided for @shelter_birdWeight.
  ///
  /// In ko, this message translates to:
  /// **'최근 {weight}g'**
  String shelter_birdWeight(String weight);

  /// No description provided for @shelter_birdNoWeight.
  ///
  /// In ko, this message translates to:
  /// **'아직 체중 기록이 없어요'**
  String get shelter_birdNoWeight;

  /// No description provided for @shelter_birdsHint.
  ///
  /// In ko, this message translates to:
  /// **'여러 마리면 최근 체중으로 구분해요. 헷갈리면 물어볼게요'**
  String get shelter_birdsHint;

  /// No description provided for @shelter_birdsDone.
  ///
  /// In ko, this message translates to:
  /// **'완료'**
  String get shelter_birdsDone;

  /// No description provided for @shelter_errorBirds.
  ///
  /// In ko, this message translates to:
  /// **'저장하지 못했어요. 다시 시도해 주세요'**
  String get shelter_errorBirds;

  /// No description provided for @shelter_doneTitle.
  ///
  /// In ko, this message translates to:
  /// **'이제 들어가 쉬기만 하면\n체중이 기록돼요'**
  String get shelter_doneTitle;

  /// No description provided for @shelter_doneBody.
  ///
  /// In ko, this message translates to:
  /// **'처음 며칠은 손으로 잰 체중과 비교해 보세요'**
  String get shelter_doneBody;

  /// No description provided for @shelter_toRecords.
  ///
  /// In ko, this message translates to:
  /// **'기록 탭으로'**
  String get shelter_toRecords;

  /// No description provided for @shelter_hintIntro.
  ///
  /// In ko, this message translates to:
  /// **'쉼터에 앉으면 체중이 자동으로 기록돼요'**
  String get shelter_hintIntro;

  /// No description provided for @shelter_hintMeasured.
  ///
  /// In ko, this message translates to:
  /// **'{time} · Lopi 쉼터가 {weight}g을 쟀어요'**
  String shelter_hintMeasured(String time, String weight);

  /// No description provided for @shelter_hintNotYet.
  ///
  /// In ko, this message translates to:
  /// **'오늘은 아직 Lopi 쉼터에 들어가지 않았어요'**
  String get shelter_hintNotYet;

  /// No description provided for @shelter_myDevices.
  ///
  /// In ko, this message translates to:
  /// **'내 기기'**
  String get shelter_myDevices;

  /// No description provided for @shelter_addDevice.
  ///
  /// In ko, this message translates to:
  /// **'Lopi 쉼터 연결'**
  String get shelter_addDevice;

  /// No description provided for @shelter_setupUnfinished.
  ///
  /// In ko, this message translates to:
  /// **'설정을 마치지 않았어요'**
  String get shelter_setupUnfinished;

  /// No description provided for @shelter_virtualTitle.
  ///
  /// In ko, this message translates to:
  /// **'가상 쉼터 시험'**
  String get shelter_virtualTitle;

  /// No description provided for @shelter_virtualBody.
  ///
  /// In ko, this message translates to:
  /// **'실제 기기가 아니에요. 보낸 체중은 이 새의 기록에 그대로 남아요'**
  String get shelter_virtualBody;

  /// No description provided for @shelter_virtualSit.
  ///
  /// In ko, this message translates to:
  /// **'새가 들어갔다고 하기'**
  String get shelter_virtualSit;

  /// No description provided for @shelter_virtualSaved.
  ///
  /// In ko, this message translates to:
  /// **'체중이 기록됐어요'**
  String get shelter_virtualSaved;

  /// No description provided for @shelter_virtualWaiting.
  ///
  /// In ko, this message translates to:
  /// **'받았지만 어느 새인지 정하지 못했어요'**
  String get shelter_virtualWaiting;

  /// No description provided for @shelter_virtualIgnored.
  ///
  /// In ko, this message translates to:
  /// **'쓸 수 없는 값이라 저장하지 않았어요'**
  String get shelter_virtualIgnored;

  /// No description provided for @shelter_virtualQueued.
  ///
  /// In ko, this message translates to:
  /// **'보내지 못했어요. 다음에 다시 보내요'**
  String get shelter_virtualQueued;

  /// No description provided for @shelter_notRegistered.
  ///
  /// In ko, this message translates to:
  /// **'이 기기의 연결이 끊겼어요. 다시 연결해 주세요'**
  String get shelter_notRegistered;

  /// No description provided for @terms_consentTitle.
  ///
  /// In ko, this message translates to:
  /// **'서비스 이용에 동의해 주세요'**
  String get terms_consentTitle;

  /// No description provided for @terms_agreeAndContinue.
  ///
  /// In ko, this message translates to:
  /// **'동의하고 계속하기'**
  String get terms_agreeAndContinue;

  /// No description provided for @nickname_title.
  ///
  /// In ko, this message translates to:
  /// **'친구에게 보일\n이름을 정해 주세요'**
  String get nickname_title;

  /// No description provided for @nickname_note.
  ///
  /// In ko, this message translates to:
  /// **'나중에 바꿀 수 있어요'**
  String get nickname_note;

  /// No description provided for @shelterAsk_title.
  ///
  /// In ko, this message translates to:
  /// **'Lopi 쉼터가 있나요?'**
  String get shelterAsk_title;

  /// No description provided for @shelterAsk_body.
  ///
  /// In ko, this message translates to:
  /// **'새장에 걸어 두면 들어갈 때마다\n체중을 자동으로 기록해 드려요'**
  String get shelterAsk_body;

  /// No description provided for @shelterAsk_yes.
  ///
  /// In ko, this message translates to:
  /// **'있어요 · 지금 연결하기'**
  String get shelterAsk_yes;

  /// No description provided for @shelterAsk_later.
  ///
  /// In ko, this message translates to:
  /// **'나중에 할게요'**
  String get shelterAsk_later;

  /// No description provided for @reminderPrompt_title.
  ///
  /// In ko, this message translates to:
  /// **'내일도 잊지 않게 알려 드릴까요?'**
  String get reminderPrompt_title;

  /// No description provided for @reminderPrompt_denied.
  ///
  /// In ko, this message translates to:
  /// **'시간을 저장했어요. 알림을 받으려면 휴대폰 설정에서 알림을 켜 주세요'**
  String get reminderPrompt_denied;

  /// No description provided for @profile_streak.
  ///
  /// In ko, this message translates to:
  /// **'연속 {current}일 · 최고 {best}일'**
  String profile_streak(int current, int best);

  /// No description provided for @profile_birds.
  ///
  /// In ko, this message translates to:
  /// **'나의 새'**
  String get profile_birds;

  /// No description provided for @profile_addBird.
  ///
  /// In ko, this message translates to:
  /// **'새 추가'**
  String get profile_addBird;

  /// No description provided for @profile_birdsLoadFailed.
  ///
  /// In ko, this message translates to:
  /// **'새를 불러오지 못했어요'**
  String get profile_birdsLoadFailed;

  /// No description provided for @profile_accountLoadFailed.
  ///
  /// In ko, this message translates to:
  /// **'내 정보를 불러오지 못했어요'**
  String get profile_accountLoadFailed;

  /// No description provided for @profile_noNickname.
  ///
  /// In ko, this message translates to:
  /// **'이름을 정해 주세요'**
  String get profile_noNickname;

  /// No description provided for @birdAge_days.
  ///
  /// In ko, this message translates to:
  /// **'생후 {days}일'**
  String birdAge_days(int days);

  /// No description provided for @birdAge_underMonth.
  ///
  /// In ko, this message translates to:
  /// **'1개월 미만'**
  String get birdAge_underMonth;

  /// No description provided for @birdAge_months.
  ///
  /// In ko, this message translates to:
  /// **'{months}개월'**
  String birdAge_months(int months);

  /// No description provided for @birdAge_years.
  ///
  /// In ko, this message translates to:
  /// **'{years}살'**
  String birdAge_years(int years);

  /// No description provided for @birdAge_yearsUpTo.
  ///
  /// In ko, this message translates to:
  /// **'{years}살 이하'**
  String birdAge_yearsUpTo(int years);

  /// No description provided for @birdAge_yearsBetween.
  ///
  /// In ko, this message translates to:
  /// **'{from}~{to}살'**
  String birdAge_yearsBetween(int from, int to);

  /// No description provided for @birdAge_yearsOrMore.
  ///
  /// In ko, this message translates to:
  /// **'{years}살 이상'**
  String birdAge_yearsOrMore(int years);

  /// No description provided for @profileEdit_title.
  ///
  /// In ko, this message translates to:
  /// **'프로필 수정'**
  String get profileEdit_title;

  /// No description provided for @profileEdit_photo.
  ///
  /// In ko, this message translates to:
  /// **'사진'**
  String get profileEdit_photo;

  /// No description provided for @profileEdit_changePhoto.
  ///
  /// In ko, this message translates to:
  /// **'사진 바꾸기'**
  String get profileEdit_changePhoto;

  /// No description provided for @profileEdit_photoNote.
  ///
  /// In ko, this message translates to:
  /// **'사진은 이 휴대폰에만 저장돼요'**
  String get profileEdit_photoNote;

  /// No description provided for @profileEdit_photoFailed.
  ///
  /// In ko, this message translates to:
  /// **'사진을 저장하지 못했어요'**
  String get profileEdit_photoFailed;

  /// No description provided for @profileEdit_name.
  ///
  /// In ko, this message translates to:
  /// **'이름'**
  String get profileEdit_name;

  /// No description provided for @profileEdit_saved.
  ///
  /// In ko, this message translates to:
  /// **'저장했어요'**
  String get profileEdit_saved;

  /// No description provided for @settings_title.
  ///
  /// In ko, this message translates to:
  /// **'설정'**
  String get settings_title;

  /// No description provided for @settings_groupAccount.
  ///
  /// In ko, this message translates to:
  /// **'계정'**
  String get settings_groupAccount;

  /// No description provided for @settings_groupNotifications.
  ///
  /// In ko, this message translates to:
  /// **'알림'**
  String get settings_groupNotifications;

  /// No description provided for @settings_groupRecords.
  ///
  /// In ko, this message translates to:
  /// **'기록'**
  String get settings_groupRecords;

  /// No description provided for @settings_groupApp.
  ///
  /// In ko, this message translates to:
  /// **'앱'**
  String get settings_groupApp;

  /// No description provided for @settings_groupHelp.
  ///
  /// In ko, this message translates to:
  /// **'도움'**
  String get settings_groupHelp;

  /// No description provided for @settings_groupLegal.
  ///
  /// In ko, this message translates to:
  /// **'약관'**
  String get settings_groupLegal;

  /// No description provided for @settings_language.
  ///
  /// In ko, this message translates to:
  /// **'언어'**
  String get settings_language;

  /// No description provided for @settings_languageDevice.
  ///
  /// In ko, this message translates to:
  /// **'기기 설정 따르기'**
  String get settings_languageDevice;

  /// No description provided for @settings_contact.
  ///
  /// In ko, this message translates to:
  /// **'문의하기'**
  String get settings_contact;

  /// No description provided for @settings_contactCopied.
  ///
  /// In ko, this message translates to:
  /// **'메일 앱을 열 수 없어 주소를 복사했어요\n{email}'**
  String settings_contactCopied(String email);

  /// No description provided for @settings_version.
  ///
  /// In ko, this message translates to:
  /// **'버전'**
  String get settings_version;

  /// No description provided for @logout_title.
  ///
  /// In ko, this message translates to:
  /// **'로그아웃할까요?'**
  String get logout_title;

  /// No description provided for @logout_message.
  ///
  /// In ko, this message translates to:
  /// **'다시 로그인하면 기록을 그대로 불러와요.'**
  String get logout_message;

  /// No description provided for @logout_unsent.
  ///
  /// In ko, this message translates to:
  /// **'아직 보내지 못한 기록이 {count}개 있어요. 이 휴대폰에 두었다가 이 계정으로 다시 로그인하면 보내요. 그 전에 앱을 지우면 사라져요.'**
  String logout_unsent(int count);

  /// No description provided for @logout_noWayBack.
  ///
  /// In ko, this message translates to:
  /// **'지금 로그아웃하면 이 앱에서 다시 로그인할 방법이 없어요. 먼저 ‘연결된 계정’에서 Apple이나 Google을 연결해 주세요.'**
  String get logout_noWayBack;

  /// No description provided for @linkedAccounts_title.
  ///
  /// In ko, this message translates to:
  /// **'연결된 계정'**
  String get linkedAccounts_title;

  /// No description provided for @linkedAccounts_email.
  ///
  /// In ko, this message translates to:
  /// **'이메일'**
  String get linkedAccounts_email;

  /// No description provided for @linkedAccounts_linked.
  ///
  /// In ko, this message translates to:
  /// **'연결됨'**
  String get linkedAccounts_linked;

  /// No description provided for @linkedAccounts_link.
  ///
  /// In ko, this message translates to:
  /// **'연결'**
  String get linkedAccounts_link;

  /// No description provided for @linkedAccounts_unlink.
  ///
  /// In ko, this message translates to:
  /// **'연결 끊기'**
  String get linkedAccounts_unlink;

  /// No description provided for @linkedAccounts_lastMethod.
  ///
  /// In ko, this message translates to:
  /// **'로그인 방법이 하나뿐이면 연결을 끊을 수 없어요'**
  String get linkedAccounts_lastMethod;

  /// No description provided for @linkedAccounts_none.
  ///
  /// In ko, this message translates to:
  /// **'지금은 이 앱에서 다시 로그인할 방법이 없어요. Apple이나 Google을 연결해 두세요.'**
  String get linkedAccounts_none;

  /// No description provided for @linkedAccounts_linkDone.
  ///
  /// In ko, this message translates to:
  /// **'{provider} 계정을 연결했어요'**
  String linkedAccounts_linkDone(String provider);

  /// No description provided for @linkedAccounts_unlinkTitle.
  ///
  /// In ko, this message translates to:
  /// **'{provider} 연결을 끊을까요?'**
  String linkedAccounts_unlinkTitle(String provider);

  /// No description provided for @linkedAccounts_unlinkMessage.
  ///
  /// In ko, this message translates to:
  /// **'이 {provider} 계정으로는 더 로그인할 수 없어요. 기록은 그대로 남아요.'**
  String linkedAccounts_unlinkMessage(String provider);

  /// No description provided for @linkedAccounts_unlinkDone.
  ///
  /// In ko, this message translates to:
  /// **'{provider} 연결을 끊었어요'**
  String linkedAccounts_unlinkDone(String provider);

  /// No description provided for @linkedAccounts_otherUser.
  ///
  /// In ko, this message translates to:
  /// **'다른 사용자가 이미 연결한 {provider} 계정이에요'**
  String linkedAccounts_otherUser(String provider);

  /// No description provided for @faq_weightQ.
  ///
  /// In ko, this message translates to:
  /// **'체중은 어디서 기록해요?'**
  String get faq_weightQ;

  /// No description provided for @faq_weightA.
  ///
  /// In ko, this message translates to:
  /// **'기록 탭의 ‘체중 기록하기’ 버튼을 누르면 바로 입력할 수 있어요. 상단에서 기록할 새를 바꿀 수 있어요.'**
  String get faq_weightA;

  /// No description provided for @faq_photoLimitQ.
  ///
  /// In ko, this message translates to:
  /// **'사진 확인은 한 달에 몇 번 쓸 수 있어요?'**
  String get faq_photoLimitQ;

  /// No description provided for @faq_photoLimitA.
  ///
  /// In ko, this message translates to:
  /// **'사진 확인은 월 10번까지 쓸 수 있어요. 매달 1일에 횟수가 다시 채워져요.'**
  String get faq_photoLimitA;

  /// No description provided for @faq_answerQ.
  ///
  /// In ko, this message translates to:
  /// **'앵박사의 답은 얼마나 정확해요?'**
  String get faq_answerQ;

  /// No description provided for @faq_answerA.
  ///
  /// In ko, this message translates to:
  /// **'앵박사의 답은 참고용이고 진단을 대신하지 않아요. 새의 건강이 걱정되면 꼭 수의사와 상담해 주세요.'**
  String get faq_answerA;

  /// No description provided for @faq_editQ.
  ///
  /// In ko, this message translates to:
  /// **'기록을 고치거나 지우려면?'**
  String get faq_editQ;

  /// No description provided for @faq_editA.
  ///
  /// In ko, this message translates to:
  /// **'기록 탭의 ‘캘린더’에서 날짜를 누르고 아래 시트를 위로 올린 뒤, 체중·사료·메모 오른쪽의 ‘···’에서 수정하거나 지울 수 있어요. 캘린더는 그 새의 오늘 체중을 재면 열려요. 지운 기록은 되돌릴 수 없어요.'**
  String get faq_editA;

  /// No description provided for @faq_exportQ.
  ///
  /// In ko, this message translates to:
  /// **'기록을 파일로 받을 수 있어요?'**
  String get faq_exportQ;

  /// No description provided for @faq_exportA.
  ///
  /// In ko, this message translates to:
  /// **'설정의 ‘기록 내보내기’에서 엑셀이나 CSV 파일로 받을 수 있어요. 병원에 보여 줄 최근 30일 요약은 기록 탭의 ‘캘린더’에 있는 ‘병원 방문 요약’에서 링크로 보낼 수 있어요.'**
  String get faq_exportA;

  /// No description provided for @faq_deleteBirdQ.
  ///
  /// In ko, this message translates to:
  /// **'새를 삭제하면 기록은 어떻게 돼요?'**
  String get faq_deleteBirdQ;

  /// No description provided for @faq_deleteBirdA.
  ///
  /// In ko, this message translates to:
  /// **'해당 새의 체중·사료·사진 기록이 모두 함께 삭제되며, 삭제 후에는 되돌릴 수 없어요.'**
  String get faq_deleteBirdA;

  /// No description provided for @faq_deleteAccountQ.
  ///
  /// In ko, this message translates to:
  /// **'탈퇴하면 기록은 어떻게 돼요?'**
  String get faq_deleteAccountQ;

  /// No description provided for @faq_deleteAccountA.
  ///
  /// In ko, this message translates to:
  /// **'내 정보와 새의 모든 기록이 서버와 이 휴대폰에서 지워지고 되돌릴 수 없어요. 설정 맨 아래 ‘회원 탈퇴’에서 할 수 있어요.'**
  String get faq_deleteAccountA;

  /// No description provided for @deleteAccount_heading.
  ///
  /// In ko, this message translates to:
  /// **'탈퇴하면 지워지는 것'**
  String get deleteAccount_heading;

  /// No description provided for @deleteAccount_records.
  ///
  /// In ko, this message translates to:
  /// **'{birds, plural, =0{모든 기록} other{새 {birds}마리와 모든 기록}}'**
  String deleteAccount_records(int birds);

  /// No description provided for @deleteAccount_recordsDetail.
  ///
  /// In ko, this message translates to:
  /// **'체중 · 사료 · 메모 · 사진'**
  String get deleteAccount_recordsDetail;

  /// No description provided for @deleteAccount_chats.
  ///
  /// In ko, this message translates to:
  /// **'앵박사 대화 기록'**
  String get deleteAccount_chats;

  /// No description provided for @deleteAccount_chatsDetail.
  ///
  /// In ko, this message translates to:
  /// **'저장된 상담 전체'**
  String get deleteAccount_chatsDetail;

  /// No description provided for @deleteAccount_streak.
  ///
  /// In ko, this message translates to:
  /// **'연속 기록'**
  String get deleteAccount_streak;

  /// No description provided for @deleteAccount_streakDetail.
  ///
  /// In ko, this message translates to:
  /// **'최고 {best}일'**
  String deleteAccount_streakDetail(int best);

  /// No description provided for @deleteAccount_account.
  ///
  /// In ko, this message translates to:
  /// **'내 정보와 설정'**
  String get deleteAccount_account;

  /// No description provided for @deleteAccount_accountDetail.
  ///
  /// In ko, this message translates to:
  /// **'로그인 · 동의 · 알림'**
  String get deleteAccount_accountDetail;

  /// No description provided for @deleteAccount_shelter.
  ///
  /// In ko, this message translates to:
  /// **'쉼터 연결'**
  String get deleteAccount_shelter;

  /// No description provided for @deleteAccount_shelterDetail.
  ///
  /// In ko, this message translates to:
  /// **'{count}대'**
  String deleteAccount_shelterDetail(int count);

  /// No description provided for @deleteAccount_note.
  ///
  /// In ko, this message translates to:
  /// **'서버와 이 휴대폰에서 모두 지워져요. 아직 보내지 못한 기록도 함께 사라지고, 병원에 공유한 링크도 더는 열리지 않아요.'**
  String get deleteAccount_note;

  /// No description provided for @deleteAccount_confirm.
  ///
  /// In ko, this message translates to:
  /// **'모두 지워지고 되돌릴 수 없다는 걸 확인했어요'**
  String get deleteAccount_confirm;

  /// No description provided for @deleteAccount_action.
  ///
  /// In ko, this message translates to:
  /// **'탈퇴하기'**
  String get deleteAccount_action;

  /// No description provided for @deleteAccount_done.
  ///
  /// In ko, this message translates to:
  /// **'탈퇴했어요'**
  String get deleteAccount_done;

  /// No description provided for @deleteAccount_failed.
  ///
  /// In ko, this message translates to:
  /// **'탈퇴하지 못했어요. 연결을 확인하고 다시 시도해 주세요'**
  String get deleteAccount_failed;

  /// No description provided for @visitSummary_period.
  ///
  /// In ko, this message translates to:
  /// **'최근 30일 · {date} 기준'**
  String visitSummary_period(String date);

  /// No description provided for @visitSummary_weightTitle.
  ///
  /// In ko, this message translates to:
  /// **'최근 30일 체중'**
  String get visitSummary_weightTitle;

  /// No description provided for @visitSummary_weightRange.
  ///
  /// In ko, this message translates to:
  /// **'최저 {low}g · 최고 {high}g'**
  String visitSummary_weightRange(String low, String high);

  /// No description provided for @visitSummary_weightChange.
  ///
  /// In ko, this message translates to:
  /// **'{date}보다 {diff}g'**
  String visitSummary_weightChange(String date, String diff);

  /// No description provided for @visitSummary_weightDays.
  ///
  /// In ko, this message translates to:
  /// **'{count}일 기록했어요'**
  String visitSummary_weightDays(int count);

  /// No description provided for @visitSummary_dailyRule.
  ///
  /// In ko, this message translates to:
  /// **'하루에 여러 번 잰 날은 직접 잰 마지막 값이에요. 링크에는 잰 값이 모두 보여요.'**
  String get visitSummary_dailyRule;

  /// No description provided for @visitSummary_weightNone.
  ///
  /// In ko, this message translates to:
  /// **'최근 30일 동안 잰 체중이 없어요'**
  String get visitSummary_weightNone;

  /// No description provided for @visitSummary_photosTitle.
  ///
  /// In ko, this message translates to:
  /// **'사진에서 보이는 점'**
  String get visitSummary_photosTitle;

  /// No description provided for @visitSummary_photosNote.
  ///
  /// In ko, this message translates to:
  /// **'사진은 링크에 들어가지 않아요. 진료받을 때 앱에서 보여 주세요.'**
  String get visitSummary_photosNote;

  /// No description provided for @visitSummary_photosNone.
  ///
  /// In ko, this message translates to:
  /// **'최근 30일 동안 확인한 사진이 없어요'**
  String get visitSummary_photosNone;

  /// No description provided for @visitSummary_memosTitle.
  ///
  /// In ko, this message translates to:
  /// **'최근 메모'**
  String get visitSummary_memosTitle;

  /// No description provided for @visitSummary_memosCount.
  ///
  /// In ko, this message translates to:
  /// **'총 {count}건'**
  String visitSummary_memosCount(int count);

  /// No description provided for @visitSummary_memosNone.
  ///
  /// In ko, this message translates to:
  /// **'최근 30일 동안 남긴 메모가 없어요'**
  String get visitSummary_memosNone;

  /// No description provided for @visitSummary_mood.
  ///
  /// In ko, this message translates to:
  /// **'기운: {mood}'**
  String visitSummary_mood(String mood);

  /// No description provided for @visitSummary_unsent.
  ///
  /// In ko, this message translates to:
  /// **'아직 전송하지 못한 기록 {count}건이 빠져 있어요. 인터넷에 연결되면 링크에도 보여요.'**
  String visitSummary_unsent(int count);

  /// No description provided for @visitSummary_loadFailed.
  ///
  /// In ko, this message translates to:
  /// **'방문 요약을 불러오지 못했어요'**
  String get visitSummary_loadFailed;

  /// No description provided for @visitSummary_shareNotice.
  ///
  /// In ko, this message translates to:
  /// **'링크를 받은 사람은 누구나 7일 동안 새의 이름·종·나이·성별, 날짜별 체중, 사진 확인 결과, 메모를 볼 수 있어요. 메모는 적은 그대로 보이고 보호자 정보는 넣지 않아요. 보낸 링크는 취소할 수 없어요.'**
  String get visitSummary_shareNotice;

  /// No description provided for @visitSummary_shareText.
  ///
  /// In ko, this message translates to:
  /// **'{name} 병원 방문 요약 · 7일 동안 열려요'**
  String visitSummary_shareText(String name);

  /// No description provided for @export_title.
  ///
  /// In ko, this message translates to:
  /// **'기록 내보내기'**
  String get export_title;

  /// No description provided for @export_birds.
  ///
  /// In ko, this message translates to:
  /// **'새 (여러 마리 선택 가능)'**
  String get export_birds;

  /// No description provided for @export_period.
  ///
  /// In ko, this message translates to:
  /// **'기간'**
  String get export_period;

  /// No description provided for @export_periodAll.
  ///
  /// In ko, this message translates to:
  /// **'전체'**
  String get export_periodAll;

  /// No description provided for @export_period30.
  ///
  /// In ko, this message translates to:
  /// **'최근 30일'**
  String get export_period30;

  /// No description provided for @export_periodCustom.
  ///
  /// In ko, this message translates to:
  /// **'직접 고르기'**
  String get export_periodCustom;

  /// No description provided for @export_start.
  ///
  /// In ko, this message translates to:
  /// **'첫날'**
  String get export_start;

  /// No description provided for @export_end.
  ///
  /// In ko, this message translates to:
  /// **'마지막 날'**
  String get export_end;

  /// No description provided for @export_items.
  ///
  /// In ko, this message translates to:
  /// **'포함 항목'**
  String get export_items;

  /// No description provided for @export_photo.
  ///
  /// In ko, this message translates to:
  /// **'사진 확인 결과'**
  String get export_photo;

  /// No description provided for @export_format.
  ///
  /// In ko, this message translates to:
  /// **'파일 형식'**
  String get export_format;

  /// No description provided for @export_xlsx.
  ///
  /// In ko, this message translates to:
  /// **'엑셀(.xlsx)'**
  String get export_xlsx;

  /// No description provided for @export_rowNote.
  ///
  /// In ko, this message translates to:
  /// **'새 한 마리의 하루가 한 줄이에요. 체중을 여러 번 잰 날은 직접 잰 마지막 값이 들어가요.'**
  String get export_rowNote;

  /// No description provided for @export_create.
  ///
  /// In ko, this message translates to:
  /// **'파일 만들기'**
  String get export_create;

  /// No description provided for @export_creating.
  ///
  /// In ko, this message translates to:
  /// **'파일을 만들고 있어요'**
  String get export_creating;

  /// No description provided for @export_created.
  ///
  /// In ko, this message translates to:
  /// **'{format, select, xlsx{엑셀} other{CSV}} 파일을 만들었어요 · 공유 창으로 이동해요'**
  String export_created(String format);

  /// No description provided for @export_none.
  ///
  /// In ko, this message translates to:
  /// **'고른 조건에 맞는 기록이 없어요. 기간이나 항목을 바꿔 보세요.'**
  String get export_none;

  /// No description provided for @export_tooMany.
  ///
  /// In ko, this message translates to:
  /// **'기록이 너무 많아요. 새나 기간을 나눠서 만들어 주세요.'**
  String get export_tooMany;

  /// No description provided for @export_unsentTitle.
  ///
  /// In ko, this message translates to:
  /// **'아직 전송하지 못한 기록이 있어요'**
  String get export_unsentTitle;

  /// No description provided for @export_unsentMessage.
  ///
  /// In ko, this message translates to:
  /// **'기록 {count}건이 파일에 반영되지 않아요. 인터넷에 연결되면 저절로 전송돼요.'**
  String export_unsentMessage(int count);

  /// No description provided for @export_unsentConfirm.
  ///
  /// In ko, this message translates to:
  /// **'그래도 만들기'**
  String get export_unsentConfirm;

  /// No description provided for @shelter_hintAsk.
  ///
  /// In ko, this message translates to:
  /// **'쉼터에 오른 새가 누구였나요? · {what}'**
  String shelter_hintAsk(String what);

  /// No description provided for @shelter_hintBattery.
  ///
  /// In ko, this message translates to:
  /// **'Lopi 쉼터 배터리 {percent}% · 충전해 주세요'**
  String shelter_hintBattery(int percent);

  /// No description provided for @shelter_hintDisconnected.
  ///
  /// In ko, this message translates to:
  /// **'Lopi 쉼터와 연결이 끊겼어요'**
  String get shelter_hintDisconnected;

  /// No description provided for @shelter_today.
  ///
  /// In ko, this message translates to:
  /// **'오늘'**
  String get shelter_today;

  /// No description provided for @shelter_askTitle.
  ///
  /// In ko, this message translates to:
  /// **'쉼터에 오른 새가 누구였나요?'**
  String get shelter_askTitle;

  /// No description provided for @shelter_askCount.
  ///
  /// In ko, this message translates to:
  /// **'{date} · {count}번 쟀어요'**
  String shelter_askCount(String date, int count);

  /// No description provided for @shelter_askPick.
  ///
  /// In ko, this message translates to:
  /// **'여러 마리가 섞였으면 한 새의 것만 골라 나누어 답해 주세요'**
  String get shelter_askPick;

  /// No description provided for @shelter_usualWeight.
  ///
  /// In ko, this message translates to:
  /// **'평소 {weight}g'**
  String shelter_usualWeight(String weight);

  /// No description provided for @shelter_noRecentWeight.
  ///
  /// In ko, this message translates to:
  /// **'최근 체중 없음'**
  String get shelter_noRecentWeight;

  /// No description provided for @shelter_askNone.
  ///
  /// In ko, this message translates to:
  /// **'이 중에 없어요'**
  String get shelter_askNone;

  /// No description provided for @shelter_askNoneBody.
  ///
  /// In ko, this message translates to:
  /// **'이번 측정에서 뺄게요'**
  String get shelter_askNoneBody;

  /// No description provided for @shelter_answered.
  ///
  /// In ko, this message translates to:
  /// **'{name} 기록에 넣었어요'**
  String shelter_answered(String name);

  /// No description provided for @shelter_moved.
  ///
  /// In ko, this message translates to:
  /// **'{name} 기록으로 옮겼어요'**
  String shelter_moved(String name);

  /// No description provided for @shelter_restored.
  ///
  /// In ko, this message translates to:
  /// **'이 측정을 다시 넣었어요'**
  String get shelter_restored;

  /// No description provided for @shelter_restoredAsk.
  ///
  /// In ko, this message translates to:
  /// **'다시 넣었어요. 어느 새였는지 골라 주세요'**
  String get shelter_restoredAsk;

  /// No description provided for @shelter_alreadyChanged.
  ///
  /// In ko, this message translates to:
  /// **'다른 곳에서 이미 정리한 측정이에요'**
  String get shelter_alreadyChanged;

  /// No description provided for @shelter_move.
  ///
  /// In ko, this message translates to:
  /// **'다른 새로 옮기기'**
  String get shelter_move;

  /// No description provided for @shelter_moveTitle.
  ///
  /// In ko, this message translates to:
  /// **'누구의 측정이었나요?'**
  String get shelter_moveTitle;

  /// No description provided for @shelter_restore.
  ///
  /// In ko, this message translates to:
  /// **'다시 넣기'**
  String get shelter_restore;

  /// No description provided for @shelter_todayTitle.
  ///
  /// In ko, this message translates to:
  /// **'오늘 쉼터 측정 · {name}'**
  String shelter_todayTitle(String name);

  /// No description provided for @shelter_mainShelter.
  ///
  /// In ko, this message translates to:
  /// **'대표 · {time} 가장 먼저 잰 안정 값'**
  String shelter_mainShelter(String time);

  /// No description provided for @shelter_mainManual.
  ///
  /// In ko, this message translates to:
  /// **'대표 · 직접 잰 값'**
  String get shelter_mainManual;

  /// No description provided for @shelter_todayWeight.
  ///
  /// In ko, this message translates to:
  /// **'오늘 체중'**
  String get shelter_todayWeight;

  /// No description provided for @shelter_excludedLabel.
  ///
  /// In ko, this message translates to:
  /// **'뺀 측정'**
  String get shelter_excludedLabel;

  /// No description provided for @shelter_noneOfBirds.
  ///
  /// In ko, this message translates to:
  /// **'어느 새도 아님'**
  String get shelter_noneOfBirds;

  /// No description provided for @shelter_weighAgain.
  ///
  /// In ko, this message translates to:
  /// **'손으로 다시 재기'**
  String get shelter_weighAgain;

  /// No description provided for @shelter_openDay.
  ///
  /// In ko, this message translates to:
  /// **'이날 기록 전체 보기'**
  String get shelter_openDay;

  /// No description provided for @shelter_readings.
  ///
  /// In ko, this message translates to:
  /// **'쉼터 측정'**
  String get shelter_readings;

  /// No description provided for @shelter_readingsWaiting.
  ///
  /// In ko, this message translates to:
  /// **'물어볼 측정 {count}건'**
  String shelter_readingsWaiting(int count);

  /// No description provided for @shelter_readingsEmpty.
  ///
  /// In ko, this message translates to:
  /// **'최근 30일 동안 잰 값이 없어요'**
  String get shelter_readingsEmpty;

  /// No description provided for @shelter_readingsFailed.
  ///
  /// In ko, this message translates to:
  /// **'쉼터 측정을 불러오지 못했어요'**
  String get shelter_readingsFailed;

  /// No description provided for @shelter_connected.
  ///
  /// In ko, this message translates to:
  /// **'연결됨'**
  String get shelter_connected;

  /// No description provided for @shelter_disconnected.
  ///
  /// In ko, this message translates to:
  /// **'연결 끊김'**
  String get shelter_disconnected;

  /// No description provided for @shelter_battery.
  ///
  /// In ko, this message translates to:
  /// **'배터리 {percent}%'**
  String shelter_battery(int percent);

  /// No description provided for @shelter_todayCount.
  ///
  /// In ko, this message translates to:
  /// **'오늘 {count}번 측정'**
  String shelter_todayCount(int count);

  /// No description provided for @shelter_lastSeen.
  ///
  /// In ko, this message translates to:
  /// **'마지막 연락 {time}'**
  String shelter_lastSeen(String time);

  /// No description provided for @shelter_chargeSoon.
  ///
  /// In ko, this message translates to:
  /// **'배터리가 부족해요. USB-C로 충전해 주세요'**
  String get shelter_chargeSoon;

  /// No description provided for @shelter_reconnectHelp.
  ///
  /// In ko, this message translates to:
  /// **'허브의 전원과 배터리, 집 인터넷을 확인해 주세요. 쉼터가 가진 측정은 다시 연결되면 들어와요'**
  String get shelter_reconnectHelp;

  /// No description provided for @shelter_whichBirds.
  ///
  /// In ko, this message translates to:
  /// **'어느 새가 쓰나요'**
  String get shelter_whichBirds;

  /// No description provided for @shelter_zeroAgain.
  ///
  /// In ko, this message translates to:
  /// **'영점 다시 맞추기'**
  String get shelter_zeroAgain;

  /// No description provided for @shelter_alerts.
  ///
  /// In ko, this message translates to:
  /// **'쉼터 알림'**
  String get shelter_alerts;

  /// No description provided for @shelter_alertsBody.
  ///
  /// In ko, this message translates to:
  /// **'누구인지 물어볼 때와 배터리가 부족할 때 알려요'**
  String get shelter_alertsBody;

  /// No description provided for @shelter_unlink.
  ///
  /// In ko, this message translates to:
  /// **'연결 해제'**
  String get shelter_unlink;

  /// No description provided for @shelter_unlinkTitle.
  ///
  /// In ko, this message translates to:
  /// **'쉼터 연결을 끊을까요?'**
  String get shelter_unlinkTitle;

  /// No description provided for @shelter_unlinkBody.
  ///
  /// In ko, this message translates to:
  /// **'지금까지의 체중 기록은 그대로 남아요.'**
  String get shelter_unlinkBody;

  /// No description provided for @shelter_unlinkWaiting.
  ///
  /// In ko, this message translates to:
  /// **'누구인지 아직 고르지 않은 측정 {count}개는 기록에 들어가지 않아요.'**
  String shelter_unlinkWaiting(int count);

  /// No description provided for @shelter_unlinkAction.
  ///
  /// In ko, this message translates to:
  /// **'끊기'**
  String get shelter_unlinkAction;

  /// No description provided for @shelter_unlinked.
  ///
  /// In ko, this message translates to:
  /// **'쉼터 연결을 끊었어요'**
  String get shelter_unlinked;

  /// No description provided for @shelter_changeFailed.
  ///
  /// In ko, this message translates to:
  /// **'바꾸지 못했어요. 인터넷 연결을 확인하고 다시 시도해 주세요'**
  String get shelter_changeFailed;

  /// No description provided for @shelter_carryTitle.
  ///
  /// In ko, this message translates to:
  /// **'들고 나가도 괜찮나요?'**
  String get shelter_carryTitle;

  /// No description provided for @shelter_carryBody.
  ///
  /// In ko, this message translates to:
  /// **'입구를 닫고 그대로 들고 나가도 돼요. 이동하는 동안에는 무게가 흔들려 기록되지 않을 수 있어요. 다시 걸어 두면 영점을 맞춰 주세요.'**
  String get shelter_carryBody;

  /// No description provided for @shelter_info.
  ///
  /// In ko, this message translates to:
  /// **'기기 정보'**
  String get shelter_info;

  /// No description provided for @shelter_infoSerial.
  ///
  /// In ko, this message translates to:
  /// **'일련번호'**
  String get shelter_infoSerial;

  /// No description provided for @shelter_infoFirmware.
  ///
  /// In ko, this message translates to:
  /// **'펌웨어'**
  String get shelter_infoFirmware;

  /// No description provided for @shelter_infoUnknown.
  ///
  /// In ko, this message translates to:
  /// **'아직 몰라요'**
  String get shelter_infoUnknown;

  /// No description provided for @shelter_virtualBattery.
  ///
  /// In ko, this message translates to:
  /// **'배터리 바꾸고 상태 보내기'**
  String get shelter_virtualBattery;

  /// No description provided for @shelter_virtualSent.
  ///
  /// In ko, this message translates to:
  /// **'상태를 보냈어요'**
  String get shelter_virtualSent;

  /// No description provided for @shelter_virtualNotSent.
  ///
  /// In ko, this message translates to:
  /// **'상태를 보내지 못했어요'**
  String get shelter_virtualNotSent;

  /// No description provided for @hospital_title.
  ///
  /// In ko, this message translates to:
  /// **'조류 진료 병원'**
  String get hospital_title;

  /// No description provided for @hospital_nearMe.
  ///
  /// In ko, this message translates to:
  /// **'내 주변'**
  String get hospital_nearMe;

  /// No description provided for @hospital_regionAll.
  ///
  /// In ko, this message translates to:
  /// **'전국'**
  String get hospital_regionAll;

  /// No description provided for @hospital_region.
  ///
  /// In ko, this message translates to:
  /// **'{region, select, seoul{서울} gyeonggi{경기} incheon{인천} gangwon{강원} chungbuk{충북} chungnam{충남} daejeon{대전} sejong{세종} jeonbuk{전북} jeonnam{전남} gwangju{광주} gyeongbuk{경북} gyeongnam{경남} daegu{대구} ulsan{울산} busan{부산} jeju{제주} other{}}'**
  String hospital_region(String region);

  /// No description provided for @hospital_regionChip.
  ///
  /// In ko, this message translates to:
  /// **'지역: {region}'**
  String hospital_regionChip(String region);

  /// No description provided for @hospital_regionTitle.
  ///
  /// In ko, this message translates to:
  /// **'어느 지역에서 찾을까요?'**
  String get hospital_regionTitle;

  /// No description provided for @hospital_regionCount.
  ///
  /// In ko, this message translates to:
  /// **'{region} {count}'**
  String hospital_regionCount(String region, String count);

  /// No description provided for @hospital_sortDistance.
  ///
  /// In ko, this message translates to:
  /// **'가까운 순 · {count}곳'**
  String hospital_sortDistance(int count);

  /// No description provided for @hospital_sortName.
  ///
  /// In ko, this message translates to:
  /// **'이름순 · {count}곳'**
  String hospital_sortName(int count);

  /// No description provided for @hospital_locationTitle.
  ///
  /// In ko, this message translates to:
  /// **'가까운 병원부터 볼까요?'**
  String get hospital_locationTitle;

  /// No description provided for @hospital_locationReason.
  ///
  /// In ko, this message translates to:
  /// **'내 위치에서 병원까지의 거리를 계산할 때만 써요. 위치는 저장하거나 서버로 보내지 않아요.'**
  String get hospital_locationReason;

  /// No description provided for @hospital_locationUse.
  ///
  /// In ko, this message translates to:
  /// **'내 위치로 찾기'**
  String get hospital_locationUse;

  /// No description provided for @hospital_locating.
  ///
  /// In ko, this message translates to:
  /// **'내 위치를 찾고 있어요…'**
  String get hospital_locating;

  /// No description provided for @hospital_locationDenied.
  ///
  /// In ko, this message translates to:
  /// **'위치 없이도 지역을 고르면 찾을 수 있어요'**
  String get hospital_locationDenied;

  /// No description provided for @hospital_locationBlocked.
  ///
  /// In ko, this message translates to:
  /// **'위치 권한이 꺼져 있어요. 지역을 골라 찾거나 휴대폰 설정에서 켜 주세요'**
  String get hospital_locationBlocked;

  /// No description provided for @hospital_locationOff.
  ///
  /// In ko, this message translates to:
  /// **'휴대폰의 위치 기능이 꺼져 있어요. 지역을 골라 찾거나 위치를 켜 주세요'**
  String get hospital_locationOff;

  /// No description provided for @hospital_locationNotFound.
  ///
  /// In ko, this message translates to:
  /// **'내 위치를 찾지 못했어요. 지역을 골라 찾아 주세요'**
  String get hospital_locationNotFound;

  /// No description provided for @hospital_openSettings.
  ///
  /// In ko, this message translates to:
  /// **'설정 열기'**
  String get hospital_openSettings;

  /// No description provided for @hospital_nearbyEmptyTitle.
  ///
  /// In ko, this message translates to:
  /// **'50km 안에서 찾은 병원이 없어요'**
  String get hospital_nearbyEmptyTitle;

  /// No description provided for @hospital_nearbyEmptyBody.
  ///
  /// In ko, this message translates to:
  /// **'위치가 확인된 병원 가운데 가까운 곳이 없어요.'**
  String get hospital_nearbyEmptyBody;

  /// No description provided for @hospital_nearRegions.
  ///
  /// In ko, this message translates to:
  /// **'가까운 지역이지만 정확한 위치를 몰라요'**
  String get hospital_nearRegions;

  /// No description provided for @hospital_unlocated.
  ///
  /// In ko, this message translates to:
  /// **'정확한 위치를 모르는 병원이 다른 지역에 {count}곳 더 있어요. 지역을 골라 확인해 보세요.'**
  String hospital_unlocated(int count);

  /// No description provided for @hospital_regionEmpty.
  ///
  /// In ko, this message translates to:
  /// **'이 지역에서 아는 조류 진료 병원이 없어요'**
  String get hospital_regionEmpty;

  /// No description provided for @hospital_listEmpty.
  ///
  /// In ko, this message translates to:
  /// **'아직 등록된 병원이 없어요'**
  String get hospital_listEmpty;

  /// No description provided for @hospital_loadFailed.
  ///
  /// In ko, this message translates to:
  /// **'병원 목록을 불러오지 못했어요'**
  String get hospital_loadFailed;

  /// No description provided for @hospital_refreshFailed.
  ///
  /// In ko, this message translates to:
  /// **'새로 불러오지 못했어요. 잠시 뒤 다시 시도해 주세요'**
  String get hospital_refreshFailed;

  /// No description provided for @hospital_distanceMeters.
  ///
  /// In ko, this message translates to:
  /// **'{value}m'**
  String hospital_distanceMeters(String value);

  /// No description provided for @hospital_distanceKm.
  ///
  /// In ko, this message translates to:
  /// **'{value}km'**
  String hospital_distanceKm(String value);

  /// No description provided for @hospital_distanceAbout.
  ///
  /// In ko, this message translates to:
  /// **'약 {distance}'**
  String hospital_distanceAbout(String distance);

  /// No description provided for @hospital_distanceUnder.
  ///
  /// In ko, this message translates to:
  /// **'1km 안쪽'**
  String get hospital_distanceUnder;

  /// No description provided for @hospital_distanceUnknown.
  ///
  /// In ko, this message translates to:
  /// **'거리 모름'**
  String get hospital_distanceUnknown;

  /// No description provided for @hospital_distanceNote.
  ///
  /// In ko, this message translates to:
  /// **'거리는 직선거리예요. 실제로 가는 길은 더 멀 수 있어요.'**
  String get hospital_distanceNote;

  /// No description provided for @hospital_open.
  ///
  /// In ko, this message translates to:
  /// **'진료 중'**
  String get hospital_open;

  /// No description provided for @hospital_onBreak.
  ///
  /// In ko, this message translates to:
  /// **'휴게 시간'**
  String get hospital_onBreak;

  /// No description provided for @hospital_closed.
  ///
  /// In ko, this message translates to:
  /// **'진료 종료'**
  String get hospital_closed;

  /// No description provided for @hospital_closedToday.
  ///
  /// In ko, this message translates to:
  /// **'오늘 휴진'**
  String get hospital_closedToday;

  /// No description provided for @hospital_hoursUnknown.
  ///
  /// In ko, this message translates to:
  /// **'시간 확인 필요'**
  String get hospital_hoursUnknown;

  /// No description provided for @hospital_opensAt.
  ///
  /// In ko, this message translates to:
  /// **'{time}부터'**
  String hospital_opensAt(String time);

  /// No description provided for @hospital_tomorrowAt.
  ///
  /// In ko, this message translates to:
  /// **'내일 {time}'**
  String hospital_tomorrowAt(String time);

  /// No description provided for @hospital_range.
  ///
  /// In ko, this message translates to:
  /// **'{start} – {end}'**
  String hospital_range(String start, String end);

  /// No description provided for @hospital_nextDay.
  ///
  /// In ko, this message translates to:
  /// **'다음 날 {time}'**
  String hospital_nextDay(String time);

  /// No description provided for @hospital_midnight.
  ///
  /// In ko, this message translates to:
  /// **'자정'**
  String get hospital_midnight;

  /// No description provided for @hospital_allDay.
  ///
  /// In ko, this message translates to:
  /// **'24시간'**
  String get hospital_allDay;

  /// No description provided for @hospital_breakRange.
  ///
  /// In ko, this message translates to:
  /// **'휴게 {range}'**
  String hospital_breakRange(String range);

  /// No description provided for @hospital_holiday.
  ///
  /// In ko, this message translates to:
  /// **'오늘은 공휴일이에요'**
  String get hospital_holiday;

  /// No description provided for @hospital_pending.
  ///
  /// In ko, this message translates to:
  /// **'확인 예정 · 전화 후 방문'**
  String get hospital_pending;

  /// No description provided for @hospital_pendingBody.
  ///
  /// In ko, this message translates to:
  /// **'공개된 자료를 옮긴 정보라 지금과 다를 수 있어요. 새를 진료하는지 전화로 확인한 뒤 방문해 주세요.'**
  String get hospital_pendingBody;

  /// No description provided for @hospital_confirmedOn.
  ///
  /// In ko, this message translates to:
  /// **'{date}에 병원에 확인했어요'**
  String hospital_confirmedOn(String date);

  /// No description provided for @hospital_nightUnknown.
  ///
  /// In ko, this message translates to:
  /// **'야간 조류 진료는 확인 안 됨'**
  String get hospital_nightUnknown;

  /// No description provided for @hospital_nightNo.
  ///
  /// In ko, this message translates to:
  /// **'밤에는 새를 진료하지 않아요'**
  String get hospital_nightNo;

  /// No description provided for @hospital_noPhone.
  ///
  /// In ko, this message translates to:
  /// **'전화번호 모름'**
  String get hospital_noPhone;

  /// No description provided for @hospital_noPhoneBody.
  ///
  /// In ko, this message translates to:
  /// **'아직 전화번호를 몰라요. 지도에서 병원을 찾아 전화해 본 뒤 방문해 주세요.'**
  String get hospital_noPhoneBody;

  /// No description provided for @hospital_phoneUnconfirmed.
  ///
  /// In ko, this message translates to:
  /// **'전화번호 확인 안 됨'**
  String get hospital_phoneUnconfirmed;

  /// No description provided for @hospital_phoneUnconfirmedBody.
  ///
  /// In ko, this message translates to:
  /// **'공공 자료의 번호라 다를 수 있어요'**
  String get hospital_phoneUnconfirmedBody;

  /// No description provided for @hospital_call.
  ///
  /// In ko, this message translates to:
  /// **'전화'**
  String get hospital_call;

  /// No description provided for @hospital_callAction.
  ///
  /// In ko, this message translates to:
  /// **'전화하기'**
  String get hospital_callAction;

  /// No description provided for @hospital_directions.
  ///
  /// In ko, this message translates to:
  /// **'길찾기'**
  String get hospital_directions;

  /// No description provided for @hospital_callFailed.
  ///
  /// In ko, this message translates to:
  /// **'전화 앱을 열 수 없어요. 번호는 {phone}이에요'**
  String hospital_callFailed(String phone);

  /// No description provided for @hospital_detailTitle.
  ///
  /// In ko, this message translates to:
  /// **'병원 정보'**
  String get hospital_detailTitle;

  /// No description provided for @hospital_detailMissing.
  ///
  /// In ko, this message translates to:
  /// **'지금은 볼 수 없는 병원이에요'**
  String get hospital_detailMissing;

  /// No description provided for @hospital_todayHours.
  ///
  /// In ko, this message translates to:
  /// **'오늘 진료 시간'**
  String get hospital_todayHours;

  /// No description provided for @hospital_hoursUnknownBody.
  ///
  /// In ko, this message translates to:
  /// **'진료 시간을 아직 몰라요. 가기 전에 전화로 물어봐 주세요.'**
  String get hospital_hoursUnknownBody;

  /// No description provided for @hospital_hoursHospitalOnly.
  ///
  /// In ko, this message translates to:
  /// **'병원 전체 시간이에요. 새를 보는 시간은 다를 수 있어요.'**
  String get hospital_hoursHospitalOnly;

  /// No description provided for @hospital_hoursBird.
  ///
  /// In ko, this message translates to:
  /// **'새를 진료하는 시간이에요'**
  String get hospital_hoursBird;

  /// No description provided for @hospital_address.
  ///
  /// In ko, this message translates to:
  /// **'주소'**
  String get hospital_address;

  /// No description provided for @hospital_addressUnknown.
  ///
  /// In ko, this message translates to:
  /// **'주소를 아직 몰라요'**
  String get hospital_addressUnknown;

  /// No description provided for @hospital_addressPartial.
  ///
  /// In ko, this message translates to:
  /// **'자세한 주소는 아직 몰라요'**
  String get hospital_addressPartial;

  /// No description provided for @hospital_copy.
  ///
  /// In ko, this message translates to:
  /// **'복사'**
  String get hospital_copy;

  /// No description provided for @hospital_copied.
  ///
  /// In ko, this message translates to:
  /// **'한국어 이름과 주소를 복사했어요'**
  String get hospital_copied;

  /// No description provided for @hospital_phone.
  ///
  /// In ko, this message translates to:
  /// **'전화번호'**
  String get hospital_phone;

  /// No description provided for @hospital_showDriver.
  ///
  /// In ko, this message translates to:
  /// **'기사님께 보여 주기'**
  String get hospital_showDriver;

  /// No description provided for @hospital_showDriverBody.
  ///
  /// In ko, this message translates to:
  /// **'한국어 이름과 주소예요. 택시 기사에게 이 화면을 보여 주세요.'**
  String get hospital_showDriverBody;

  /// No description provided for @hospital_visitSummary.
  ///
  /// In ko, this message translates to:
  /// **'병원 방문 요약 보여 주기'**
  String get hospital_visitSummary;

  /// No description provided for @hospital_mapTitle.
  ///
  /// In ko, this message translates to:
  /// **'어떤 지도로 길찾기를 열까요?'**
  String get hospital_mapTitle;

  /// No description provided for @hospital_mapKakao.
  ///
  /// In ko, this message translates to:
  /// **'카카오맵으로 열기'**
  String get hospital_mapKakao;

  /// No description provided for @hospital_mapNaver.
  ///
  /// In ko, this message translates to:
  /// **'네이버지도로 열기'**
  String get hospital_mapNaver;

  /// No description provided for @hospital_mapKakaoWeb.
  ///
  /// In ko, this message translates to:
  /// **'카카오맵 웹으로 열기'**
  String get hospital_mapKakaoWeb;

  /// No description provided for @hospital_mapNaverWeb.
  ///
  /// In ko, this message translates to:
  /// **'네이버지도 웹으로 열기'**
  String get hospital_mapNaverWeb;

  /// No description provided for @hospital_mapSearchNote.
  ///
  /// In ko, this message translates to:
  /// **'정확한 위치를 몰라 이름과 주소로 검색해요. 찾은 곳이 맞는지 확인해 주세요.'**
  String get hospital_mapSearchNote;

  /// No description provided for @hospital_mapFailed.
  ///
  /// In ko, this message translates to:
  /// **'지도를 열지 못했어요'**
  String get hospital_mapFailed;

  /// No description provided for @hospital_linkFailed.
  ///
  /// In ko, this message translates to:
  /// **'링크를 열지 못했어요'**
  String get hospital_linkFailed;

  /// No description provided for @hospital_report.
  ///
  /// In ko, this message translates to:
  /// **'틀린 정보 알리기'**
  String get hospital_report;

  /// No description provided for @hospital_reportTitle.
  ///
  /// In ko, this message translates to:
  /// **'무엇이 다른가요?'**
  String get hospital_reportTitle;

  /// No description provided for @hospital_reportPhone.
  ///
  /// In ko, this message translates to:
  /// **'전화번호'**
  String get hospital_reportPhone;

  /// No description provided for @hospital_reportHours.
  ///
  /// In ko, this message translates to:
  /// **'진료 시간'**
  String get hospital_reportHours;

  /// No description provided for @hospital_reportAddress.
  ///
  /// In ko, this message translates to:
  /// **'주소'**
  String get hospital_reportAddress;

  /// No description provided for @hospital_reportNoBirds.
  ///
  /// In ko, this message translates to:
  /// **'새를 진료하지 않아요'**
  String get hospital_reportNoBirds;

  /// No description provided for @hospital_reportClosed.
  ///
  /// In ko, this message translates to:
  /// **'문을 닫았거나 옮겼어요'**
  String get hospital_reportClosed;

  /// No description provided for @hospital_reportOther.
  ///
  /// In ko, this message translates to:
  /// **'기타'**
  String get hospital_reportOther;

  /// No description provided for @hospital_reportDetail.
  ///
  /// In ko, this message translates to:
  /// **'아는 내용을 적어 주세요 (선택)'**
  String get hospital_reportDetail;

  /// No description provided for @hospital_reportDetailRequired.
  ///
  /// In ko, this message translates to:
  /// **'무엇이 다른지 적어 주세요'**
  String get hospital_reportDetailRequired;

  /// No description provided for @hospital_reportNote.
  ///
  /// In ko, this message translates to:
  /// **'보낸 내용은 운영자가 병원에 확인한 뒤 고쳐요. 이름이나 연락처 같은 개인정보는 적지 말아 주세요.'**
  String get hospital_reportNote;

  /// No description provided for @hospital_reportSend.
  ///
  /// In ko, this message translates to:
  /// **'보내기'**
  String get hospital_reportSend;

  /// No description provided for @hospital_reportSent.
  ///
  /// In ko, this message translates to:
  /// **'알려 주셔서 고마워요. 확인한 뒤 고칠게요'**
  String get hospital_reportSent;

  /// No description provided for @hospital_reportLimit.
  ///
  /// In ko, this message translates to:
  /// **'오늘은 더 보낼 수 없어요. 내일 다시 알려 주세요'**
  String get hospital_reportLimit;

  /// No description provided for @hospital_reportFailed.
  ///
  /// In ko, this message translates to:
  /// **'보내지 못했어요. 잠시 뒤 다시 시도해 주세요'**
  String get hospital_reportFailed;

  /// No description provided for @hospital_sources.
  ///
  /// In ko, this message translates to:
  /// **'병원 정보 출처'**
  String get hospital_sources;

  /// No description provided for @hospital_sourceList.
  ///
  /// In ko, this message translates to:
  /// **'병원 목록'**
  String get hospital_sourceList;

  /// No description provided for @hospital_sourceCoordinates.
  ///
  /// In ko, this message translates to:
  /// **'위치'**
  String get hospital_sourceCoordinates;

  /// No description provided for @hospital_sourcePhone.
  ///
  /// In ko, this message translates to:
  /// **'전화번호'**
  String get hospital_sourcePhone;

  /// No description provided for @hospital_sourceModified.
  ///
  /// In ko, this message translates to:
  /// **'내용을 수정해 사용함'**
  String get hospital_sourceModified;

  /// No description provided for @birdProfile_more.
  ///
  /// In ko, this message translates to:
  /// **'새 관리 메뉴'**
  String get birdProfile_more;

  /// No description provided for @birdProfile_noBird.
  ///
  /// In ko, this message translates to:
  /// **'새를 찾을 수 없어요'**
  String get birdProfile_noBird;

  /// No description provided for @birdProfile_loadFailed.
  ///
  /// In ko, this message translates to:
  /// **'새 정보를 불러오지 못했어요'**
  String get birdProfile_loadFailed;

  /// No description provided for @birdProfile_genderUnknown.
  ///
  /// In ko, this message translates to:
  /// **'성별 모름'**
  String get birdProfile_genderUnknown;

  /// No description provided for @birdProfile_stage.
  ///
  /// In ko, this message translates to:
  /// **'{stage, select, adult{성체} post_growth{후속 성장기} rapid_growth{빠른 성장기} other{}}'**
  String birdProfile_stage(String stage);

  /// No description provided for @birdProfile_records.
  ///
  /// In ko, this message translates to:
  /// **'기록 · 건강'**
  String get birdProfile_records;

  /// No description provided for @birdProfile_weekChange.
  ///
  /// In ko, this message translates to:
  /// **'최근 7일 {change}g'**
  String birdProfile_weekChange(String change);

  /// No description provided for @birdProfile_weekSame.
  ///
  /// In ko, this message translates to:
  /// **'최근 7일 그대로예요'**
  String get birdProfile_weekSame;

  /// No description provided for @birdProfile_openRecords.
  ///
  /// In ko, this message translates to:
  /// **'기록에서 자세히 보기'**
  String get birdProfile_openRecords;

  /// No description provided for @birdProfile_monthDays.
  ///
  /// In ko, this message translates to:
  /// **'이번 달 {days}일 기록'**
  String birdProfile_monthDays(int days);

  /// No description provided for @birdProfile_photo.
  ///
  /// In ko, this message translates to:
  /// **'사진 확인'**
  String get birdProfile_photo;

  /// No description provided for @birdProfile_photoNone.
  ///
  /// In ko, this message translates to:
  /// **'아직 사진으로 확인한 적이 없어요'**
  String get birdProfile_photoNone;

  /// No description provided for @birdProfile_photoAll.
  ///
  /// In ko, this message translates to:
  /// **'지난 사진 결과 모두 보기'**
  String get birdProfile_photoAll;

  /// No description provided for @birdProfile_ask.
  ///
  /// In ko, this message translates to:
  /// **'{name}에 대해 앵박사에게 물어보기'**
  String birdProfile_ask(String name);

  /// No description provided for @birdProfile_foods.
  ///
  /// In ko, this message translates to:
  /// **'먹는 사료'**
  String get birdProfile_foods;

  /// No description provided for @birdProfile_foodsShared.
  ///
  /// In ko, this message translates to:
  /// **'등록한 사료는 모든 새가 함께 써요'**
  String get birdProfile_foodsShared;

  /// No description provided for @birdProfile_perGram.
  ///
  /// In ko, this message translates to:
  /// **'1g당 {nutrient} {amount}'**
  String birdProfile_perGram(String nutrient, String amount);

  /// No description provided for @birdProfile_nutrientLine.
  ///
  /// In ko, this message translates to:
  /// **'{nutrient} {label} · 1g당 {amount}'**
  String birdProfile_nutrientLine(String nutrient, String label, String amount);

  /// No description provided for @birdProfile_noNutrients.
  ///
  /// In ko, this message translates to:
  /// **'적어 둔 성분이 없어요'**
  String get birdProfile_noNutrients;

  /// No description provided for @birdProfile_info.
  ///
  /// In ko, this message translates to:
  /// **'기본 정보'**
  String get birdProfile_info;

  /// No description provided for @birdProfile_species.
  ///
  /// In ko, this message translates to:
  /// **'종'**
  String get birdProfile_species;

  /// No description provided for @birdProfile_gender.
  ///
  /// In ko, this message translates to:
  /// **'성별'**
  String get birdProfile_gender;

  /// No description provided for @birdProfile_edit.
  ///
  /// In ko, this message translates to:
  /// **'정보 수정'**
  String get birdProfile_edit;

  /// No description provided for @birdProfile_delete.
  ///
  /// In ko, this message translates to:
  /// **'새 삭제'**
  String get birdProfile_delete;

  /// No description provided for @foodDelete_title.
  ///
  /// In ko, this message translates to:
  /// **'{name} 삭제할까요?'**
  String foodDelete_title(String name);

  /// No description provided for @foodDelete_message.
  ///
  /// In ko, this message translates to:
  /// **'이 사료를 지워도 지난 기록은 남아 있어요.'**
  String get foodDelete_message;

  /// No description provided for @foodDelete_done.
  ///
  /// In ko, this message translates to:
  /// **'사료를 삭제했어요'**
  String get foodDelete_done;

  /// No description provided for @foodDelete_failed.
  ///
  /// In ko, this message translates to:
  /// **'사료를 삭제하지 못했어요. 다시 시도해 주세요'**
  String get foodDelete_failed;

  /// No description provided for @birdPhotos_title.
  ///
  /// In ko, this message translates to:
  /// **'지난 사진 결과'**
  String get birdPhotos_title;

  /// No description provided for @birdPhotos_retention.
  ///
  /// In ko, this message translates to:
  /// **'사진은 확인한 날부터 30일 동안 보관해요. 그 뒤에는 사진이 지워지고 결과만 남아요.'**
  String get birdPhotos_retention;

  /// No description provided for @birdPhotos_expired.
  ///
  /// In ko, this message translates to:
  /// **'보관 기간이 지나 결과만 남았어요'**
  String get birdPhotos_expired;

  /// No description provided for @birdPhotos_notStored.
  ///
  /// In ko, this message translates to:
  /// **'저장된 사진이 없어요'**
  String get birdPhotos_notStored;

  /// No description provided for @birdPhotos_imageFailed.
  ///
  /// In ko, this message translates to:
  /// **'사진을 불러오지 못했어요'**
  String get birdPhotos_imageFailed;

  /// No description provided for @birdPhotos_oldResult.
  ///
  /// In ko, this message translates to:
  /// **'예전 방식으로 확인한 결과라 날짜와 부위만 보여 드려요'**
  String get birdPhotos_oldResult;

  /// No description provided for @birdPhotos_listFailed.
  ///
  /// In ko, this message translates to:
  /// **'지난 결과를 불러오지 못했어요'**
  String get birdPhotos_listFailed;

  /// No description provided for @birdPhotos_ask.
  ///
  /// In ko, this message translates to:
  /// **'앵박사에게 묻기'**
  String get birdPhotos_ask;

  /// No description provided for @birdPhotos_deleteTitle.
  ///
  /// In ko, this message translates to:
  /// **'이 결과를 삭제할까요?'**
  String get birdPhotos_deleteTitle;

  /// No description provided for @birdPhotos_deleteMessage.
  ///
  /// In ko, this message translates to:
  /// **'사진과 확인 결과가 지워지고 되돌릴 수 없어요.'**
  String get birdPhotos_deleteMessage;

  /// No description provided for @birdPhotos_deleted.
  ///
  /// In ko, this message translates to:
  /// **'결과를 삭제했어요'**
  String get birdPhotos_deleted;

  /// No description provided for @birdPhotos_deleteFailed.
  ///
  /// In ko, this message translates to:
  /// **'결과를 삭제하지 못했어요. 다시 시도해 주세요'**
  String get birdPhotos_deleteFailed;

  /// No description provided for @birdEdit_name.
  ///
  /// In ko, this message translates to:
  /// **'이름'**
  String get birdEdit_name;

  /// No description provided for @birdEdit_unknown.
  ///
  /// In ko, this message translates to:
  /// **'모름'**
  String get birdEdit_unknown;

  /// No description provided for @birdEdit_stageNote.
  ///
  /// In ko, this message translates to:
  /// **'성장 단계는 생일로 자동 계산돼요'**
  String get birdEdit_stageNote;

  /// No description provided for @birdDelete_title.
  ///
  /// In ko, this message translates to:
  /// **'{name} 삭제할까요?'**
  String birdDelete_title(String name);

  /// No description provided for @birdDelete_message.
  ///
  /// In ko, this message translates to:
  /// **'체중, 사료 기록, 메모와 기운, 사진과 확인 결과가 모두 지워지고 되돌릴 수 없어요. 보낸 병원 방문 요약 링크도 열리지 않아요.'**
  String get birdDelete_message;

  /// No description provided for @birdDelete_streak.
  ///
  /// In ko, this message translates to:
  /// **'이 새만 기록한 날은 연속 기록에서 빠져요.'**
  String get birdDelete_streak;

  /// No description provided for @birdDelete_kept.
  ///
  /// In ko, this message translates to:
  /// **'등록한 사료와 앵박사와 나눈 대화는 남아요.'**
  String get birdDelete_kept;

  /// No description provided for @birdDelete_done.
  ///
  /// In ko, this message translates to:
  /// **'{name} 삭제했어요'**
  String birdDelete_done(String name);

  /// No description provided for @birdDelete_failed.
  ///
  /// In ko, this message translates to:
  /// **'삭제하지 못했어요. 인터넷 연결을 확인하고 다시 시도해 주세요'**
  String get birdDelete_failed;

  /// No description provided for @a11y_openBirdProfile.
  ///
  /// In ko, this message translates to:
  /// **'새 프로필 보기'**
  String get a11y_openBirdProfile;

  /// No description provided for @friend_section.
  ///
  /// In ko, this message translates to:
  /// **'친구'**
  String get friend_section;

  /// No description provided for @friend_count.
  ///
  /// In ko, this message translates to:
  /// **'친구 {count}명'**
  String friend_count(int count);

  /// No description provided for @friend_noName.
  ///
  /// In ko, this message translates to:
  /// **'이름 없는 보호자'**
  String get friend_noName;

  /// No description provided for @friend_loadFailed.
  ///
  /// In ko, this message translates to:
  /// **'친구를 불러오지 못했어요'**
  String get friend_loadFailed;

  /// No description provided for @friend_emptyTitle.
  ///
  /// In ko, this message translates to:
  /// **'같이 기록할 친구를 불러보세요'**
  String get friend_emptyTitle;

  /// No description provided for @friend_emptyBody.
  ///
  /// In ko, this message translates to:
  /// **'서로의 연속 기록을 응원하며 매일 꾸준히 기록해요'**
  String get friend_emptyBody;

  /// No description provided for @friend_invite.
  ///
  /// In ko, this message translates to:
  /// **'친구 초대하기'**
  String get friend_invite;

  /// No description provided for @friend_inviteText.
  ///
  /// In ko, this message translates to:
  /// **'Perch Care에서 같이 기록해요! 앱의 프로필 탭에서 ‘친구 추가’를 누르고 내 친구 코드 {code}를 입력해 주세요.'**
  String friend_inviteText(String code);

  /// No description provided for @friend_find.
  ///
  /// In ko, this message translates to:
  /// **'친구 코드로 찾기'**
  String get friend_find;

  /// No description provided for @friend_add.
  ///
  /// In ko, this message translates to:
  /// **'친구 추가'**
  String get friend_add;

  /// No description provided for @friend_myCode.
  ///
  /// In ko, this message translates to:
  /// **'친구 코드 {code}'**
  String friend_myCode(String code);

  /// No description provided for @friend_myCodeBar.
  ///
  /// In ko, this message translates to:
  /// **'내 친구 코드 · {code}'**
  String friend_myCodeBar(String code);

  /// No description provided for @friend_copy.
  ///
  /// In ko, this message translates to:
  /// **'복사'**
  String get friend_copy;

  /// No description provided for @friend_copyCode.
  ///
  /// In ko, this message translates to:
  /// **'친구 코드 복사'**
  String get friend_copyCode;

  /// No description provided for @friend_codeCopied.
  ///
  /// In ko, this message translates to:
  /// **'친구 코드를 복사했어요'**
  String get friend_codeCopied;

  /// No description provided for @friend_codeLoadFailed.
  ///
  /// In ko, this message translates to:
  /// **'친구 코드를 불러오지 못했어요'**
  String get friend_codeLoadFailed;

  /// No description provided for @friend_changeCode.
  ///
  /// In ko, this message translates to:
  /// **'내 코드 바꾸기'**
  String get friend_changeCode;

  /// No description provided for @friend_changeCodeTitle.
  ///
  /// In ko, this message translates to:
  /// **'친구 코드를 바꿀까요?'**
  String get friend_changeCodeTitle;

  /// No description provided for @friend_changeCodeBody.
  ///
  /// In ko, this message translates to:
  /// **'지금 코드로는 더 이상 나를 찾을 수 없어요. 이미 친구인 사람은 그대로예요.'**
  String get friend_changeCodeBody;

  /// No description provided for @friend_changeCodeConfirm.
  ///
  /// In ko, this message translates to:
  /// **'바꾸기'**
  String get friend_changeCodeConfirm;

  /// No description provided for @friend_codeChanged.
  ///
  /// In ko, this message translates to:
  /// **'새 친구 코드로 바꿨어요'**
  String get friend_codeChanged;

  /// No description provided for @friend_changeCodeLimit.
  ///
  /// In ko, this message translates to:
  /// **'오늘은 더 바꿀 수 없어요. 내일 다시 시도해 주세요'**
  String get friend_changeCodeLimit;

  /// No description provided for @friend_codeLabel.
  ///
  /// In ko, this message translates to:
  /// **'친구 코드'**
  String get friend_codeLabel;

  /// No description provided for @friend_codeHint.
  ///
  /// In ko, this message translates to:
  /// **'PERCH- 뒤 4자리(영문·숫자)를 입력해 주세요'**
  String get friend_codeHint;

  /// No description provided for @friend_clear.
  ///
  /// In ko, this message translates to:
  /// **'지우기'**
  String get friend_clear;

  /// No description provided for @friend_searchResult.
  ///
  /// In ko, this message translates to:
  /// **'검색 결과'**
  String get friend_searchResult;

  /// No description provided for @friend_notFound.
  ///
  /// In ko, this message translates to:
  /// **'이 코드로는 찾을 수 없어요. 코드를 다시 확인해 주세요'**
  String get friend_notFound;

  /// No description provided for @friend_searchLimit.
  ///
  /// In ko, this message translates to:
  /// **'너무 많이 찾아봤어요. 잠시 뒤에 다시 시도해 주세요'**
  String get friend_searchLimit;

  /// No description provided for @friend_searchFailed.
  ///
  /// In ko, this message translates to:
  /// **'찾지 못했어요. 연결을 확인하고 다시 시도해 주세요'**
  String get friend_searchFailed;

  /// No description provided for @friend_searchSelf.
  ///
  /// In ko, this message translates to:
  /// **'내 친구 코드예요'**
  String get friend_searchSelf;

  /// No description provided for @friend_searchAlready.
  ///
  /// In ko, this message translates to:
  /// **'이미 친구예요'**
  String get friend_searchAlready;

  /// No description provided for @friend_requested.
  ///
  /// In ko, this message translates to:
  /// **'요청 보냄'**
  String get friend_requested;

  /// No description provided for @friend_requestSent.
  ///
  /// In ko, this message translates to:
  /// **'{name}님에게 친구 요청을 보냈어요'**
  String friend_requestSent(String name);

  /// No description provided for @friend_requestReceived.
  ///
  /// In ko, this message translates to:
  /// **'{name}님이 친구 요청을 보냈어요'**
  String friend_requestReceived(String name);

  /// No description provided for @friend_requests.
  ///
  /// In ko, this message translates to:
  /// **'받은 친구 요청'**
  String get friend_requests;

  /// No description provided for @friend_accept.
  ///
  /// In ko, this message translates to:
  /// **'수락'**
  String get friend_accept;

  /// No description provided for @friend_decline.
  ///
  /// In ko, this message translates to:
  /// **'거절'**
  String get friend_decline;

  /// No description provided for @friend_accepted.
  ///
  /// In ko, this message translates to:
  /// **'{name}님과 친구가 됐어요'**
  String friend_accepted(String name);

  /// No description provided for @friend_declined.
  ///
  /// In ko, this message translates to:
  /// **'요청을 거절했어요'**
  String get friend_declined;

  /// No description provided for @friend_requestGone.
  ///
  /// In ko, this message translates to:
  /// **'이미 답했거나 사라진 요청이에요'**
  String get friend_requestGone;

  /// No description provided for @friend_limit.
  ///
  /// In ko, this message translates to:
  /// **'두 사람 중 한 명의 친구가 가득 찼어요'**
  String get friend_limit;

  /// No description provided for @friend_actionFailed.
  ///
  /// In ko, this message translates to:
  /// **'처리하지 못했어요. 다시 시도해 주세요'**
  String get friend_actionFailed;

  /// No description provided for @friend_block.
  ///
  /// In ko, this message translates to:
  /// **'차단'**
  String get friend_block;

  /// No description provided for @friend_blockTitle.
  ///
  /// In ko, this message translates to:
  /// **'{name}님을 차단할까요?'**
  String friend_blockTitle(String name);

  /// No description provided for @friend_blockBody.
  ///
  /// In ko, this message translates to:
  /// **'요청을 거절하고, 앞으로 서로 찾거나 요청할 수 없어요. 상대에게는 알리지 않아요.'**
  String get friend_blockBody;

  /// No description provided for @friend_blocked.
  ///
  /// In ko, this message translates to:
  /// **'차단했어요'**
  String get friend_blocked;

  /// No description provided for @friend_blockedCount.
  ///
  /// In ko, this message translates to:
  /// **'차단한 사람 {count}명'**
  String friend_blockedCount(int count);

  /// No description provided for @friend_blockedTitle.
  ///
  /// In ko, this message translates to:
  /// **'차단한 사람'**
  String get friend_blockedTitle;

  /// No description provided for @friend_unblock.
  ///
  /// In ko, this message translates to:
  /// **'차단 해제'**
  String get friend_unblock;

  /// No description provided for @friend_streak.
  ///
  /// In ko, this message translates to:
  /// **'연속 기록'**
  String get friend_streak;

  /// No description provided for @friend_days.
  ///
  /// In ko, this message translates to:
  /// **'{count}일'**
  String friend_days(int count);

  /// No description provided for @friend_state.
  ///
  /// In ko, this message translates to:
  /// **'상태'**
  String get friend_state;

  /// No description provided for @friend_stateStable.
  ///
  /// In ko, this message translates to:
  /// **'안정'**
  String get friend_stateStable;

  /// No description provided for @friend_stateChanged.
  ///
  /// In ko, this message translates to:
  /// **'변화 있음'**
  String get friend_stateChanged;

  /// No description provided for @friend_stateUnknown.
  ///
  /// In ko, this message translates to:
  /// **'아직 알 수 없어요'**
  String get friend_stateUnknown;

  /// No description provided for @friend_shareNotice.
  ///
  /// In ko, this message translates to:
  /// **'친구에게는 연속 기록, 오늘 기록했는지, 대략적인 상태만 공유돼요'**
  String get friend_shareNotice;

  /// No description provided for @friend_acceptNotice.
  ///
  /// In ko, this message translates to:
  /// **'수락하면 서로의 연속 기록, 오늘 기록했는지, 대략적인 상태가 보여요'**
  String get friend_acceptNotice;

  /// No description provided for @friend_gone.
  ///
  /// In ko, this message translates to:
  /// **'친구 목록에 없는 사람이에요'**
  String get friend_gone;

  /// No description provided for @faq_friendQ.
  ///
  /// In ko, this message translates to:
  /// **'친구에게 무엇이 보여요?'**
  String get faq_friendQ;

  /// No description provided for @faq_friendA.
  ///
  /// In ko, this message translates to:
  /// **'내 이름, 연속 기록 일수, 오늘 기록했는지, 대략적인 상태(안정·변화 있음)만 보여요. 새 이름, 체중 수치, 사진, 메모, 상담 내용은 보이지 않아요.'**
  String get faq_friendA;

  /// No description provided for @deleteAccount_friends.
  ///
  /// In ko, this message translates to:
  /// **'친구 {count}명과의 연결'**
  String deleteAccount_friends(int count);

  /// No description provided for @deleteAccount_friendsDetail.
  ///
  /// In ko, this message translates to:
  /// **'친구 코드 포함'**
  String get deleteAccount_friendsDetail;

  /// No description provided for @friend_countTogether.
  ///
  /// In ko, this message translates to:
  /// **'친구 {count}명 · 함께 기록 {together}명'**
  String friend_countTogether(int count, int together);

  /// No description provided for @friend_togetherStart.
  ///
  /// In ko, this message translates to:
  /// **'함께 연속 기록 시작하기'**
  String get friend_togetherStart;

  /// No description provided for @friend_togetherRule.
  ///
  /// In ko, this message translates to:
  /// **'둘 다 기록한 날만 함께 연속 기록이 쌓여요'**
  String get friend_togetherRule;

  /// No description provided for @friend_togetherAsked.
  ///
  /// In ko, this message translates to:
  /// **'{name}님에게 함께하기를 요청했어요'**
  String friend_togetherAsked(String name);

  /// No description provided for @friend_togetherWaiting.
  ///
  /// In ko, this message translates to:
  /// **'요청 보냄 · 수락 대기 중'**
  String get friend_togetherWaiting;

  /// No description provided for @friend_togetherReceived.
  ///
  /// In ko, this message translates to:
  /// **'{name}님이 함께 연속 기록을 하자고 해요'**
  String friend_togetherReceived(String name);

  /// No description provided for @friend_togetherReceivedShort.
  ///
  /// In ko, this message translates to:
  /// **'함께 연속 기록을 하자고 해요'**
  String get friend_togetherReceivedShort;

  /// No description provided for @friend_togetherStarted.
  ///
  /// In ko, this message translates to:
  /// **'{name}님과 함께 연속 기록을 시작했어요'**
  String friend_togetherStarted(String name);

  /// No description provided for @friend_togetherOn.
  ///
  /// In ko, this message translates to:
  /// **'함께 연속 기록 중'**
  String get friend_togetherOn;

  /// No description provided for @friend_togetherDay.
  ///
  /// In ko, this message translates to:
  /// **'함께 {count}일째'**
  String friend_togetherDay(int count);

  /// No description provided for @friend_togetherDays.
  ///
  /// In ko, this message translates to:
  /// **'함께 {count}일'**
  String friend_togetherDays(int count);

  /// No description provided for @friend_poke.
  ///
  /// In ko, this message translates to:
  /// **'콕 찌르기'**
  String get friend_poke;

  /// No description provided for @friend_cheer.
  ///
  /// In ko, this message translates to:
  /// **'응원'**
  String get friend_cheer;

  /// No description provided for @friend_poked.
  ///
  /// In ko, this message translates to:
  /// **'{name}님에게 콕! 보냈어요'**
  String friend_poked(String name);

  /// No description provided for @friend_cheered.
  ///
  /// In ko, this message translates to:
  /// **'응원을 보냈어요'**
  String get friend_cheered;

  /// No description provided for @friend_oncePerDay.
  ///
  /// In ko, this message translates to:
  /// **'콕 찌르기와 응원은 하루에 한 번씩 보낼 수 있어요'**
  String get friend_oncePerDay;

  /// No description provided for @friend_recordedToday.
  ///
  /// In ko, this message translates to:
  /// **'{name}님은 오늘 기록을 마쳤어요'**
  String friend_recordedToday(String name);

  /// No description provided for @friend_greeting.
  ///
  /// In ko, this message translates to:
  /// **'안부 보내기'**
  String get friend_greeting;

  /// No description provided for @friend_greetingText.
  ///
  /// In ko, this message translates to:
  /// **'요즘 어떻게 지내요? 새도 잘 지내는지 궁금해서 연락했어요.'**
  String get friend_greetingText;

  /// No description provided for @friend_more.
  ///
  /// In ko, this message translates to:
  /// **'더보기'**
  String get friend_more;

  /// No description provided for @friend_unfriend.
  ///
  /// In ko, this message translates to:
  /// **'친구 끊기'**
  String get friend_unfriend;

  /// No description provided for @friend_unfriendTitle.
  ///
  /// In ko, this message translates to:
  /// **'{name}님과 친구를 끊을까요?'**
  String friend_unfriendTitle(String name);

  /// No description provided for @friend_unfriendBody.
  ///
  /// In ko, this message translates to:
  /// **'서로의 연속 기록이 더 이상 보이지 않아요.'**
  String get friend_unfriendBody;

  /// No description provided for @friend_unfriendBodyTogether.
  ///
  /// In ko, this message translates to:
  /// **'서로의 연속 기록이 더 이상 보이지 않고, 함께 연속 기록도 끝나요.'**
  String get friend_unfriendBodyTogether;

  /// No description provided for @friend_unfriendConfirm.
  ///
  /// In ko, this message translates to:
  /// **'끊기'**
  String get friend_unfriendConfirm;

  /// No description provided for @friend_unfriended.
  ///
  /// In ko, this message translates to:
  /// **'친구를 끊었어요'**
  String get friend_unfriended;

  /// No description provided for @friend_blockFriendBody.
  ///
  /// In ko, this message translates to:
  /// **'친구가 끊기고, 앞으로 서로 찾거나 요청할 수 없어요. 상대에게는 알리지 않아요.'**
  String get friend_blockFriendBody;

  /// No description provided for @streak_togetherFriends.
  ///
  /// In ko, this message translates to:
  /// **'함께하는 친구 {count}명'**
  String streak_togetherFriends(int count);

  /// No description provided for @deleteAccount_friendsTogether.
  ///
  /// In ko, this message translates to:
  /// **'함께 연속 기록 포함'**
  String get deleteAccount_friendsTogether;

  /// No description provided for @emergency_button.
  ///
  /// In ko, this message translates to:
  /// **'위급해요'**
  String get emergency_button;

  /// No description provided for @emergency_title.
  ///
  /// In ko, this message translates to:
  /// **'위급한 증상인가요?'**
  String get emergency_title;

  /// No description provided for @emergency_body.
  ///
  /// In ko, this message translates to:
  /// **'새가 위급해 보이면 앵박사의 답을 기다리지 말고 바로 조류 병원에 전화해 주세요.'**
  String get emergency_body;

  /// No description provided for @emergency_callBefore.
  ///
  /// In ko, this message translates to:
  /// **'문을 연 병원이라도 새를 보지 않을 수 있어요. 가기 전에 전화해서 지금 새를 볼 수 있는지 꼭 물어보세요.'**
  String get emergency_callBefore;

  /// No description provided for @hospital_emergency.
  ///
  /// In ko, this message translates to:
  /// **'응급 진료'**
  String get hospital_emergency;

  /// No description provided for @hospital_emergencyCount.
  ///
  /// In ko, this message translates to:
  /// **'야간 조류 진료가 확인된 곳만 · {count}곳'**
  String hospital_emergencyCount(int count);

  /// No description provided for @hospital_emergencyNoneTitle.
  ///
  /// In ko, this message translates to:
  /// **'밤에 새를 진료한다고 확인된 병원이 아직 없어요'**
  String get hospital_emergencyNoneTitle;

  /// No description provided for @hospital_emergencyNoneHereTitle.
  ///
  /// In ko, this message translates to:
  /// **'여기에는 밤에 새를 진료한다고 확인된 병원이 없어요'**
  String get hospital_emergencyNoneHereTitle;

  /// No description provided for @hospital_emergencyNoneBody.
  ///
  /// In ko, this message translates to:
  /// **'아래 병원에 먼저 전화해서 지금 새를 볼 수 있는지 물어보세요. 이름에 \'24시\'가 있어도 밤에 새를 보는지는 확인되지 않았어요.'**
  String get hospital_emergencyNoneBody;

  /// No description provided for @hospital_emergencyNoPhones.
  ///
  /// In ko, this message translates to:
  /// **'전화번호를 아는 병원도 아직 없어요. 전체 목록에서 지도로 찾아 전화해 보세요.'**
  String get hospital_emergencyNoPhones;

  /// No description provided for @hospital_emergencySeeConfirmed.
  ///
  /// In ko, this message translates to:
  /// **'확인된 {count}곳 전국에서 보기'**
  String hospital_emergencySeeConfirmed(int count);

  /// No description provided for @hospital_callFirstTitle.
  ///
  /// In ko, this message translates to:
  /// **'먼저 전화해 볼 병원 · {count}곳'**
  String hospital_callFirstTitle(int count);

  /// No description provided for @hospital_callFirstElsewhere.
  ///
  /// In ko, this message translates to:
  /// **'찾는 곳에는 전화번호를 아는 병원이 없어요. 다른 지역의 병원을 가까운 순으로 보여 드려요.'**
  String get hospital_callFirstElsewhere;

  /// No description provided for @hospital_showAll.
  ///
  /// In ko, this message translates to:
  /// **'전체 병원 목록 보기'**
  String get hospital_showAll;

  /// No description provided for @hospital_hospitalOpenOnly.
  ///
  /// In ko, this message translates to:
  /// **'병원은 진료 시간이에요 · 새를 보는지는 전화로 확인'**
  String get hospital_hospitalOpenOnly;

  /// No description provided for @hospital_nightConfirmedOn.
  ///
  /// In ko, this message translates to:
  /// **'야간 조류 진료 확인됨 · {date}'**
  String hospital_nightConfirmedOn(String date);

  /// No description provided for @hospital_nightOutdated.
  ///
  /// In ko, this message translates to:
  /// **'야간 조류 진료는 {date}에 확인해서 다시 확인이 필요해요'**
  String hospital_nightOutdated(String date);

  /// No description provided for @hospital_listFrom.
  ///
  /// In ko, this message translates to:
  /// **'{time}에 받은 목록'**
  String hospital_listFrom(String time);

  /// No description provided for @hospital_listRefreshing.
  ///
  /// In ko, this message translates to:
  /// **'{time}에 받은 목록 · 새로 받는 중'**
  String hospital_listRefreshing(String time);

  /// No description provided for @hospital_listOutdated.
  ///
  /// In ko, this message translates to:
  /// **'{time}에 받은 목록이에요. 새로 받지 못해서 전화번호나 시간이 바뀌었을 수 있어요.'**
  String hospital_listOutdated(String time);

  /// No description provided for @hospital_outdated.
  ///
  /// In ko, this message translates to:
  /// **'확인한 지 오래됐어요 · 전화로 확인하세요 ({date} 확인)'**
  String hospital_outdated(String date);

  /// No description provided for @hospital_outdatedBody.
  ///
  /// In ko, this message translates to:
  /// **'새 진료, 전화번호, 진료 시간이 그사이 바뀌었을 수 있어요. 새를 진료하는지 전화로 확인한 뒤 방문해 주세요.'**
  String get hospital_outdatedBody;

  /// No description provided for @hospital_hoursOutdated.
  ///
  /// In ko, this message translates to:
  /// **'전에 확인한 시간이라 바뀌었을 수 있어요'**
  String get hospital_hoursOutdated;

  /// No description provided for @hospital_phoneOutdated.
  ///
  /// In ko, this message translates to:
  /// **'전에 확인한 번호라 바뀌었을 수 있어요'**
  String get hospital_phoneOutdated;

  /// No description provided for @graph_periodLabel.
  ///
  /// In ko, this message translates to:
  /// **'그래프 기간'**
  String get graph_periodLabel;

  /// No description provided for @graph_week.
  ///
  /// In ko, this message translates to:
  /// **'주'**
  String get graph_week;

  /// No description provided for @graph_month.
  ///
  /// In ko, this message translates to:
  /// **'월'**
  String get graph_month;

  /// No description provided for @graph_all.
  ///
  /// In ko, this message translates to:
  /// **'전체'**
  String get graph_all;

  /// No description provided for @graph_dates.
  ///
  /// In ko, this message translates to:
  /// **'{start}~{end}'**
  String graph_dates(String start, String end);

  /// No description provided for @graph_datesSpoken.
  ///
  /// In ko, this message translates to:
  /// **'{start}부터 {end}까지'**
  String graph_datesSpoken(String start, String end);

  /// No description provided for @graph_recorded.
  ///
  /// In ko, this message translates to:
  /// **'{total}일 중 {days}일 기록'**
  String graph_recorded(int total, int days);

  /// No description provided for @graph_weightTotal.
  ///
  /// In ko, this message translates to:
  /// **'{name}의 체중 총 {count}일 기록 중'**
  String graph_weightTotal(String name, int count);

  /// No description provided for @graph_weightSpoken.
  ///
  /// In ko, this message translates to:
  /// **'체중 그래프, {dates}, {recorded}. 처음 {first}g, 마지막 {last}g, 가장 낮은 체중 {low}g, 가장 높은 체중 {high}g'**
  String graph_weightSpoken(
    String dates,
    String recorded,
    String first,
    String last,
    String low,
    String high,
  );

  /// No description provided for @graph_weightEmpty.
  ///
  /// In ko, this message translates to:
  /// **'이 기간에는 잰 체중이 없어요'**
  String get graph_weightEmpty;

  /// No description provided for @graph_foodAverage.
  ///
  /// In ko, this message translates to:
  /// **'먹은 양을 적은 {days}일의 하루 평균 {grams}g'**
  String graph_foodAverage(int days, String grams);

  /// No description provided for @graph_foodUnknown.
  ///
  /// In ko, this message translates to:
  /// **'먹은 양을 모르는 {days}일은 평균에서 뺐어요'**
  String graph_foodUnknown(int days);

  /// No description provided for @graph_foodOnlyUnknown.
  ///
  /// In ko, this message translates to:
  /// **'이 기간에는 준 양만 적혀 있어 먹은 양을 알 수 없어요'**
  String get graph_foodOnlyUnknown;

  /// No description provided for @graph_foodEmpty.
  ///
  /// In ko, this message translates to:
  /// **'이 기간에는 사료 기록이 없어요'**
  String get graph_foodEmpty;

  /// No description provided for @graph_foodLoading.
  ///
  /// In ko, this message translates to:
  /// **'사료 기록을 불러오는 중이에요'**
  String get graph_foodLoading;

  /// No description provided for @graph_foodFailed.
  ///
  /// In ko, this message translates to:
  /// **'사료 기록을 다 불러오지 못했어요'**
  String get graph_foodFailed;

  /// No description provided for @graph_foodSpoken.
  ///
  /// In ko, this message translates to:
  /// **'사료 그래프, {dates}. {summary}. 가장 적은 날 {low}g, 가장 많은 날 {high}g'**
  String graph_foodSpoken(
    String dates,
    String summary,
    String low,
    String high,
  );

  /// No description provided for @graph_foodSpokenShort.
  ///
  /// In ko, this message translates to:
  /// **'사료 그래프, {dates}. {summary}'**
  String graph_foodSpokenShort(String dates, String summary);

  /// No description provided for @graph_needForTrend.
  ///
  /// In ko, this message translates to:
  /// **'{count}번 더 기록하면 체중 흐름을 볼 수 있어요'**
  String graph_needForTrend(int count);

  /// No description provided for @graph_left.
  ///
  /// In ko, this message translates to:
  /// **'{count}번 남음 · 하루에 여러 번 재도 1번이에요'**
  String graph_left(int count);

  /// No description provided for @graph_reference.
  ///
  /// In ko, this message translates to:
  /// **'성체 참고 체중 {range}'**
  String graph_reference(String range);

  /// No description provided for @graph_referenceTitle.
  ///
  /// In ko, this message translates to:
  /// **'{breed} 참고 체중이란?'**
  String graph_referenceTitle(String breed);

  /// No description provided for @graph_thisBreed.
  ///
  /// In ko, this message translates to:
  /// **'이 품종'**
  String get graph_thisBreed;

  /// No description provided for @graph_referenceBody.
  ///
  /// In ko, this message translates to:
  /// **'같은 품종 성체에서 알맞다고 보는 체중 범위({range})예요. Perch Care의 품종 체중표에 있는 값이고, 수의사 검토는 아직 받지 않았어요. 성별이나 타고난 몸집에 따라 알맞은 체중이 다를 수 있으니 수의사 상담과 함께 참고해 주세요.'**
  String graph_referenceBody(String range);

  /// No description provided for @graph_referenceGrowing.
  ///
  /// In ko, this message translates to:
  /// **'자라는 새는 성체의 참고 체중과 비교하지 않아요'**
  String get graph_referenceGrowing;

  /// No description provided for @graph_referenceNone.
  ///
  /// In ko, this message translates to:
  /// **'품종을 모르거나 체중표에 없어서 참고 체중을 보여 드리지 않아요'**
  String get graph_referenceNone;

  /// No description provided for @graph_referenceReview.
  ///
  /// In ko, this message translates to:
  /// **'이 품종의 참고 체중은 확인하는 중이라 아직 보여 드리지 않아요'**
  String get graph_referenceReview;

  /// No description provided for @graph_referenceAge.
  ///
  /// In ko, this message translates to:
  /// **'생일이나 대략 나이를 등록하면 성체인 새의 참고 체중을 보여 드려요'**
  String get graph_referenceAge;

  /// No description provided for @accuracy_title.
  ///
  /// In ko, this message translates to:
  /// **'분석 정확도'**
  String get accuracy_title;

  /// No description provided for @accuracy_low.
  ///
  /// In ko, this message translates to:
  /// **'낮음'**
  String get accuracy_low;

  /// No description provided for @accuracy_medium.
  ///
  /// In ko, this message translates to:
  /// **'보통'**
  String get accuracy_medium;

  /// No description provided for @accuracy_high.
  ///
  /// In ko, this message translates to:
  /// **'높음'**
  String get accuracy_high;

  /// No description provided for @accuracy_veryHigh.
  ///
  /// In ko, this message translates to:
  /// **'매우 높음'**
  String get accuracy_veryHigh;

  /// No description provided for @accuracy_lowHint.
  ///
  /// In ko, this message translates to:
  /// **'며칠 더 체중을 기록하면 올라가요'**
  String get accuracy_lowHint;

  /// No description provided for @accuracy_mediumHint.
  ///
  /// In ko, this message translates to:
  /// **'체중을 이어서 기록하면 더 올라가요'**
  String get accuracy_mediumHint;

  /// No description provided for @accuracy_highHint.
  ///
  /// In ko, this message translates to:
  /// **'최근 체중 기록이 잘 쌓여 있어요'**
  String get accuracy_highHint;

  /// No description provided for @accuracy_veryHighHint.
  ///
  /// In ko, this message translates to:
  /// **'충분한 체중 기록으로 보고 있어요'**
  String get accuracy_veryHighHint;

  /// No description provided for @accuracy_meaning.
  ///
  /// In ko, this message translates to:
  /// **'기록이 얼마나 충분한지예요. 건강한 정도가 아니에요'**
  String get accuracy_meaning;

  /// No description provided for @accuracy_waiting.
  ///
  /// In ko, this message translates to:
  /// **'지금 기록이 서버에 전해지면 계산해서 보여 드려요'**
  String get accuracy_waiting;

  /// No description provided for @graph_weekly.
  ///
  /// In ko, this message translates to:
  /// **'선은 한 주마다 기록한 날의 평균이에요'**
  String get graph_weekly;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'ko', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ko':
      return AppLocalizationsKo();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
