// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Korean (`ko`).
class AppLocalizationsKo extends AppLocalizations {
  AppLocalizationsKo([String locale = 'ko']) : super(locale);

  @override
  String get common_save => '저장';

  @override
  String get common_cancel => '취소';

  @override
  String get common_confirm => '확인';

  @override
  String get common_close => '닫기';

  @override
  String get common_delete => '삭제';

  @override
  String get common_edit => '수정';

  @override
  String get common_view => '보기';

  @override
  String get common_collapse => '접기';

  @override
  String get btn_start => '시작하기';

  @override
  String get intro_skip => '건너뛰기';

  @override
  String get intro_next => '다음';

  @override
  String get intro_weightTitle => '하루 한 번, 체중만 기록하세요';

  @override
  String get intro_weightBody => '작은 변화도 흐름으로 보여 드려요';

  @override
  String get intro_askTitle => '이상해 보이면 바로 물어보세요';

  @override
  String get intro_askBody => '기록과 사진을 함께 보며 답해 드려요';

  @override
  String get intro_friendTitle => '친구와 함께하면 더 꾸준해요';

  @override
  String get intro_friendBody => '서로의 연속 기록을 응원해요';

  @override
  String get intro_sampleStreak => '7일째';

  @override
  String get intro_sampleToday => '· 오늘 2마리 중 1마리 기록';

  @override
  String get intro_sampleFriend => '민지';

  @override
  String get intro_sampleTogether => '함께 5일';

  @override
  String get intro_sampleFriendStreak => '21일';

  @override
  String intro_page(int page, int total) {
    return '소개 $total장 중 $page장';
  }

  @override
  String get login_headline => '우리 새 건강 기록,\n오늘부터 시작해요';

  @override
  String get login_continueEmail => '이메일로 계속하기';

  @override
  String get email_continue => '계속하기';

  @override
  String get email_welcomeBack => '다시 오셨네요';

  @override
  String get email_forgotPassword => '비밀번호를 잊었어요';

  @override
  String get email_createPassword => '비밀번호를 만들어 주세요';

  @override
  String get email_passwordAgain => '한 번 더';

  @override
  String get email_passwordRule => '8자 이상, 영문과 숫자를 섞어 주세요';

  @override
  String get reset_title => '비밀번호 다시 만들기';

  @override
  String reset_codeSent(String email) {
    return '$email 주소로 6자리 코드를 보냈어요';
  }

  @override
  String get reset_codeLabel => '6자리 코드';

  @override
  String get reset_codeRequired => '6자리 코드를 모두 입력해 주세요';

  @override
  String get reset_linkAgain => '전에 연결한 Apple·Google은 다시 연결해야 할 수 있어요';

  @override
  String get reset_submit => '바꾸기';

  @override
  String get reset_resend => '코드 다시 받기';

  @override
  String get reset_tooMany => '시도가 너무 많아요. 잠시 뒤 코드를 다시 받아 주세요';

  @override
  String get account_existsGoogle => '이 이메일은 Google로 가입돼 있어요';

  @override
  String get account_existsApple => '이 이메일은 Apple로 가입돼 있어요';

  @override
  String get account_existsEmail => '이 이메일은 비밀번호로 가입돼 있어요';

  @override
  String get account_exists => '이 이메일로 가입한 계정이 있어요';

  @override
  String get account_existsBody => '같은 계정으로 이어서 로그인할까요?';

  @override
  String get account_noMethodBody =>
      '이 기기에서는 가입한 방식으로 로그인할 수 없어요. 비밀번호를 만들면 이메일로 로그인할 수 있어요.';

  @override
  String get account_unlinked => '이 로그인은 계정과 연결이 끊어졌어요';

  @override
  String get account_unlinkedBody =>
      '쓰던 계정의 이메일로 로그인한 뒤 설정에서 다시 연결해 주세요. 비밀번호가 없으면 ‘비밀번호를 잊었어요’에서 만들 수 있어요.';

  @override
  String get account_continueGoogle => 'Google 계정으로 계속하기';

  @override
  String get account_continueApple => 'Apple로 계속하기';

  @override
  String get account_createPassword => '비밀번호 만들기';

  @override
  String get account_otherMethods => '다른 방법 보기';

  @override
  String get login_google => 'Google 계정으로 로그인';

  @override
  String get login_apple => 'Apple로 로그인';

  @override
  String get login_appleElsewhere =>
      'iPhone에서 Apple로 가입했다면, iPhone 앱의 설정 > 연결된 계정에서 Google을 먼저 연결해 주세요.';

  @override
  String get login_appleElsewhereEmail =>
      'iPhone에서 Apple로 가입했다면, 이메일로 계속한 뒤 ‘비밀번호를 잊었어요’에서 비밀번호를 만들어 주세요.';

  @override
  String get login_button => '로그인';

  @override
  String get input_email => '이메일';

  @override
  String get input_email_hint => '이메일을 입력해 주세요';

  @override
  String get input_password => '비밀번호';

  @override
  String get input_name_hint => '이름을 입력해 주세요';

  @override
  String get signup_title => '가입하기';

  @override
  String get signup_confirmEmail => '이메일을 확인해 주세요';

  @override
  String get terms_agreeAll => '전체 동의';

  @override
  String get terms_requiredAge => '[필수] 만 14세 이상이에요';

  @override
  String get terms_requiredTerms => '[필수] 이용약관';

  @override
  String get terms_requiredPrivacy => '[필수] 개인정보 수집 · 이용';

  @override
  String get terms_aiNote =>
      '앵박사와 사진 확인을 쓰면 질문, 사진, 새 기록을 외부 AI 회사로 보내 답을 만들어요. 자세한 내용은 개인정보처리방침에 있어요';

  @override
  String get terms_optionalMarketing => '[선택] 소식 · 혜택 알림';

  @override
  String get terms_termsOfService => '이용약관';

  @override
  String get terms_privacyPolicy => '개인정보처리방침';

  @override
  String get terms_marketing => '마케팅 정보 수신 동의';

  @override
  String get input_newPassword => '새 비밀번호';

  @override
  String get profile_title => '프로필';

  @override
  String get profile_rateApp => '앱 평가하기';

  @override
  String get profile_logout => '로그아웃';

  @override
  String get profile_deleteAccount => '회원 탈퇴';

  @override
  String get pet_name_hint => '이름을 입력해 주세요';

  @override
  String get pet_genderMale => '수컷';

  @override
  String get pet_genderFemale => '암컷';

  @override
  String get pet_genderUnknown => '모름';

  @override
  String get error_loginRetry => '로그인하지 못했어요. 다시 시도해 주세요.';

  @override
  String get error_invalidCode => '코드가 맞지 않거나 시간이 지났어요';

  @override
  String get error_unexpected => '예상하지 못한 문제가 생겼어요. 다시 시도해 주세요.';

  @override
  String get error_loadPet => '새 정보를 불러오지 못했어요.';

  @override
  String get snackbar_codeResent => '코드를 다시 보냈어요';

  @override
  String get snackbar_passwordChanged => '비밀번호를 바꿨어요';

  @override
  String get validation_enterEmail => '이메일을 입력해 주세요.';

  @override
  String get validation_invalidEmail => '올바른 이메일 형식을 입력해 주세요.';

  @override
  String get validation_enterPassword => '비밀번호를 입력해 주세요.';

  @override
  String get validation_passwordMismatch => '비밀번호가 서로 달라요.';

  @override
  String get profile_languageSelect => '언어 선택';

  @override
  String get chatbot_preparingAnswer => '답변을 준비하고 있어요...';

  @override
  String get notification_title => '알림';

  @override
  String get notification_markAllRead => '모두 읽음';

  @override
  String get notification_empty => '아직 알림이 없어요';

  @override
  String get notification_deleteError => '알림을 지우지 못했어요';

  @override
  String get notification_emptyHint => '새 소식이 오면 여기에서 볼 수 있어요';

  @override
  String get notification_loadFailed => '알림을 불러오지 못했어요';

  @override
  String get notification_markReadFailed => '읽음으로 바꾸지 못했어요';

  @override
  String get notification_actionFailed => '처리하지 못했어요. 다시 시도해 주세요';

  @override
  String get notification_today => '오늘';

  @override
  String get notification_yesterday => '어제';

  @override
  String get notification_earlier => '이전';

  @override
  String notification_yesterdayAt(String time) {
    return '어제 $time';
  }

  @override
  String get notification_unread => '읽지 않음';

  @override
  String get notification_openUnread => '알림, 읽지 않은 알림 있음';

  @override
  String get notification_justNow => '방금 전';

  @override
  String notification_minutesAgo(int minutes) {
    return '$minutes분 전';
  }

  @override
  String notification_hoursAgo(int hours) {
    return '$hours시간 전';
  }

  @override
  String get error_network => '네트워크 연결을 확인해 주세요.';

  @override
  String get error_server => '서버에 잠시 문제가 생겼어요. 잠시 뒤 다시 시도해 주세요.';

  @override
  String get error_authRequired => '로그인이 필요해요.';

  @override
  String get error_conflict => '이미 등록된 정보예요.';

  @override
  String get error_invalidData => '입력 정보를 다시 확인해 주세요.';

  @override
  String get error_notFound => '요청한 정보를 찾을 수 없어요.';

  @override
  String get error_savePetFailed => '새 정보를 저장하지 못했어요. 다시 시도해 주세요.';

  @override
  String get error_saveWeightFailed => '체중 기록을 저장하지 못했어요. 다시 시도해 주세요.';

  @override
  String get login_sessionExpired => '다시 로그인해 주세요.';

  @override
  String get error_loginInvalidCredentials =>
      '이메일 또는 비밀번호가 맞지 않아요. Apple이나 Google로 가입했다면 그 방법으로 로그인해 주세요.';

  @override
  String get error_loginUserNotFound => '등록되지 않은 이메일이에요.';

  @override
  String get error_signupEmailExists => '이미 가입된 이메일이에요. 로그인해 주세요.';

  @override
  String get error_signupInvalidData => '입력 정보를 다시 확인해 주세요. (비밀번호는 8자 이상)';

  @override
  String get error_forgotPasswordUserNotFound => '이 이메일로 가입한 계정이 없어요.';

  @override
  String get error_tooManyRequests => '요청이 너무 많아요. 잠시 뒤 다시 시도해 주세요.';

  @override
  String get error_socialAccountConflict => '이미 다른 계정에 연결된 소셜 계정이에요.';

  @override
  String get faq_title => '자주 묻는 질문';

  @override
  String get hc_retry => '다시 시도';

  @override
  String get report_shareFailed => '공유 링크를 만들지 못했어요.';

  @override
  String get report_vetSummary => '병원 방문 요약';

  @override
  String get report_vetShareButton => '요약 링크 공유하기';

  @override
  String get bottomNav_angbaksa => '앵박사';

  @override
  String get bottomNav_records => '기록';

  @override
  String get bottomNav_profile => '프로필';

  @override
  String get a11y_goBack => '뒤로 가기';

  @override
  String get a11y_close => '닫기';

  @override
  String get a11y_previousMonth => '이전 달';

  @override
  String get a11y_nextMonth => '다음 달';

  @override
  String get a11y_sendMessage => '메시지 보내기';

  @override
  String get a11y_addBird => '새 추가';

  @override
  String get a11y_recordedToday => '오늘 기록함';

  @override
  String get notificationSettings_title => '알림 설정';

  @override
  String get notificationSettings_recordReminder => '기록 알림';

  @override
  String get notificationSettings_recordReminderHint => '잊지 않게 매일 알려 드려요';

  @override
  String get notificationSettings_reminderTime => '알림 시간';

  @override
  String notificationSettings_everyDayAt(String time) {
    return '매일 $time';
  }

  @override
  String get notificationSettings_friendNews => '친구 소식';

  @override
  String get notificationSettings_friendNewsHint => '콕 찌르기 · 응원 · 친구 요청';

  @override
  String get notificationSettings_togetherStreak => '함께 연속 기록';

  @override
  String get notificationSettings_answerArrived => '앵박사 답 도착';

  @override
  String get notificationSettings_weeklySummary => '주간 요약';

  @override
  String get notificationSettings_weeklySummaryHint =>
      '기록한 주가 끝나면 돌아보라고 알려 드려요';

  @override
  String get notificationSettings_marketing => '소식 · 혜택 알림';

  @override
  String get notificationSettings_loadFailed => '알림 설정을 불러오지 못했어요';

  @override
  String get notificationSettings_saveFailed => '바꾸지 못했어요. 다시 시도해 주세요';

  @override
  String get notificationPermission_deniedTitle => '휴대폰에서 알림이 꺼져 있어요';

  @override
  String get notificationPermission_deniedBody => '휴대폰 설정에서 알림을 켜야 받을 수 있어요';

  @override
  String get notificationPermission_openSettings => '휴대폰 설정 열기';

  @override
  String get notificationPermission_notAskedTitle => '아직 알림을 받지 않고 있어요';

  @override
  String get notificationPermission_notAskedBody => '알림을 허용하면 정한 시간에 알려 드려요';

  @override
  String get notificationPermission_allow => '알림 받기';

  @override
  String get reminderSheet_title => '언제 알려 드릴까요?';

  @override
  String get reminderSheet_message => '매일 같은 시간에 1분만 기록해요';

  @override
  String get reminderSheet_custom => '직접 고르기';

  @override
  String reminderSheet_period(String part) {
    String _temp0 = intl.Intl.selectLogic(part, {
      'dawn': '오전',
      'morning': '오전',
      'other': '오후',
    });
    return '$_temp0';
  }

  @override
  String reminderSheet_hour(String period, int hour) {
    return '$period $hour시';
  }

  @override
  String reminderSheet_saved(String time) {
    return '매일 $time에 알려 드릴게요';
  }

  @override
  String get birdRegister_add => '새 추가';

  @override
  String get birdRegister_first => '첫 새 등록';

  @override
  String birdRegister_progress(int step) {
    return '4단계 중 $step단계';
  }

  @override
  String get birdRegister_nameTitle => '새 이름을 알려 주세요';

  @override
  String get birdRegister_nameLabel => '이름';

  @override
  String birdRegister_speciesTitle(String name) {
    return '$name 어떤 앵무새예요?';
  }

  @override
  String get birdRegister_speciesSearch => '종 이름으로 검색';

  @override
  String get birdRegister_speciesUnknown => '잘 모르겠어요';

  @override
  String birdRegister_speciesCustom(String name) {
    return '‘$name’ 그대로 쓰기';
  }

  @override
  String birdRegister_speciesExhibition(String name) {
    return '$name (전시형)';
  }

  @override
  String get birdRegister_speciesLoadError => '종 목록을 불러오지 못했어요';

  @override
  String birdRegister_birthTitle(String name) {
    return '$name 언제 태어났어요?';
  }

  @override
  String get birdRegister_birthLabel => '생일';

  @override
  String get birdRegister_birthHint => '태어난 달을 골라 주세요';

  @override
  String get birdRegister_birthHelp => '날짜는 몰라도 돼요';

  @override
  String get birdRegister_birthUnsure => '정확히 몰라요';

  @override
  String get birdRegister_birthEnter => '생일 직접 입력하기';

  @override
  String get birdRegister_dayUnknown => '모름';

  @override
  String get birdRegister_adoptionLabel => '가족이 된 날 (선택)';

  @override
  String get birdRegister_adoptionTitle => '가족이 된 날';

  @override
  String get birdRegister_adoptionNone => '선택 안 함';

  @override
  String birdRegister_adoptionConflict(String date) {
    return '가족이 된 날($date)이 태어난 때보다 빨라요. 둘 중 하나를 고쳐 주세요.';
  }

  @override
  String get birdRegister_roughTitle => '어느 정도 자랐나요?';

  @override
  String get birdRegister_roughUnderOne => '1살 미만';

  @override
  String get birdRegister_roughOneToThree => '1~3살';

  @override
  String get birdRegister_roughThreeOrMore => '3살 이상';

  @override
  String birdRegister_genderTitle(String name) {
    return '$name의 성별을 알고 있나요?';
  }

  @override
  String get birdRegister_next => '다음';

  @override
  String get birdRegister_skip => '건너뛰기';

  @override
  String birdRegister_doneTitle(String name) {
    return '$name 등록했어요';
  }

  @override
  String birdRegister_doneMessage(String name) {
    return '첫 체중을 기록하면 $name 모습이 나타나요';
  }

  @override
  String get birdRegister_firstWeight => '첫 체중 기록하기';

  @override
  String get birdRegister_later => '나중에';

  @override
  String get records_title => '기록';

  @override
  String get records_recordWeight => '체중 기록하기';

  @override
  String get records_recordFood => '사료 기록하기';

  @override
  String get records_writeMemo => '메모 남기기';

  @override
  String records_recordNextBird(String name) {
    return '$name도 기록하기';
  }

  @override
  String records_doneToday(String name) {
    return '오늘 $name 기록 완료';
  }

  @override
  String records_weightToday(String weight) {
    return '오늘 ${weight}g';
  }

  @override
  String records_weightYesterday(String weight) {
    return '어제 ${weight}g';
  }

  @override
  String records_weightLast(String weight, String date) {
    return '지난 기록 ${weight}g · $date';
  }

  @override
  String get records_weightNone => '아직 체중 기록이 없어요';

  @override
  String get records_sameAsYesterday => '어제와 같아요';

  @override
  String records_lessThanYesterday(String diff) {
    return '어제보다 ${diff}g 줄었어요';
  }

  @override
  String records_moreThanYesterday(String diff) {
    return '어제보다 ${diff}g 늘었어요';
  }

  @override
  String get records_sameAsLast => '지난 기록과 같아요';

  @override
  String records_lessThanLast(String diff) {
    return '지난 기록보다 ${diff}g 줄었어요';
  }

  @override
  String records_moreThanLast(String diff) {
    return '지난 기록보다 ${diff}g 늘었어요';
  }

  @override
  String get records_noBird => '새를 등록하면 기록을 시작할 수 있어요';

  @override
  String get health_stable => '체중 기록은 평소와 비슷해요';

  @override
  String get health_changed => '평소와 달라요';

  @override
  String get health_reweigh => '한 번 더 재볼까요?';

  @override
  String get health_notDiagnosis => '기록을 비교한 결과이며 진단이 아니에요';

  @override
  String get health_trackingOnly => '자라는 시기라 체중 추이만 보여 드려요';

  @override
  String health_needRecords(int count) {
    return '$count번 더 재면 평소와 비교할 수 있어요';
  }

  @override
  String get health_stableNote => '체중이 그대로여도 아플 수 있어요. 진단이 아니에요';

  @override
  String get healthNotice_noEnergy => '기운이 없다고 기록했어요';

  @override
  String get healthNotice_noEnergyAdvice => '지금 조류 병원에 전화해 주세요.';

  @override
  String get healthNotice_noEnergyLayingAdvice =>
      '알 낳는 시기에 기운이 없으면 더 급해요. 지금 바로 조류 병원에 전화해 주세요.';

  @override
  String get healthNotice_bigDrop => '평소보다 10% 이상 줄었어요';

  @override
  String get healthNotice_bigDropPartly => '크게 줄어든 뒤 아직 다 돌아오지 않았어요';

  @override
  String get healthNotice_bigDropAdvice =>
      '오늘 조류 병원에 전화해 주세요. 체중이 돌아올 때까지 계속 알려 드려요.';

  @override
  String get healthNotice_bigDropFirstAdvice =>
      '평소보다 10% 이상 낮아요. 다시 재도 낮으면 조류 병원에 전화해 주세요.';

  @override
  String get healthNotice_returningAdvice =>
      '크게 줄었던 체중이 돌아오고 있어요. 며칠 더 재서 확인해 주세요.';

  @override
  String get healthNotice_afterWeaning => '이유를 마친 뒤 5% 이상 줄었어요';

  @override
  String get healthNotice_notGaining => '며칠째 체중이 늘지 않아요';

  @override
  String get healthNotice_notGainingAdvice =>
      '한창 자랄 때예요. 조류 병원에 물어보세요. 이유를 시작했다면 표시해 주세요.';

  @override
  String get healthNotice_losing => '체중이 줄고 있어요';

  @override
  String get healthNotice_losingAdvice =>
      '계속 재 보세요. 10% 넘게 줄거나 걱정되면 조류 병원에 전화해 주세요.';

  @override
  String get healthNotice_losingWeaningAdvice =>
      '이유 중에는 조금 줄 수 있어요. 날마다 재 보세요. 10% 이상 줄면 바로 알려 드려요.';

  @override
  String get healthNotice_slowlyLosing => '체중이 천천히 줄고 있어요';

  @override
  String healthNotice_slowlyLosingAdvice(int percent) {
    return '두세 달 전보다 $percent% 가벼워요. 계속 재 보고, 다음 진료 때 이야기해 주세요.';
  }

  @override
  String get healthNotice_yearAgo => '1년 전';

  @override
  String healthNotice_monthsAgo(int months) {
    return '약 $months개월 전';
  }

  @override
  String get healthNotice_lighter => '전보다 가벼워졌어요';

  @override
  String get healthNotice_nextVisit => '다음 진료 때 이야기해 주세요.';

  @override
  String healthNotice_lighterFact(String before, int percent) {
    return '$before보다 $percent% 가벼워요.';
  }

  @override
  String get healthNotice_bigDropHeld => '평소보다 크게 줄어든 채예요';

  @override
  String healthNotice_bigDropHeldAdvice(String month, int percent) {
    return '$month에 줄어든 뒤 아직 돌아오지 않았어요. 그 전보다 $percent% 가벼워요. 진료받았거나 지금이 평소 체중이면 표시해 주세요.';
  }

  @override
  String get healthNotice_checkWeight => '체중을 확인해 주세요';

  @override
  String healthNotice_checkWeightAdvice(String date, String weight) {
    return '$date에 적은 ${weight}g이 다른 기록과 크게 달라요. 잘못 적었으면 고쳐 주세요.';
  }

  @override
  String get healthNotice_checkWeightCall => '맞게 적었다면 지금 조류 병원에 전화해 주세요.';

  @override
  String get healthNotice_fastGain => '한 달 사이 10% 이상 늘었어요';

  @override
  String get healthNotice_fastGainEggAdvice =>
      '암컷이라면 알 때문일 수도 있어요. 조류 병원에 물어보세요.';

  @override
  String get healthNotice_plannedLoss => '정한 감량 중이에요';

  @override
  String get healthNotice_plannedLossNote => '7일 안에 10% 이상 줄거나 기운이 없으면 알려 드려요.';

  @override
  String get healthNotice_askVet => '조류 병원에 물어보세요.';

  @override
  String get healthNotice_eatingButLosing => '먹이는 줄지 않았는데 체중이 줄었어요.';

  @override
  String get healthNotice_mark => '진료받았거나 이유가 있나요?';

  @override
  String health_belowUsual(int percent) {
    return '이 새의 평소보다 $percent% 가벼워요';
  }

  @override
  String health_aboveUsual(int percent) {
    return '이 새의 평소보다 $percent% 무거워요';
  }

  @override
  String get health_sameAsUsual => '이 새의 평소 체중과 거의 같아요';

  @override
  String get care_title => '새의 상태';

  @override
  String get care_none => '없음';

  @override
  String get care_weaning => '이유 중';

  @override
  String get care_laying => '산란기';

  @override
  String get care_plannedLoss => '수의사와 정한 감량';

  @override
  String get care_weaningNote =>
      '조금 줄어도 이유 때문일 수 있다고 알려 드려요. 10% 이상 줄면 똑같이 알려요.';

  @override
  String get care_layingNote => '알 낳기 전 평소 체중과 비교해요. 알림은 그대로예요.';

  @override
  String get care_plannedLossNote =>
      '천천히 줄 때의 알림만 꺼요. 7일 안에 10% 이상 줄거나 기운이 없으면 계속 알려요.';

  @override
  String get care_startDate => '시작한 날';

  @override
  String get care_endDate => '끝난 날';

  @override
  String get care_vetVisit => '진료받았어요';

  @override
  String get care_vetVisitNote => '다녀온 날만 적어요. 비교하는 평소 체중은 바뀌지 않아요.';

  @override
  String get care_vetVisitResets =>
      '지금 체중을 새 평소로 삼고 이 알림을 끝내요. 여기서 다시 10% 이상 줄면 새로 알려 드려요.';

  @override
  String get care_vetVisitLaying =>
      '이 알림을 끝내요. 산란 전 평소보다 무거우면 산란 전 체중을 그대로 평소로 써요.';

  @override
  String get care_usualNow => '지금이 평소 체중이에요';

  @override
  String get care_confirmTitle => '오늘 날짜로 표시할까요?';

  @override
  String get care_confirm => '표시하기';

  @override
  String care_marked(String date) {
    return '$date에 진료·평소 체중 표시';
  }

  @override
  String get care_undo => '되돌리기';

  @override
  String get care_undone => '표시를 거뒀어요';

  @override
  String get care_wrong => '잘못 표시했어요';

  @override
  String get care_weaningEnded => '이유가 끝났나요?';

  @override
  String get care_layingEnded => '산란기가 끝났나요?';

  @override
  String get care_saved => '저장했어요';

  @override
  String get care_failed => '저장하지 못했어요. 연결을 확인하고 다시 해 주세요';

  @override
  String get memoSheet_noEnergyMeaning =>
      '‘없어요’는 낮잠이 아니라, 깨워도 축 처져 있거나 반응이 적을 때예요';

  @override
  String get bodyShape_title => '체형';

  @override
  String bodyShape_position(int number) {
    return '체형 5단계 중 $number단계';
  }

  @override
  String get bodyShape_howToMethod => '계산 방법 보기';

  @override
  String bodyShape_step(int number, String name) {
    return '체형 $number단계 · $name';
  }

  @override
  String bodyShape_row(int number, String name) {
    return '$number단계 · $name';
  }

  @override
  String get bodyShape_thin => '마름';

  @override
  String get bodyShape_slightlyLight => '조금 가벼움';

  @override
  String get bodyShape_justRight => '알맞음';

  @override
  String get bodyShape_slightlyPlump => '조금 통통함';

  @override
  String get bodyShape_overweight => '과체중';

  @override
  String bodyShape_below(String grams) {
    return '${grams}g 미만';
  }

  @override
  String bodyShape_range(String low, String high) {
    return '$low~${high}g';
  }

  @override
  String bodyShape_above(String grams) {
    return '${grams}g 초과';
  }

  @override
  String get bodyShape_trend => '체중 추이';

  @override
  String get bodyShape_howTo => '단계와 계산 방법 보기';

  @override
  String bodyShape_similar(String weight) {
    return '최근 체중 ${weight}g은 알맞은 범위와 비슷해요';
  }

  @override
  String bodyShape_lighter(String weight, int percent) {
    return '최근 체중 ${weight}g은 알맞은 범위보다 $percent% 가벼워요';
  }

  @override
  String bodyShape_heavier(String weight, int percent) {
    return '최근 체중 ${weight}g은 알맞은 범위보다 $percent% 무거워요';
  }

  @override
  String bodyShape_edge(String weight) {
    return '최근 체중 ${weight}g은 알맞은 범위의 끝에 가까워요';
  }

  @override
  String get bodyShape_method =>
      '계산 방법: 같은 품종 성체의 참고 체중 범위와 최근 체중을 비교해요. 성별이나 타고난 몸집은 반영하지 않아요.';

  @override
  String bodyShape_median(int count) {
    return '최근 체중은 마지막으로 잰 $count일의 가운데 값이에요. 한 번 무겁거나 잘못 잰 값으로는 단계가 쉽게 바뀌지 않고, 경계 근처에서는 확실히 넘어야 바뀌어요.';
  }

  @override
  String bodyShape_fewWeights(int count) {
    return '아직 $count일 기록으로 본 단계라 더 재면 바뀔 수 있어요.';
  }

  @override
  String get bodyShape_growing => '자라는 시기라 체형 단계 대신 체중 추이를 보여 드려요';

  @override
  String get bodyShape_noReference => '참고할 품종 체중이 없어서 체중 추이만 보여 드려요';

  @override
  String get bodyShape_underReview =>
      '이 품종의 체중 기준을 확인하고 있어요. 지금은 체중 추이만 보여 드려요';

  @override
  String get bodyShape_ageUnknown => '생일이나 대략 나이를 등록하면 체형도 보여 드려요';

  @override
  String get bodyShape_noRecentWeight => '최근에 잰 체중이 없어요. 다시 재면 체형을 보여 드려요';

  @override
  String get bodyShape_firstWeight => '첫 체중을 기록하면 체형을 알려 드려요';

  @override
  String get angbaksa_pastChats => '지난 대화';

  @override
  String get angbaksa_photo => '사진으로 확인하기';

  @override
  String get angbaksa_detach => '붙인 것 빼기';

  @override
  String angbaksa_aboutDay(String date) {
    return '$date 기록에 대해';
  }

  @override
  String get angbaksa_photoDeleted => '지운 사진 결과예요';

  @override
  String get angbaksa_photoCannotAttach =>
      '이 결과는 대화에 붙일 수 없어요. 궁금한 점을 글로 물어보세요';

  @override
  String get angbaksa_photoGone =>
      '붙인 사진 결과가 없어 질문을 보내지 않았어요. 사진 없이 다시 보낼 수 있어요';

  @override
  String angbaksa_recordsDay(String date) {
    return '$date 기록도 봤어요';
  }

  @override
  String angbaksa_recordsDayNone(String date) {
    return '$date에는 기록이 없었어요';
  }

  @override
  String angbaksa_judgmentOwner(String lines) {
    return '알려 주신 것: $lines';
  }

  @override
  String angbaksa_judgmentPhoto(String lines) {
    return '사진에서 본 것: $lines';
  }

  @override
  String angbaksa_judgmentRecords(String lines) {
    return '기록에서 본 것: $lines';
  }

  @override
  String get angbaksa_noJudgment =>
      '단계 카드가 없다고 괜찮다는 뜻은 아니에요. 걱정되면 병원에 전화해 주세요.';

  @override
  String get angbaksa_nearbyHospital => '가까운 조류 병원';

  @override
  String get angbaksa_photoWhich => '어느 새의 사진인가요?';

  @override
  String get angbaksa_twoBirdsMax => '한 번에 두 마리까지 물어볼 수 있어요';

  @override
  String angbaksa_notWeighed(String name) {
    return '$name 오늘 체중을 아직 안 쟀어요. 같이 기록해 볼까요?';
  }

  @override
  String angbaksa_firstWeight(String name) {
    return '$name 체중 기록이 아직 없어요. 첫 체중을 재볼까요?';
  }

  @override
  String angbaksa_lastWeightDiffers(String name) {
    return '$name 최근 체중이 평소와 달라요. 오늘 체중도 재볼까요?';
  }

  @override
  String angbaksa_lastRecordsDiffer(String name) {
    return '$name 최근 기록이 평소와 달라요. 오늘 체중도 재볼까요?';
  }

  @override
  String angbaksa_noEnergyAsk(String name) {
    return '$name 최근에 기운이 없다고 기록했어요. 지금 조류 병원에 전화해 주세요.';
  }

  @override
  String angbaksa_reweigh(String name, String weight) {
    return '$name 오늘 체중 ${weight}g이 평소와 달라요. 한 번 더 재볼까요?';
  }

  @override
  String angbaksa_weightLess(String name, int days, String grams) {
    return '$name 체중이 평소와 달라요. $days일 동안 ${grams}g 줄었어요. 같이 살펴볼까요?';
  }

  @override
  String angbaksa_weightMore(String name, int days, String grams) {
    return '$name 체중이 평소와 달라요. $days일 동안 ${grams}g 늘었어요. 같이 살펴볼까요?';
  }

  @override
  String angbaksa_weightDiffers(String name) {
    return '$name 체중이 평소와 달라요. 같이 살펴볼까요?';
  }

  @override
  String angbaksa_recordsDiffer(String name) {
    return '$name 최근 기록이 평소와 달라요. 같이 살펴볼까요?';
  }

  @override
  String angbaksa_weighedToday(String name, String weight) {
    return '$name 오늘 체중은 ${weight}g이에요.';
  }

  @override
  String angbaksa_bothWeighed(String names) {
    return '$names 오늘 체중을 모두 쟀어요.';
  }

  @override
  String angbaksa_shelterWeighed(String time, String name, String weight) {
    return '$time에 Lopi 쉼터가 $name 체중을 ${weight}g으로 쟀어요. 사료도 기록할까요?';
  }

  @override
  String get angbaksa_continueRecord => '이어서 기록하기';

  @override
  String get angbaksa_goRecord => '기록하러 가기';

  @override
  String get angbaksa_weighAgain => '다시 재기';

  @override
  String get angbaksa_viewRecords => '기록 보기';

  @override
  String get angbaksa_lookTogether => '같이 보기';

  @override
  String get angbaksa_lookQuestion => '최근 기록이 평소와 어떻게 다른지 같이 봐 주세요';

  @override
  String get angbaksa_quickTitle => '자주 묻는 질문';

  @override
  String get angbaksa_quickPlucking => '깃털을 뽑아요';

  @override
  String get angbaksa_quickDroppings => '변 색이 이상해요';

  @override
  String get angbaksa_quickNoEnergy => '기운이 없어요';

  @override
  String get angbaksa_quickWeightNormal => '이 체중 정상이에요?';

  @override
  String get angbaksa_quickWeightLess => '체중이 줄었어요';

  @override
  String get angbaksa_quickWeightMore => '체중이 늘었어요';

  @override
  String get angbaksa_quickRecordsDiffer => '최근 기록이 평소와 달라요';

  @override
  String get angbaksa_quickGrowing => '이 시기에는 체중이 어떻게 변해요?';

  @override
  String get angbaksa_quickHowToWeigh => '체중은 언제, 어떻게 재요?';

  @override
  String angbaksa_remaining(int count) {
    return '이번 달 남은 질문 $count번';
  }

  @override
  String angbaksa_limitTitle(int count) {
    return '이번 달 질문 $count번을 다 썼어요';
  }

  @override
  String get angbaksa_findHospital => '가까운 조류 병원 찾기';

  @override
  String angbaksa_inputHint(String name) {
    return '$name에 대해 무엇이든 물어보세요';
  }

  @override
  String get angbaksa_inputHintNoBird => '무엇이든 물어보세요';

  @override
  String get a11y_questionField => '질문 쓰는 칸';

  @override
  String angbaksa_talkingAbout(String names) {
    return '$names에 대해 이야기 중';
  }

  @override
  String get angbaksa_followUpHint => '추가 증상이나 질문을 입력해 주세요';

  @override
  String get angbaksa_visitSummary => '병원에 보여줄 요약';

  @override
  String get angbaksa_visitSummaryWhich => '어느 새의 요약을 볼까요?';

  @override
  String get angbaksa_birdDeleted => '지운 새';

  @override
  String angbaksa_recordsTitle(String name, int days) {
    return '$name · 최근 $days일 기록';
  }

  @override
  String get angbaksa_recordsNone => '답에 쓸 기록이 없었어요';

  @override
  String angbaksa_recordsWeight(String grams) {
    return '체중 ${grams}g';
  }

  @override
  String angbaksa_recordsMeals(int count) {
    return '먹은 양 $count일';
  }

  @override
  String angbaksa_recordsNotes(int count) {
    return '기운·메모 $count일';
  }

  @override
  String angbaksa_recordsPhotos(int count) {
    return '사진 확인 $count번';
  }

  @override
  String get angbaksa_recordsFew => '최근 기록이 부족해 평소와 비교하지 못했어요';

  @override
  String get angbaksa_recordsSame => '앞의 답과 같은 기록을 봤어요';

  @override
  String get angbaksa_fromRecords => '기록에서 보이는 것';

  @override
  String get angbaksa_care => '이렇게 돌봐 주세요';

  @override
  String get angbaksa_seeVet => '병원에 갈 때';

  @override
  String get angbaksa_more => '더보기';

  @override
  String get angbaksa_aiNotice => '앵박사는 AI예요. AI가 만든 답은 틀릴 수 있어요';

  @override
  String get angbaksa_aiAnswer => 'AI가 만든 답';

  @override
  String get angbaksa_answerNote => '앵박사의 답은 기록과 일반적인 돌봄 정보예요. 진단이 아니에요';

  @override
  String get angbaksa_notAnswered => '답을 받지 못했어요. 이 질문은 횟수에 세지 않았어요';

  @override
  String get angbaksa_noResponse => '답을 아직 받지 못했어요. 잠시 뒤 대화를 다시 열어 확인해 주세요';

  @override
  String get angbaksa_lateTitle => '답이 늦어지고 있어요';

  @override
  String get angbaksa_lateBody =>
      '답이 오면 여기에 보여 드려요. 화면을 나가도 답은 이 대화에 저장돼요. 연결이 끊긴 것 같으면 다시 보내 보세요.';

  @override
  String get angbaksa_offlineBody =>
      '인터넷에 연결되지 않아 답을 확인하지 못했어요. 연결되면 이어서 확인할게요.';

  @override
  String get angbaksa_failedTitle => '답을 받지 못했어요';

  @override
  String get angbaksa_failedBody => '이 질문은 횟수에 세지 않았어요. 잠시 뒤 다시 보내 보세요.';

  @override
  String get angbaksa_resend => '다시 보내기';

  @override
  String get angbaksa_urgentTitle => '위급하면 기다리지 마세요';

  @override
  String get angbaksa_urgentBody =>
      '지금 위급한 증상이 하나라도 있으면 바로 조류를 진료하는 병원에 연락해 주세요.';

  @override
  String get angbaksa_arrived => '답이 도착했어요';

  @override
  String get angbaksa_notFound => '지웠거나 찾을 수 없는 대화예요';

  @override
  String get angbaksa_loadFailed => '대화를 불러오지 못했어요';

  @override
  String get angbaksa_delete => '대화 지우기';

  @override
  String get angbaksa_deleteTitle => '이 대화를 지울까요?';

  @override
  String get angbaksa_deleteBody => '지운 대화는 되돌릴 수 없어요. 새의 기록은 그대로 남아요';

  @override
  String get angbaksa_deleteFailed => '대화를 지우지 못했어요. 다시 시도해 주세요';

  @override
  String get angbaksa_pastEmpty => '아직 나눈 대화가 없어요';

  @override
  String get angbaksa_pastEmptyHint => '앵박사에게 물어보면 여기에서 다시 볼 수 있어요';

  @override
  String get angbaksa_pastAsk => '물어보러 가기';

  @override
  String get angbaksa_pastLoadFailed => '지난 대화를 불러오지 못했어요';

  @override
  String get angbaksa_pastLoadFailedHint => '인터넷 연결을 확인하고 다시 시도해 주세요';

  @override
  String get angbaksa_untitled => '제목 없는 대화';

  @override
  String get angbaksa_earlier => '이전 대화 더 보기';

  @override
  String get angbaksa_oldChat =>
      '예전 앱에서 나눈 대화예요. 답은 참고로만 봐 주세요. 이어서 물으면 새 대화로 시작하고, 앵박사는 이 대화를 보지 않아요';

  @override
  String get angbaksa_askInNewChat => '이어서 묻기';

  @override
  String get angbaksa_switchFailed => '새를 바꾸지 못했어요. 다시 시도해 주세요';

  @override
  String weightSheet_title(String name) {
    return '$name 체중';
  }

  @override
  String weightSheet_centerToday(String weight) {
    return '가운데 = 오늘 ${weight}g';
  }

  @override
  String weightSheet_centerYesterday(String weight) {
    return '가운데 = 어제 ${weight}g';
  }

  @override
  String weightSheet_centerLast(String weight) {
    return '가운데 = 지난 기록 ${weight}g';
  }

  @override
  String get weightSheet_first => '첫 기록이에요';

  @override
  String weightSheet_changeTime(String time) {
    return '$time · 시간 바꾸기';
  }

  @override
  String get weightSheet_chooseTime => '시간 선택';

  @override
  String get weightSheet_futureTime => '지금보다 늦은 시간은 고를 수 없어요';

  @override
  String get a11y_weightDial => '체중 다이얼';

  @override
  String get a11y_typeWeight => '숫자로 입력하기';

  @override
  String foodSheet_title(String name) {
    return '$name 사료';
  }

  @override
  String get foodSheet_addFood => '사료 등록';

  @override
  String get foodSheet_empty => '먹는 사료를 등록하면 다음부터는 골라서 g만 기록해요';

  @override
  String foodSheet_today(String grams, String food) {
    return '오늘 ${grams}g · $food';
  }

  @override
  String foodSheet_yesterday(String grams, String food) {
    return '어제 ${grams}g · $food';
  }

  @override
  String foodSheet_last(String date, String grams, String food) {
    return '$date ${grams}g · $food';
  }

  @override
  String foodSheet_first(String food) {
    return '$food 첫 기록이에요';
  }

  @override
  String get memoSheet_title => '오늘 메모';

  @override
  String get memoSheet_mood => '오늘 기운';

  @override
  String get memoSheet_notes => '메모';

  @override
  String get memoSheet_hint => '오늘 눈에 띈 점을 적어 주세요';

  @override
  String get memoSheet_askAngbaksa => '앵박사에게도 물어보기';

  @override
  String get mood_great => '쌩쌩해요';

  @override
  String get mood_good => '좋아요';

  @override
  String get mood_normal => '보통';

  @override
  String get mood_bad => '처져요';

  @override
  String get mood_sick => '없어요';

  @override
  String mood_ofDay(String mood) {
    return '기운: $mood';
  }

  @override
  String get foodForm_manualTitle => '직접 입력하기';

  @override
  String get foodForm_name => '사료 이름';

  @override
  String get foodForm_nameHint => '예: 소형 펠릿';

  @override
  String get foodForm_nameRequired => '사료 이름을 입력해 주세요';

  @override
  String get foodForm_kind => '사료 종류';

  @override
  String get foodForm_kindPellet => '펠릿';

  @override
  String get foodForm_kindSeed => '씨앗';

  @override
  String get foodForm_kindFormula => '이유식';

  @override
  String get foodForm_kindTreat => '간식';

  @override
  String get foodForm_nutrients => '성분표';

  @override
  String get foodForm_nutrientsOptional => '모르는 성분은 비워 두세요';

  @override
  String get foodForm_columnNutrient => '성분';

  @override
  String get foodForm_columnLabel => '표기';

  @override
  String get foodForm_columnPerGram => '1g당';

  @override
  String get foodForm_protein => '조단백질';

  @override
  String get foodForm_fat => '조지방';

  @override
  String get foodForm_fiber => '조섬유';

  @override
  String get foodForm_ash => '조회분';

  @override
  String get foodForm_calcium => '칼슘';

  @override
  String get foodForm_phosphorus => '인';

  @override
  String get foodForm_moisture => '수분';

  @override
  String get foodForm_energy => '열량';

  @override
  String foodForm_atLeast(String amount) {
    return '$amount 이상';
  }

  @override
  String foodForm_atMost(String amount) {
    return '$amount 이하';
  }

  @override
  String foodForm_example(String amount) {
    return '예: $amount';
  }

  @override
  String foodForm_percentTooBig(String nutrient) {
    return '$nutrient: 100%를 넘을 수 없어요';
  }

  @override
  String get foodForm_energyTooBig => '열량은 1g당 값이에요. kcal/kg이면 1000으로 나눠 주세요';

  @override
  String get foodForm_saved => '사료를 등록했어요';

  @override
  String get foodForm_saveFailed => '사료를 등록하지 못했어요. 다시 시도해 주세요';

  @override
  String get foodForm_boundMin => '이상';

  @override
  String get foodForm_boundMax => '이하';

  @override
  String get foodForm_boundNone => '없음';

  @override
  String get foodForm_changeBound => '이상·이하 바꾸기';

  @override
  String get foodLabel_heading => '사료 봉지 뒷면의\n성분표를 찍어 주세요';

  @override
  String get foodLabel_exampleTitle => '등록성분량 · Guaranteed Analysis';

  @override
  String get foodLabel_exampleNote =>
      '\'등록성분량\' 또는 \'Guaranteed Analysis\'라고 적힌 표';

  @override
  String get foodLabel_aiNote => 'AI가 읽어서 1g당 영양으로 저장해요';

  @override
  String foodLabel_remaining(int limit, int count) {
    return '오늘 $limit번 중 $count번 남았어요';
  }

  @override
  String get foodLabel_take => '성분표 찍기';

  @override
  String get foodLabel_frameGuide => '글자가 화면을 가득 채우게 담아 주세요';

  @override
  String get foodLabel_badge => '성분표가 네모 안에 들어오게 찍어 주세요';

  @override
  String get foodLabel_runningTitle => '성분표 읽는 중';

  @override
  String get foodLabel_runningHeading => '성분표를 읽고 있어요';

  @override
  String get foodLabel_runningBody => '영양 성분을 정리하고 있어요';

  @override
  String get foodLabel_confirmTitle => '성분표 확인';

  @override
  String get foodLabel_readValues => '성분표에서 읽은 값';

  @override
  String get foodLabel_someMissing => '읽지 못했거나 적혀 있지 않은 성분은 비워 두었어요';

  @override
  String get foodLabel_notRead => '못 읽었어요';

  @override
  String get foodLabel_canEdit => '잘못 읽은 값은 눌러서 고칠 수 있어요';

  @override
  String get foodLabel_compare => 'AI가 읽은 값이에요. 봉지 표기와 한 번 비교해 주세요';

  @override
  String get foodLabel_unreadableTitle => '성분표 글자가 잘 안 보여요';

  @override
  String get foodLabel_unreadableBody => '밝은 곳에서 글자가 화면을 가득 채우게 찍어 주세요';

  @override
  String foodLabel_limitTitle(int count) {
    return '오늘 성분표 읽기 $count번을\n다 썼어요';
  }

  @override
  String get foodLabel_failuresTitle => '오늘은 성분표를\n더 읽을 수 없어요';

  @override
  String get foodLabel_failuresBody =>
      '읽지 못한 사진이 많았어요. 내일 다시 찍을 수 있어요.\n그동안은 직접 입력할 수 있어요';

  @override
  String get foodLabel_limitBody => '내일 다시 찍을 수 있어요.\n그동안은 직접 입력할 수 있어요';

  @override
  String get foodLabel_errorTitle => '성분표를 읽지 못했어요';

  @override
  String get error_saveFoodFailed => '사료 기록을 저장하지 못했어요. 다시 시도해 주세요';

  @override
  String get error_saveMemoFailed => '메모를 저장하지 못했어요. 다시 시도해 주세요';

  @override
  String get a11y_foodWheel => '사료 양';

  @override
  String get calendar_title => '캘린더';

  @override
  String get calendar_locked => '잠김';

  @override
  String calendar_lockedMessage(String name) {
    return '$name 오늘 체중을 재면\n지난 기록이 열려요';
  }

  @override
  String get calendar_weigh => '체중 재기';

  @override
  String calendar_dayEmpty(String date) {
    return '$date · 기록 없음';
  }

  @override
  String calendar_weight(String weight) {
    return '체중 ${weight}g';
  }

  @override
  String get calendar_noWeight => '체중 기록이 없어요';

  @override
  String get calendar_sameAsDayBefore => '전날과 같아요';

  @override
  String calendar_lessThanDayBefore(String diff) {
    return '전날보다 ${diff}g 줄었어요';
  }

  @override
  String calendar_moreThanDayBefore(String diff) {
    return '전날보다 ${diff}g 늘었어요';
  }

  @override
  String calendar_food(String grams) {
    return '사료 ${grams}g';
  }

  @override
  String get calendar_foodRecorded => '사료 기록 있음';

  @override
  String calendar_activity(String level) {
    return '활동량 $level/5';
  }

  @override
  String calendar_memo(String memo) {
    return '메모: $memo';
  }

  @override
  String get calendar_loadFailed => '사료와 메모를 불러오지 못했어요';

  @override
  String get calendar_openDay => '이 날 자세히 보기';

  @override
  String get dayDetail_addRecord => '이 날 기록 추가';

  @override
  String get dayDetail_pastHint => '지난 날 기록은 연속 기록에 들어가지 않아요';

  @override
  String get dayDetail_openToday => '오늘 기록 보기·추가';

  @override
  String get dayDetail_weight => '체중';

  @override
  String get dayDetail_food => '사료';

  @override
  String get dayDetail_memo => '기운과 메모';

  @override
  String get dayDetail_photos => '사진 확인';

  @override
  String get dayDetail_addWeight => '체중 추가';

  @override
  String get dayDetail_addFood => '사료 추가';

  @override
  String get dayDetail_addPhoto => '사진 추가';

  @override
  String get dayDetail_noFood => '사료 기록이 없어요';

  @override
  String get dayDetail_noMemo => '남긴 메모가 없어요';

  @override
  String get dayDetail_unknownTime => '시각 모름';

  @override
  String get dayDetail_shelter => 'Lopi 쉼터 기록';

  @override
  String get dayDetail_representative => '이날의 대표 체중';

  @override
  String get dayDetail_served => '준 양';

  @override
  String get dayDetail_edited => '수정했어요';

  @override
  String get dayDetail_deleted => '지웠어요';

  @override
  String get dayDetail_excluded => '이 측정을 뺐어요';

  @override
  String get dayDetail_exclude => '이 측정 빼기';

  @override
  String get dayDetail_excludeConfirm => '이 측정을 뺄까요?';

  @override
  String get dayDetail_excludeMessage =>
      '쉼터가 잰 값은 고칠 수 없고 뺄 수만 있어요. 뺀 측정은 쉼터가 연결되어 있는 동안 \'쉼터 측정\'에서 다시 넣을 수 있어요.';

  @override
  String get dayDetail_excludeAction => '빼기';

  @override
  String get dayDetail_deleteMessage => '지운 기록은 되돌릴 수 없어요.';

  @override
  String get dayDetail_deleteAction => '지우기';

  @override
  String get dayDetail_changeFailed => '기록을 바꾸지 못했어요. 다시 시도해 주세요';

  @override
  String get dayDetail_ask => '앵박사에게 이날 물어보기';

  @override
  String get dayDetail_collapse => '달력으로 돌아가기';

  @override
  String dayDetail_added(String date) {
    return '$date 기록을 추가했어요';
  }

  @override
  String dayDetail_weightTitle(String date) {
    return '$date 체중';
  }

  @override
  String dayDetail_foodTitle(String date) {
    return '$date 사료';
  }

  @override
  String dayDetail_memoTitle(String date) {
    return '$date 메모';
  }

  @override
  String dayDetail_editWeightTitle(String date) {
    return '$date 체중 수정';
  }

  @override
  String dayDetail_editFoodTitle(String date) {
    return '$date 사료 수정';
  }

  @override
  String dayDetail_deleteWeightConfirm(String date) {
    return '$date 체중 기록을 지울까요?';
  }

  @override
  String dayDetail_deleteFoodConfirm(String date) {
    return '$date 사료 기록을 지울까요?';
  }

  @override
  String dayDetail_deleteMemoConfirm(String date) {
    return '$date 기운과 메모를 지울까요?';
  }

  @override
  String dayDetail_recordedAt(String time) {
    return '$time 기록';
  }

  @override
  String dayDetail_foodTotal(String grams) {
    return '모두 ${grams}g';
  }

  @override
  String dayDetail_photoOf(String target) {
    return '$target 사진 확인';
  }

  @override
  String dayDetail_more(String record) {
    return '$record 더 보기';
  }

  @override
  String dayDetail_centerOriginal(String weight) {
    return '가운데 = 원래 ${weight}g';
  }

  @override
  String dayDetail_centerThatDay(String weight) {
    return '가운데 = 그날 ${weight}g';
  }

  @override
  String dayDetail_centerDayBefore(String weight) {
    return '가운데 = 전날 ${weight}g';
  }

  @override
  String dayDetail_centerLater(String weight) {
    return '가운데 = 이후 기록 ${weight}g';
  }

  @override
  String foodSheet_original(String grams, String food) {
    return '원래 ${grams}g · $food';
  }

  @override
  String get memoSheet_moodOnDay => '기운';

  @override
  String get memoSheet_hintOnDay => '눈에 띈 점을 적어 주세요';

  @override
  String get calendar_dayRecorded => '기록 있음';

  @override
  String get photo_title => '사진으로 확인';

  @override
  String get photo_frameGuide => '궁금한 부분을 화면 안에 담아 주세요';

  @override
  String get photo_noNeedToPick => '부위는 고르지 않아도 돼요';

  @override
  String get photo_shutter => '사진 찍기';

  @override
  String get photo_album => '앨범에서 고르기';

  @override
  String get photo_accessDeniedTitle => '카메라나 사진을 쓸 수 없어요';

  @override
  String get photo_accessDeniedBody => '설정에서 허용하거나 앨범에서 사진을 골라 주세요';

  @override
  String get photo_openSettings => '설정 열기';

  @override
  String get photo_pickFailed => '사진을 가져오지 못했어요. 다시 해 보거나 앨범에서 골라 주세요';

  @override
  String get photo_runningTitle => '사진 확인 중';

  @override
  String get photo_runningHeading => '사진을 보고 있어요';

  @override
  String get photo_runningBody => '사진에서 보이는 점을 찾고 있어요';

  @override
  String get photo_resultTitle => '사진 확인 결과';

  @override
  String get photo_retakeBlurryTitle => '사진이 흐려서 판단하기 어려워요';

  @override
  String get photo_retakeBlurryBody => '밝은 곳에서 조금 더 가까이 찍어 주세요';

  @override
  String get photo_retakeNoSubjectTitle => '사진에서 새나 배설물을 찾지 못했어요';

  @override
  String get photo_retakeNoSubjectBody =>
      '궁금한 부분이 크게 보이게 찍어 주세요. 잘못 봤다면 부위를 직접 골라 주세요';

  @override
  String get photo_retakeNotVisibleTitle => '살펴볼 부분이 잘 보이지 않아요';

  @override
  String get photo_retakeNotCounted => '이번 사진은 횟수에 세지 않았어요';

  @override
  String get photo_retake => '다시 찍기';

  @override
  String get photo_pickTarget => '부위 직접 고르기';

  @override
  String get photo_askInText => '앵박사에게 글로 물어보기';

  @override
  String get photo_askMore => '앵박사에게 이어서 묻기';

  @override
  String get photo_retry => '다시 시도';

  @override
  String photo_limitTitle(int count) {
    return '이번 달 사진 확인\n$count번을 다 썼어요';
  }

  @override
  String photo_limitBody(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString부터 다시 쓸 수 있어요';
  }

  @override
  String get photo_errorTitle => '사진을 확인하지 못했어요';

  @override
  String get photo_errorFailed => '인터넷 연결을 확인하고 잠시 뒤 다시 시도해 주세요';

  @override
  String get photo_errorTooLarge => '사진이 너무 커요. 10MB보다 작은 사진을 골라 주세요';

  @override
  String get photo_errorUnreadable => '열 수 없는 사진이에요. 다른 사진을 골라 주세요';

  @override
  String get photo_errorTooMany => '짧은 시간에 여러 번 확인했어요. 잠시 후 다시 시도해 주세요';

  @override
  String photo_targetName(String target) {
    String _temp0 = intl.Intl.selectLogic(target, {
      'full_body': '전체 모습',
      'eye': '눈',
      'beak': '부리',
      'feather': '깃털',
      'foot': '발',
      'droppings': '배설물',
      'other': '사진',
    });
    return '$_temp0';
  }

  @override
  String photo_checkedAs(String target) {
    String _temp0 = intl.Intl.selectLogic(target, {
      'full_body': '전체 모습으로',
      'eye': '눈으로',
      'beak': '부리로',
      'feather': '깃털로',
      'foot': '발로',
      'droppings': '배설물로',
      'other': '사진으로',
    });
    return 'AI가 $_temp0 분석했어요';
  }

  @override
  String get photo_change => '바꾸기';

  @override
  String get photo_changeTitle => '어떤 부분인가요?';

  @override
  String get photo_changeNotice => '같은 사진은 부위를 바꿔도 한 번만 세요';

  @override
  String get photo_changeNotVisible => '이 사진에서는 고른 부분이 잘 보이지 않아요';

  @override
  String get photo_changeFailed => '부위를 바꾸지 못했어요. 다시 시도해 주세요';

  @override
  String get photo_seen => '사진에서 보이는 점';

  @override
  String get photo_possibleCauses => '가능한 원인';

  @override
  String get photo_nextStep => '이렇게 해 보세요';

  @override
  String get photo_callNowTitle => '지금 바로 전화해 주세요';

  @override
  String get photo_noticeNotable =>
      '살펴볼 점이 있었어요. 조류를 진료하는 병원에 전화해 사진을 보여 주고 물어보세요.';

  @override
  String get photo_noticeCallNow =>
      '지금 바로 조류를 진료하는 병원에 전화해 주세요. 사진은 가는 길에 보여 주면 돼요.';

  @override
  String get photo_noticeNothing =>
      '눈에 띄는 점은 찾지 못했어요. 건강하다는 뜻은 아니에요. 평소와 다른 모습이 있으면 조류를 진료하는 병원에 물어보세요.';

  @override
  String get photo_noticeUnclear =>
      '사진만으로는 알기 어려웠어요. 걱정되는 점이 있으면 조류를 진료하는 병원에 물어보세요.';

  @override
  String get photo_statusNotable => '살펴볼 점 있음';

  @override
  String get photo_statusNothing => '눈에 띄는 점 없음';

  @override
  String get photo_statusUnclear => '알기 어려움';

  @override
  String get photo_statusCallNow => '바로 전화할 점 있음';

  @override
  String get photo_nothingNote => '건강하다는 뜻은 아니에요. 걱정되면 병원에 물어보세요.';

  @override
  String get photo_disclaimer => 'AI가 사진 한 장만 보고 적은 내용이에요. 진단이 아니에요.';

  @override
  String get answerReport_button => '신고';

  @override
  String get answerReport_buttonLabel => 'AI가 만든 이 글 신고하기';

  @override
  String get answerReport_title => '무엇이 문제인가요?';

  @override
  String get answerReport_harmful => '위험하거나 해로워요';

  @override
  String get answerReport_offensive => '불쾌하거나 부적절해요';

  @override
  String get answerReport_wrong => '사실과 달라요';

  @override
  String get answerReport_other => '기타';

  @override
  String get answerReport_detail => '더 알려 주실 내용을 적어 주세요 (선택)';

  @override
  String get answerReport_detailRequired => '무엇이 문제인지 적어 주세요';

  @override
  String get answerReport_noteAnswer =>
      '보내면 이 답과 앞의 질문을 운영자가 읽고 확인해요. 이름이나 연락처 같은 개인정보는 적지 말아 주세요.';

  @override
  String get answerReport_notePhoto =>
      '보내면 이 결과를 운영자가 읽고 확인해요. 이름이나 연락처 같은 개인정보는 적지 말아 주세요.';

  @override
  String get answerReport_send => '신고하기';

  @override
  String get answerReport_sent => '신고를 받았어요. 확인할게요';

  @override
  String get answerReport_limit => '오늘은 더 신고할 수 없어요. 내일 다시 알려 주세요';

  @override
  String get answerReport_failed => '보내지 못했어요. 잠시 뒤 다시 시도해 주세요';

  @override
  String streak_days(int count) {
    return '$count일째';
  }

  @override
  String get streak_gained => '+1';

  @override
  String streak_birdsToday(int total, int done) {
    return '오늘 $total마리 중 $done마리 기록';
  }

  @override
  String get streak_start => '오늘 기록하면 연속 기록이 시작돼요';

  @override
  String streak_best(int count) {
    return '최고 기록 $count일';
  }

  @override
  String get streak_milestoneWeek => '7일 연속 기록했어요! 일주일이 쌓였어요';

  @override
  String get streak_milestoneMonth => '30일 연속 기록했어요! 한 달이 쌓였어요';

  @override
  String streak_milestone(int count) {
    return '$count일 연속 기록했어요!';
  }

  @override
  String get streak_rule =>
      '체중을 잰 그날 바로 기록해야 이어져요. 지난 날짜를 나중에 채우면 기록은 남지만 연속 기록에는 들어가지 않아요.';

  @override
  String get streak_startedAfterUpdate =>
      '업데이트하기 전 기록은 언제 입력했는지 알 수 없어 세지 않았어요. 기록은 그대로 남아 있어요.';

  @override
  String streak_dayCounted(String day) {
    return '$day 기록함';
  }

  @override
  String streak_dayNotCounted(String day) {
    return '$day 연속 기록 없음';
  }

  @override
  String get shelter_name => 'Lopi 쉼터';

  @override
  String shelter_nameWithCode(String code) {
    return 'Lopi 쉼터 · $code';
  }

  @override
  String get shelter_introTitle => '들어가 쉬기만 하면\n체중이 기록돼요';

  @override
  String get shelter_introHandsFree => '손대지 않아도 들어갈 때마다 재요';

  @override
  String get shelter_introManyBirds => '여러 마리면 체중으로 구분하고, 헷갈리면 물어봐요';

  @override
  String get shelter_introCarry => '병원 갈 땐 닫아서 그대로 들고 가요';

  @override
  String get shelter_introConnect => '이미 있어요 · 연결하기';

  @override
  String shelter_progress(int step, int total) {
    return '$total단계 중 $step단계';
  }

  @override
  String get shelter_prepareTitle => '허브 전원 버튼을\n3초 눌러 주세요';

  @override
  String get shelter_prepareBody => '초록 불 세 개가 깜박이면 준비됐어요';

  @override
  String get shelter_prepareCharge => '배터리가 없으면 USB-C로 충전하면서 해도 돼요';

  @override
  String get shelter_prepareDone => '불이 깜박여요';

  @override
  String get shelter_searchTitle => '가까이 있는 Lopi 쉼터를\n찾고 있어요';

  @override
  String get shelter_searchGiveUp => '찾지 못했어요';

  @override
  String get shelter_notFoundTitle => 'Lopi 쉼터가\n보이지 않아요';

  @override
  String get shelter_notFoundLights => '초록 불이 깜박이나요';

  @override
  String get shelter_notFoundBluetooth => '휴대폰 블루투스가 켜져 있나요';

  @override
  String get shelter_notFoundNear => '허브와 1m 안에 있나요';

  @override
  String get shelter_searchAgain => '다시 찾기';

  @override
  String get shelter_foundTitle => '가까이 있는 쉼터를 찾았어요';

  @override
  String get shelter_connect => '연결';

  @override
  String get shelter_errorTaken =>
      '다른 계정에 등록된 쉼터예요. 그 계정에서 연결을 끊은 뒤 다시 시도해 주세요';

  @override
  String get shelter_errorConnect => '쉼터를 연결하지 못했어요. 인터넷과 쉼터를 확인하고 다시 시도해 주세요';

  @override
  String get shelter_wifiTitle => '집 와이파이에 연결해요';

  @override
  String get shelter_wifiBody => '휴대폰이 없을 때도 기록이 올라가요';

  @override
  String get shelter_wifiUnsupported => '연결 안 돼요';

  @override
  String get shelter_wifi5GHz => '5GHz 와이파이에는 연결되지 않아요';

  @override
  String get shelter_wifiNone => '쉼터가 와이파이를 찾지 못했어요';

  @override
  String shelter_wifiPasswordTitle(String network) {
    return '$network 비밀번호';
  }

  @override
  String get shelter_wifiPasswordHint => '와이파이 비밀번호';

  @override
  String get shelter_wifiPasswordPrivacy => '비밀번호는 쉼터에만 전해요. 앱이나 서버에 저장하지 않아요';

  @override
  String get shelter_errorWifiPassword => '비밀번호를 확인해 주세요';

  @override
  String get shelter_errorWifi => '와이파이에 연결하지 못했어요. 다시 시도해 주세요';

  @override
  String get shelter_installTitle => '새장 천장에 걸어 주세요';

  @override
  String get shelter_installScrew => '허브 고정 나사를 단단히 조였어요';

  @override
  String get shelter_installWire => '와이어 길이를 맞췄어요';

  @override
  String get shelter_installOpening => '입구가 열린 쪽(띠 0°)으로 돌려 두었어요';

  @override
  String get shelter_installDone => '다 했어요';

  @override
  String get shelter_zeroTitle => '쉼터를 비워 두고\n잠시 기다려 주세요';

  @override
  String get shelter_zeroBody => '빈 쉼터 무게를 0으로 맞춰요';

  @override
  String get shelter_zeroNotEmptyTitle => '쉼터 안에\n무언가 있어요';

  @override
  String get shelter_zeroNotEmptyBody => '새와 장난감을 꺼내고 다시 맞춰 주세요';

  @override
  String get shelter_zeroFailedTitle => '영점을 맞추지 못했어요';

  @override
  String get shelter_zeroFailedBody => '쉼터가 흔들리지 않는지, 가까이 있는지 확인해 주세요';

  @override
  String get shelter_zeroRetry => '다시 맞추기';

  @override
  String get shelter_zeroDoneTitle => '영점을 맞췄어요';

  @override
  String get shelter_next => '다음';

  @override
  String get shelter_birdsTitle => '이 쉼터에 들어갈\n새를 골라 주세요';

  @override
  String shelter_birdWeight(String weight) {
    return '최근 ${weight}g';
  }

  @override
  String get shelter_birdNoWeight => '아직 체중 기록이 없어요';

  @override
  String get shelter_birdsHint => '여러 마리면 최근 체중으로 구분해요. 헷갈리면 물어볼게요';

  @override
  String get shelter_birdsDone => '완료';

  @override
  String get shelter_errorBirds => '저장하지 못했어요. 다시 시도해 주세요';

  @override
  String get shelter_doneTitle => '이제 들어가 쉬기만 하면\n체중이 기록돼요';

  @override
  String get shelter_doneBody => '처음 며칠은 손으로 잰 체중과 비교해 보세요';

  @override
  String get shelter_toRecords => '기록 탭으로';

  @override
  String get shelter_hintIntro => '쉼터에 앉으면 체중이 자동으로 기록돼요';

  @override
  String shelter_hintMeasured(String time, String weight) {
    return '$time · Lopi 쉼터가 ${weight}g을 쟀어요';
  }

  @override
  String get shelter_hintNotYet => '오늘은 아직 Lopi 쉼터에 들어가지 않았어요';

  @override
  String get shelter_myDevices => '내 기기';

  @override
  String get shelter_addDevice => 'Lopi 쉼터 연결';

  @override
  String get shelter_setupUnfinished => '설정을 마치지 않았어요';

  @override
  String get shelter_virtualTitle => '가상 쉼터 시험';

  @override
  String get shelter_virtualBody => '실제 기기가 아니에요. 보낸 체중은 이 새의 기록에 그대로 남아요';

  @override
  String get shelter_virtualSit => '새가 들어갔다고 하기';

  @override
  String get shelter_virtualSaved => '체중이 기록됐어요';

  @override
  String get shelter_virtualWaiting => '받았지만 어느 새인지 정하지 못했어요';

  @override
  String get shelter_virtualIgnored => '쓸 수 없는 값이라 저장하지 않았어요';

  @override
  String get shelter_virtualQueued => '보내지 못했어요. 다음에 다시 보내요';

  @override
  String get shelter_notRegistered => '이 기기의 연결이 끊겼어요. 다시 연결해 주세요';

  @override
  String get terms_consentTitle => '서비스 이용에 동의해 주세요';

  @override
  String get terms_changedTitle => '약관이 바뀌었어요. 다시 동의해 주세요';

  @override
  String get terms_agreeAndContinue => '동의하고 계속하기';

  @override
  String get nickname_title => '친구에게 보일\n이름을 정해 주세요';

  @override
  String get nickname_note => '나중에 바꿀 수 있어요';

  @override
  String get shelterAsk_title => 'Lopi 쉼터가 있나요?';

  @override
  String get shelterAsk_body => '새장에 걸어 두면 들어갈 때마다\n체중을 자동으로 기록해 드려요';

  @override
  String get shelterAsk_yes => '있어요 · 지금 연결하기';

  @override
  String get shelterAsk_later => '나중에 할게요';

  @override
  String get reminderPrompt_title => '내일도 잊지 않게 알려 드릴까요?';

  @override
  String get reminderPrompt_denied => '시간을 저장했어요. 알림을 받으려면 휴대폰 설정에서 알림을 켜 주세요';

  @override
  String profile_streak(int current, int best) {
    return '연속 $current일 · 최고 $best일';
  }

  @override
  String get profile_birds => '나의 새';

  @override
  String get profile_addBird => '새 추가';

  @override
  String get profile_birdsLoadFailed => '새를 불러오지 못했어요';

  @override
  String get profile_accountLoadFailed => '내 정보를 불러오지 못했어요';

  @override
  String get profile_noNickname => '이름을 정해 주세요';

  @override
  String birdAge_days(int days) {
    return '생후 $days일';
  }

  @override
  String get birdAge_underMonth => '1개월 미만';

  @override
  String birdAge_months(int months) {
    return '$months개월';
  }

  @override
  String birdAge_years(int years) {
    return '$years살';
  }

  @override
  String birdAge_yearsUpTo(int years) {
    return '$years살 이하';
  }

  @override
  String birdAge_yearsBetween(int from, int to) {
    return '$from~$to살';
  }

  @override
  String birdAge_yearsOrMore(int years) {
    return '$years살 이상';
  }

  @override
  String get profileEdit_title => '프로필 수정';

  @override
  String get profileEdit_photo => '사진';

  @override
  String get profileEdit_changePhoto => '사진 바꾸기';

  @override
  String get profileEdit_photoNote => '사진은 이 휴대폰에만 저장돼요';

  @override
  String get profileEdit_photoFailed => '사진을 저장하지 못했어요';

  @override
  String get profileEdit_name => '이름';

  @override
  String get profileEdit_saved => '저장했어요';

  @override
  String get settings_title => '설정';

  @override
  String get settings_groupAccount => '계정';

  @override
  String get settings_groupNotifications => '알림';

  @override
  String get settings_groupRecords => '기록';

  @override
  String get settings_groupApp => '앱';

  @override
  String get settings_groupHelp => '도움';

  @override
  String get settings_groupLegal => '약관';

  @override
  String get settings_language => '언어';

  @override
  String get settings_languageDevice => '기기 설정 따르기';

  @override
  String get settings_contact => '문의하기';

  @override
  String settings_contactCopied(String email) {
    return '메일 앱을 열 수 없어 주소를 복사했어요\n$email';
  }

  @override
  String get settings_usageStats => '이용 통계 보내기';

  @override
  String get settings_usageStatsHint => '앱을 고치는 데 쓰고, 이름이나 기록은 보내지 않아요';

  @override
  String get settings_version => '버전';

  @override
  String get logout_title => '로그아웃할까요?';

  @override
  String get logout_message => '다시 로그인하면 기록을 그대로 불러와요.';

  @override
  String logout_unsent(int count) {
    return '아직 보내지 못한 기록이 $count개 있어요. 이 휴대폰에 두었다가 이 계정으로 다시 로그인하면 보내요. 그 전에 앱을 지우면 사라져요.';
  }

  @override
  String get logout_noWayBack =>
      '지금 로그아웃하면 이 앱에서 다시 로그인할 방법이 없어요. 먼저 ‘연결된 계정’에서 Apple이나 Google을 연결해 주세요.';

  @override
  String get linkedAccounts_title => '연결된 계정';

  @override
  String get linkedAccounts_email => '이메일';

  @override
  String get linkedAccounts_linked => '연결됨';

  @override
  String get linkedAccounts_link => '연결';

  @override
  String get linkedAccounts_unlink => '연결 끊기';

  @override
  String get linkedAccounts_lastMethod => '로그인 방법이 하나뿐이면 연결을 끊을 수 없어요';

  @override
  String get linkedAccounts_none =>
      '지금은 이 앱에서 다시 로그인할 방법이 없어요. Apple이나 Google을 연결해 두세요.';

  @override
  String linkedAccounts_linkDone(String provider) {
    return '$provider 계정을 연결했어요';
  }

  @override
  String linkedAccounts_unlinkTitle(String provider) {
    return '$provider 연결을 끊을까요?';
  }

  @override
  String linkedAccounts_unlinkMessage(String provider) {
    return '이 $provider 계정으로는 더 로그인할 수 없고, 다른 기기에서는 로그아웃돼요. 기록은 그대로 남아요.';
  }

  @override
  String linkedAccounts_unlinkDone(String provider) {
    return '$provider 연결을 끊었어요';
  }

  @override
  String linkedAccounts_otherUser(String provider) {
    return '다른 사용자가 이미 연결한 $provider 계정이에요';
  }

  @override
  String get faq_weightQ => '체중은 어디서 기록해요?';

  @override
  String get faq_weightA =>
      '기록 탭의 ‘체중 기록하기’ 버튼을 누르면 바로 입력할 수 있어요. 상단에서 기록할 새를 바꿀 수 있어요.';

  @override
  String get faq_photoLimitQ => '사진 확인에 횟수 제한이 있어요?';

  @override
  String get faq_photoLimitA =>
      '한 달에 쓸 수 있는 횟수가 정해져 있어요. 다 쓰면 화면에서 알려 드리고, 매달 1일에 횟수가 다시 채워져요.';

  @override
  String get faq_answerQ => '앵박사의 답은 얼마나 정확해요?';

  @override
  String get faq_answerA =>
      '앵박사의 답은 참고용이고 진단을 대신하지 않아요. 새의 건강이 걱정되면 꼭 수의사와 상담해 주세요.';

  @override
  String get faq_editQ => '기록을 고치거나 지우려면?';

  @override
  String get faq_editA =>
      '기록 탭의 ‘캘린더’에서 날짜를 누르고 아래 시트를 위로 올린 뒤, 체중·사료·메모 오른쪽의 ‘···’에서 수정하거나 지울 수 있어요. 캘린더는 그 새의 오늘 체중을 재면 열려요. 지운 기록은 되돌릴 수 없어요.';

  @override
  String get faq_exportQ => '기록을 파일로 받을 수 있어요?';

  @override
  String get faq_exportA =>
      '설정의 ‘기록 내보내기’에서 엑셀이나 CSV 파일로 받을 수 있어요. 병원에 보여 줄 최근 30일 요약은 기록 탭의 ‘캘린더’에 있는 ‘병원 방문 요약’에서 링크로 보낼 수 있어요.';

  @override
  String get faq_deleteBirdQ => '새를 삭제하면 기록은 어떻게 돼요?';

  @override
  String get faq_deleteBirdA =>
      '해당 새의 체중·사료·사진 기록이 모두 함께 삭제되며, 삭제 후에는 되돌릴 수 없어요. 연속 기록은 줄지 않아요. 앵박사와 나눈 지난 대화는 남고, 따로 지울 수 있어요.';

  @override
  String get faq_deleteAccountQ => '탈퇴하면 기록은 어떻게 돼요?';

  @override
  String get faq_deleteAccountA =>
      '내 정보와 새의 모든 기록이 서버와 이 휴대폰에서 지워지고 되돌릴 수 없어요. 설정 맨 아래 ‘회원 탈퇴’에서 할 수 있어요.';

  @override
  String get deleteAccount_heading => '탈퇴하면 지워지는 것';

  @override
  String deleteAccount_records(int birds) {
    String _temp0 = intl.Intl.pluralLogic(
      birds,
      locale: localeName,
      other: '새 $birds마리와 모든 기록',
      zero: '모든 기록',
    );
    return '$_temp0';
  }

  @override
  String get deleteAccount_recordsDetail => '체중 · 사료 · 메모 · 사진';

  @override
  String get deleteAccount_chats => '앵박사 대화 기록';

  @override
  String get deleteAccount_chatsDetail => '저장된 상담 전체';

  @override
  String get deleteAccount_streak => '연속 기록';

  @override
  String deleteAccount_streakDetail(int best) {
    return '최고 $best일';
  }

  @override
  String get deleteAccount_account => '내 정보와 설정';

  @override
  String get deleteAccount_accountDetail => '로그인 · 동의 · 알림';

  @override
  String get deleteAccount_shelter => '쉼터 연결';

  @override
  String deleteAccount_shelterDetail(int count) {
    return '$count대';
  }

  @override
  String get deleteAccount_note =>
      '서버와 이 휴대폰에서 모두 지워져요. 아직 보내지 못한 기록도 함께 사라지고, 병원에 공유한 링크도 더는 열리지 않아요.';

  @override
  String get deleteAccount_confirm => '모두 지워지고 되돌릴 수 없다는 걸 확인했어요';

  @override
  String get deleteAccount_action => '탈퇴하기';

  @override
  String get deleteAccount_done => '탈퇴했어요';

  @override
  String get deleteAccount_failed => '탈퇴하지 못했어요. 연결을 확인하고 다시 시도해 주세요';

  @override
  String visitSummary_period(String date) {
    return '최근 30일 · $date 기준';
  }

  @override
  String get visitSummary_weightTitle => '최근 30일 체중';

  @override
  String visitSummary_weightRange(String low, String high) {
    return '최저 ${low}g · 최고 ${high}g';
  }

  @override
  String visitSummary_weightChange(String date, String diff) {
    return '$date보다 ${diff}g';
  }

  @override
  String visitSummary_weightDays(String days) {
    return '$days 기록했어요';
  }

  @override
  String get visitSummary_dailyRule =>
      '하루에 여러 번 잰 날은 직접 잰 마지막 값이에요. 링크에는 잰 값이 모두 보여요.';

  @override
  String get visitSummary_weightNone => '최근 30일 동안 잰 체중이 없어요';

  @override
  String get visitSummary_photosTitle => '사진에서 보이는 점';

  @override
  String get visitSummary_photosNote => '사진은 링크에 들어가지 않아요. 진료받을 때 앱에서 보여 주세요.';

  @override
  String get visitSummary_photosNone => '최근 30일 동안 확인한 사진이 없어요';

  @override
  String get visitSummary_memosTitle => '최근 메모';

  @override
  String visitSummary_memosCount(int count) {
    return '총 $count건';
  }

  @override
  String get visitSummary_memosNone => '최근 30일 동안 남긴 메모가 없어요';

  @override
  String visitSummary_mood(String mood) {
    return '기운: $mood';
  }

  @override
  String visitSummary_unsent(int count) {
    return '아직 전송하지 못한 기록 $count건이 빠져 있어요. 인터넷에 연결되면 링크에도 보여요.';
  }

  @override
  String get visitSummary_loadFailed => '방문 요약을 불러오지 못했어요';

  @override
  String get visitSummary_shareNotice =>
      '링크를 받은 사람은 누구나 7일 동안 새의 이름·종·나이·성별, 날짜별 체중, 사진 확인 결과, 메모를 볼 수 있어요. 메모는 적은 그대로 보이고 보호자 정보는 넣지 않아요. 보낸 링크는 취소할 수 없어요.';

  @override
  String visitSummary_shareText(String name) {
    return '$name 병원 방문 요약 · 7일 동안 열려요';
  }

  @override
  String get export_title => '기록 내보내기';

  @override
  String get export_birds => '새 (여러 마리 선택 가능)';

  @override
  String get export_period => '기간';

  @override
  String get export_periodAll => '전체';

  @override
  String export_periodAllDates(String dates) {
    return '전체 ($dates)';
  }

  @override
  String get export_period30 => '최근 30일';

  @override
  String get export_periodCustom => '직접 고르기';

  @override
  String get export_start => '첫날';

  @override
  String get export_end => '마지막 날';

  @override
  String get export_items => '포함 항목';

  @override
  String get export_photo => '사진 확인 결과';

  @override
  String get export_format => '파일 형식';

  @override
  String get export_xlsx => '엑셀(.xlsx)';

  @override
  String get export_rowNote =>
      '새 한 마리의 하루가 한 줄이에요. 체중을 여러 번 잰 날은 직접 잰 마지막 값이 들어가요.';

  @override
  String get export_create => '파일 만들기';

  @override
  String get export_creating => '파일을 만들고 있어요';

  @override
  String export_created(String format) {
    String _temp0 = intl.Intl.selectLogic(format, {
      'xlsx': '엑셀',
      'other': 'CSV',
    });
    return '$_temp0 파일을 만들었어요 · 공유 창으로 이동해요';
  }

  @override
  String get export_none => '고른 조건에 맞는 기록이 없어요. 기간이나 항목을 바꿔 보세요.';

  @override
  String get export_tooMany => '기록이 너무 많아요. 새나 기간을 나눠서 만들어 주세요.';

  @override
  String get export_unsentTitle => '아직 전송하지 못한 기록이 있어요';

  @override
  String export_unsentMessage(int count) {
    return '기록 $count건이 파일에 반영되지 않아요. 인터넷에 연결되면 저절로 전송돼요.';
  }

  @override
  String get export_unsentConfirm => '그래도 만들기';

  @override
  String shelter_hintAsk(String what) {
    return '쉼터에 오른 새가 누구였나요? · $what';
  }

  @override
  String shelter_hintBattery(int percent) {
    return 'Lopi 쉼터 배터리 $percent% · 충전해 주세요';
  }

  @override
  String get shelter_hintDisconnected => 'Lopi 쉼터와 연결이 끊겼어요';

  @override
  String get shelter_today => '오늘';

  @override
  String get shelter_askTitle => '쉼터에 오른 새가 누구였나요?';

  @override
  String shelter_askUnlike(String what, String name, String weight) {
    return '$what (평소 $name ${weight}g과 달라요)';
  }

  @override
  String shelter_askAlike(String what, String names) {
    return '$what ($names의 평소 체중이 비슷해요)';
  }

  @override
  String shelter_twoBirds(String first, String second) {
    return '$first $second';
  }

  @override
  String shelter_askCount(String date, int count) {
    return '$date · $count번 쟀어요';
  }

  @override
  String get shelter_askPick => '여러 마리가 섞였으면 한 새의 것만 골라 나누어 답해 주세요';

  @override
  String shelter_usualWeight(String weight) {
    return '평소 ${weight}g';
  }

  @override
  String get shelter_noRecentWeight => '최근 체중 없음';

  @override
  String get shelter_askNone => '이 중에 없어요';

  @override
  String get shelter_askNoneBody => '이번 측정에서 뺄게요';

  @override
  String shelter_answered(String name) {
    return '$name 기록에 넣었어요';
  }

  @override
  String shelter_moved(String name) {
    return '$name 기록으로 옮겼어요';
  }

  @override
  String get shelter_restored => '이 측정을 다시 넣었어요';

  @override
  String get shelter_restoredAsk => '다시 넣었어요. 어느 새였는지 골라 주세요';

  @override
  String get shelter_alreadyChanged => '다른 곳에서 이미 정리한 측정이에요';

  @override
  String get shelter_move => '다른 새로 옮기기';

  @override
  String get shelter_moveTitle => '누구의 측정이었나요?';

  @override
  String get shelter_restore => '다시 넣기';

  @override
  String shelter_todayTitle(String name) {
    return '오늘 쉼터 측정 · $name';
  }

  @override
  String shelter_mainShelter(String time) {
    return '대표 · $time 가장 먼저 잰 안정 값';
  }

  @override
  String get shelter_mainManual => '대표 · 직접 잰 값';

  @override
  String get shelter_todayWeight => '오늘 체중';

  @override
  String get shelter_excludedLabel => '뺀 측정';

  @override
  String get shelter_noneOfBirds => '어느 새도 아님';

  @override
  String get shelter_weighAgain => '손으로 다시 재기';

  @override
  String get shelter_openDay => '이날 기록 전체 보기';

  @override
  String get shelter_readings => '쉼터 측정';

  @override
  String shelter_readingsWaiting(int count) {
    return '물어볼 측정 $count건';
  }

  @override
  String get shelter_readingsEmpty => '최근 30일 동안 잰 값이 없어요';

  @override
  String get shelter_readingsFailed => '쉼터 측정을 불러오지 못했어요';

  @override
  String get shelter_connected => '연결됨';

  @override
  String shelter_battery(int percent) {
    return '배터리 $percent%';
  }

  @override
  String shelter_batteryLow(int percent) {
    return '배터리 $percent% · 충전해 주세요';
  }

  @override
  String get shelter_connectionLost => '연결이 끊겼어요';

  @override
  String shelter_todayCount(int count) {
    return '오늘 $count번 측정';
  }

  @override
  String shelter_lastSeen(String time) {
    return '마지막 연락 $time';
  }

  @override
  String get shelter_chargeSoon => '배터리가 부족해요. USB-C로 충전해 주세요';

  @override
  String get shelter_reconnectHelp =>
      '허브의 전원과 배터리, 집 인터넷을 확인해 주세요. 쉼터가 가진 측정은 다시 연결되면 들어와요';

  @override
  String get shelter_whichBirds => '어느 새가 쓰나요';

  @override
  String get shelter_zeroAgain => '영점 다시 맞추기';

  @override
  String get shelter_alerts => '쉼터 알림';

  @override
  String get shelter_alertsBody => '누구인지 물어볼 때와 배터리가 부족할 때 알려요';

  @override
  String get shelter_unlink => '연결 해제';

  @override
  String get shelter_unlinkTitle => '쉼터 연결을 끊을까요?';

  @override
  String get shelter_unlinkBody => '지금까지의 체중 기록은 그대로 남아요.';

  @override
  String shelter_unlinkWaiting(int count) {
    return '누구인지 아직 고르지 않은 측정 $count개는 기록에 들어가지 않아요.';
  }

  @override
  String get shelter_unlinkAction => '끊기';

  @override
  String get shelter_unlinked => '쉼터 연결을 끊었어요';

  @override
  String get shelter_changeFailed => '바꾸지 못했어요. 인터넷 연결을 확인하고 다시 시도해 주세요';

  @override
  String get shelter_carryTitle => '들고 나가도 괜찮나요?';

  @override
  String get shelter_carryBody =>
      '입구를 닫고 그대로 들고 나가도 돼요. 이동하는 동안에는 무게가 흔들려 기록되지 않을 수 있어요. 다시 걸어 두면 영점을 맞춰 주세요.';

  @override
  String get shelter_info => '기기 정보';

  @override
  String get shelter_infoSerial => '일련번호';

  @override
  String get shelter_infoFirmware => '펌웨어';

  @override
  String get shelter_infoUnknown => '아직 몰라요';

  @override
  String get shelter_virtualBattery => '배터리 바꾸고 상태 보내기';

  @override
  String get shelter_virtualSent => '상태를 보냈어요';

  @override
  String get shelter_virtualNotSent => '상태를 보내지 못했어요';

  @override
  String get hospital_find => '조류 병원 찾기';

  @override
  String get hospital_title => '조류 진료 병원';

  @override
  String get hospital_nearMe => '내 주변';

  @override
  String get hospital_regionAll => '전국';

  @override
  String hospital_region(String region) {
    String _temp0 = intl.Intl.selectLogic(region, {
      'seoul': '서울',
      'gyeonggi': '경기',
      'incheon': '인천',
      'gangwon': '강원',
      'chungbuk': '충북',
      'chungnam': '충남',
      'daejeon': '대전',
      'sejong': '세종',
      'jeonbuk': '전북',
      'jeonnam': '전남',
      'gwangju': '광주',
      'gyeongbuk': '경북',
      'gyeongnam': '경남',
      'daegu': '대구',
      'ulsan': '울산',
      'busan': '부산',
      'jeju': '제주',
      'beijing': '베이징',
      'tianjin': '톈진',
      'shenyang': '선양',
      'zhengzhou': '정저우',
      'nanjing': '난징',
      'suzhou': '쑤저우',
      'shanghai': '상하이',
      'hangzhou': '항저우',
      'wuhan': '우한',
      'chengdu': '청두',
      'guangzhou': '광저우',
      'dongguan': '둥관',
      'hongkong': '홍콩',
      'taipei': '타이베이',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String hospital_regionChip(String region) {
    return '지역: $region';
  }

  @override
  String get hospital_regionTitle => '어느 지역에서 찾을까요?';

  @override
  String get hospital_regionPick => '지역 고르기';

  @override
  String hospital_regionCount(String region, String count) {
    return '$region $count';
  }

  @override
  String hospital_sortDistance(int count) {
    return '가까운 순 · $count곳';
  }

  @override
  String hospital_sortName(int count) {
    return '이름순 · $count곳';
  }

  @override
  String get hospital_locationTitle => '가까운 병원부터 볼까요?';

  @override
  String get hospital_locationReason =>
      '내 위치에서 병원까지의 거리를 계산하고 지도에 내 위치를 보여 줄 때만 써요. 위치는 저장하거나 Perch Care 서버로 보내지 않아요. 지도를 열면 화면에 보이는 지역이 네이버로 전달돼서, 내가 있는 동네를 네이버가 짐작할 수 있어요.';

  @override
  String get hospital_locationShort => '가까운 병원부터 보여 드려요';

  @override
  String get hospital_locationUse => '내 위치로 찾기';

  @override
  String get hospital_locating => '내 위치를 찾고 있어요…';

  @override
  String get hospital_locationDenied => '위치 없이도 지역을 고르면 찾을 수 있어요';

  @override
  String get hospital_locationBlocked =>
      '위치 권한이 꺼져 있어요. 지역을 골라 찾거나 휴대폰 설정에서 켜 주세요';

  @override
  String get hospital_locationOff => '휴대폰의 위치 기능이 꺼져 있어요. 지역을 골라 찾거나 위치를 켜 주세요';

  @override
  String get hospital_locationNotFound => '내 위치를 찾지 못했어요. 지역을 골라 찾아 주세요';

  @override
  String get hospital_openSettings => '설정 열기';

  @override
  String get hospital_nearbyEmptyTitle => '50km 안에서 찾은 병원이 없어요';

  @override
  String get hospital_nearbyEmptyBody => '지역을 골라 다른 병원을 찾아보세요.';

  @override
  String get hospital_nearRegions => '가까운 지역의 병원';

  @override
  String hospital_unlocated(int count) {
    return '다른 지역에 병원이 $count곳 더 있어요. 지역을 골라 보세요.';
  }

  @override
  String get hospital_regionEmpty => '이 지역에는 등록된 조류 진료 병원이 없어요';

  @override
  String get hospital_listEmpty => '등록된 병원이 없어요';

  @override
  String get hospital_loadFailed => '병원 목록을 불러오지 못했어요';

  @override
  String get hospital_refreshFailed => '새로 불러오지 못했어요. 잠시 뒤 다시 시도해 주세요';

  @override
  String hospital_distanceMeters(String value) {
    return '${value}m';
  }

  @override
  String hospital_distanceKm(String value) {
    return '${value}km';
  }

  @override
  String hospital_distanceAbout(String distance) {
    return '약 $distance';
  }

  @override
  String get hospital_distanceUnder => '1km 안쪽';

  @override
  String get hospital_distanceNote => '거리는 직선거리예요. 실제로 가는 길은 더 멀 수 있어요.';

  @override
  String get hospital_open => '진료 중';

  @override
  String get hospital_onBreak => '휴게 시간';

  @override
  String get hospital_closed => '진료 종료';

  @override
  String get hospital_closedToday => '오늘 휴진';

  @override
  String hospital_opensAt(String time) {
    return '$time부터';
  }

  @override
  String hospital_tomorrowAt(String time) {
    return '내일 $time';
  }

  @override
  String hospital_range(String start, String end) {
    return '$start – $end';
  }

  @override
  String hospital_nextDay(String time) {
    return '다음 날 $time';
  }

  @override
  String get hospital_midnight => '자정';

  @override
  String get hospital_allDay => '24시간';

  @override
  String hospital_breakRange(String range) {
    return '휴게 $range';
  }

  @override
  String get hospital_holiday => '오늘은 공휴일이에요';

  @override
  String hospital_confirmedOn(String date) {
    return '$date에 병원에 확인했어요';
  }

  @override
  String get hospital_callAhead => '방문 전에 전화로 새 진료가 되는지, 언제 가면 되는지 물어보세요.';

  @override
  String get hospital_nightNo => '밤에는 새를 진료하지 않아요';

  @override
  String get hospital_nightAsk => '야간 새 진료는 전화로 문의';

  @override
  String get hospital_noPhoneBody => '지도에서 병원을 찾아 전화번호를 알아보세요.';

  @override
  String get hospital_call => '전화';

  @override
  String get hospital_callAction => '전화하기';

  @override
  String get hospital_directions => '길찾기';

  @override
  String hospital_callFailed(String phone) {
    return '전화 앱을 열 수 없어요. 번호는 $phone이에요';
  }

  @override
  String get hospital_detailTitle => '병원 정보';

  @override
  String get hospital_detailMissing => '지금은 볼 수 없는 병원이에요';

  @override
  String get hospital_todayHours => '오늘 진료 시간';

  @override
  String get hospital_hoursUnknownBody => '방문 전에 진료 시간을 알아봐 주세요.';

  @override
  String get hospital_hoursHospitalOnly => '병원 전체 시간이에요. 새를 보는 시간은 다를 수 있어요.';

  @override
  String get hospital_hoursBird => '새를 진료하는 시간 기준이에요';

  @override
  String get hospital_address => '주소';

  @override
  String get hospital_addressPartial => '지도에서 병원 이름으로 찾아보세요';

  @override
  String get hospital_copy => '복사';

  @override
  String get hospital_copied => '한국어 이름과 주소를 복사했어요';

  @override
  String get hospital_phone => '전화번호';

  @override
  String get hospital_showDriver => '기사님께 보여 주기';

  @override
  String get hospital_showDriverBody => '한국어 이름과 주소예요. 택시 기사에게 이 화면을 보여 주세요.';

  @override
  String get hospital_visitSummary => '병원 방문 요약 보여 주기';

  @override
  String get hospital_mapTitle => '어떤 지도로 길찾기를 열까요?';

  @override
  String get hospital_mapKakao => '카카오맵으로 열기';

  @override
  String get hospital_mapNaver => '네이버지도로 열기';

  @override
  String get hospital_mapKakaoWeb => '카카오맵 웹으로 열기';

  @override
  String get hospital_mapNaverWeb => '네이버지도 웹으로 열기';

  @override
  String get hospital_mapSearchNote => '병원 이름과 주소로 검색해요. 찾은 곳이 맞는지 봐 주세요.';

  @override
  String get hospital_mapFailed => '지도를 열지 못했어요';

  @override
  String get hospital_linkFailed => '링크를 열지 못했어요';

  @override
  String get hospital_report => '틀린 정보 알리기';

  @override
  String get hospital_reportTitle => '무엇이 다른가요?';

  @override
  String get hospital_reportPhone => '전화번호';

  @override
  String get hospital_reportHours => '진료 시간';

  @override
  String get hospital_reportAddress => '주소';

  @override
  String get hospital_reportNoBirds => '새를 진료하지 않아요';

  @override
  String get hospital_reportClosed => '문을 닫았거나 옮겼어요';

  @override
  String get hospital_reportOther => '기타';

  @override
  String get hospital_reportDetail => '아는 내용을 적어 주세요 (선택)';

  @override
  String get hospital_reportDetailRequired => '무엇이 다른지 적어 주세요';

  @override
  String get hospital_reportNote =>
      '보낸 내용은 운영자가 병원에 확인한 뒤 고쳐요. 이름이나 연락처 같은 개인정보는 적지 말아 주세요.';

  @override
  String get hospital_reportSend => '보내기';

  @override
  String get hospital_reportSent => '알려 주셔서 고마워요. 확인한 뒤 고칠게요';

  @override
  String get hospital_reportLimit => '오늘은 더 보낼 수 없어요. 내일 다시 알려 주세요';

  @override
  String get hospital_reportFailed => '보내지 못했어요. 잠시 뒤 다시 시도해 주세요';

  @override
  String get hospital_sources => '병원 정보 출처';

  @override
  String get hospital_sourceList => '병원 목록';

  @override
  String get hospital_sourceCoordinates => '위치';

  @override
  String get hospital_sourcePhone => '전화번호';

  @override
  String get hospital_sourceModified => '내용을 수정해 사용함';

  @override
  String get birdProfile_more => '새 관리 메뉴';

  @override
  String get birdProfile_noBird => '새를 찾을 수 없어요';

  @override
  String get birdProfile_loadFailed => '새 정보를 불러오지 못했어요';

  @override
  String get birdProfile_genderUnknown => '성별 모름';

  @override
  String birdProfile_stage(String stage) {
    String _temp0 = intl.Intl.selectLogic(stage, {
      'adult': '성체',
      'post_growth': '후속 성장기',
      'rapid_growth': '빠른 성장기',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get birdProfile_records => '기록 · 건강';

  @override
  String birdProfile_weekChange(String change) {
    return '최근 7일 ${change}g';
  }

  @override
  String get birdProfile_weekSame => '최근 7일 그대로예요';

  @override
  String get birdProfile_openRecords => '기록에서 자세히 보기';

  @override
  String birdProfile_monthDays(int days) {
    return '이번 달 $days일 기록';
  }

  @override
  String get birdProfile_photo => '사진 확인';

  @override
  String get birdProfile_photoNone => '아직 사진으로 확인한 적이 없어요';

  @override
  String get birdProfile_photoAll => '지난 사진 결과 모두 보기';

  @override
  String birdProfile_ask(String name) {
    return '$name에 대해 앵박사에게 물어보기';
  }

  @override
  String get birdProfile_foods => '먹는 사료';

  @override
  String get birdProfile_foodsShared => '등록한 사료는 모든 새가 함께 써요';

  @override
  String birdProfile_perGram(String nutrient, String amount) {
    return '1g당 $nutrient $amount';
  }

  @override
  String birdProfile_nutrientLine(
    String nutrient,
    String label,
    String amount,
  ) {
    return '$nutrient $label · 1g당 $amount';
  }

  @override
  String get birdProfile_noNutrients => '적어 둔 성분이 없어요';

  @override
  String get birdProfile_info => '기본 정보';

  @override
  String get birdProfile_species => '종';

  @override
  String get birdProfile_gender => '성별';

  @override
  String get birdProfile_edit => '정보 수정';

  @override
  String get birdProfile_delete => '새 삭제';

  @override
  String foodDelete_title(String name) {
    return '$name 삭제할까요?';
  }

  @override
  String get foodDelete_message => '이 사료를 지워도 지난 기록은 남아 있어요.';

  @override
  String get foodDelete_done => '사료를 삭제했어요';

  @override
  String get foodDelete_failed => '사료를 삭제하지 못했어요. 다시 시도해 주세요';

  @override
  String get birdPhotos_title => '지난 사진 결과';

  @override
  String get birdPhotos_retention =>
      '사진은 확인한 날부터 30일 동안 보관해요. 그 뒤에는 사진이 지워지고 결과만 남아요.';

  @override
  String get birdPhotos_expired => '보관 기간이 지나 결과만 남았어요';

  @override
  String get birdPhotos_notStored => '저장된 사진이 없어요';

  @override
  String get birdPhotos_imageFailed => '사진을 불러오지 못했어요';

  @override
  String get birdPhotos_oldResult => '예전 방식으로 확인한 결과라 날짜와 부위만 보여 드려요';

  @override
  String get birdPhotos_listFailed => '지난 결과를 불러오지 못했어요';

  @override
  String get birdPhotos_ask => '앵박사에게 묻기';

  @override
  String get birdPhotos_deleteTitle => '이 결과를 삭제할까요?';

  @override
  String get birdPhotos_deleteMessage =>
      '사진과 확인 결과가 지워지고 되돌릴 수 없어요.\n\n앵박사와 나눈 지난 대화에는 이 사진에 대한 이야기가 남아요. 대화는 ‘지난 대화’에서 따로 지울 수 있어요.';

  @override
  String get birdPhotos_deleted => '결과를 삭제했어요';

  @override
  String get birdPhotos_deleteFailed => '결과를 삭제하지 못했어요. 다시 시도해 주세요';

  @override
  String get birdEdit_name => '이름';

  @override
  String get birdEdit_unknown => '모름';

  @override
  String get birdEdit_stageNote => '성장 단계는 생일로 자동 계산돼요';

  @override
  String birdDelete_title(String name) {
    return '$name 삭제할까요?';
  }

  @override
  String get birdDelete_message =>
      '체중, 사료 기록, 메모와 기운, 사진과 확인 결과가 모두 지워지고 되돌릴 수 없어요. 보낸 병원 방문 요약 링크도 열리지 않아요.';

  @override
  String get birdDelete_streak => '이 새만 기록한 날도 연속 기록에 그대로 남아요.';

  @override
  String get birdDelete_kept =>
      '등록한 사료는 남아요. 앵박사와 나눈 지난 대화에도 이 새의 이름과 이야기가 남아요. 대화는 ‘지난 대화’에서 따로 지울 수 있어요.';

  @override
  String birdDelete_done(String name) {
    return '$name 삭제했어요';
  }

  @override
  String get birdDelete_failed => '삭제하지 못했어요. 인터넷 연결을 확인하고 다시 시도해 주세요';

  @override
  String get a11y_openBirdProfile => '새 프로필 보기';

  @override
  String get friend_section => '친구';

  @override
  String friend_count(int count) {
    return '친구 $count명';
  }

  @override
  String get friend_noName => '이름 없는 보호자';

  @override
  String get friend_loadFailed => '친구를 불러오지 못했어요';

  @override
  String get friend_emptyTitle => '같이 기록할 친구를 불러보세요';

  @override
  String get friend_emptyBody => '서로의 연속 기록을 응원하며 매일 꾸준히 기록해요';

  @override
  String get friend_invite => '친구 초대하기';

  @override
  String friend_inviteText(String code) {
    return 'Perch Care에서 같이 기록해요! 앱의 프로필 탭에서 ‘친구 추가’를 누르고 내 친구 코드 $code를 입력해 주세요.';
  }

  @override
  String get friend_find => '친구 코드로 찾기';

  @override
  String get friend_add => '친구 추가';

  @override
  String friend_myCode(String code) {
    return '친구 코드 $code';
  }

  @override
  String friend_myCodeBar(String code) {
    return '내 친구 코드 · $code';
  }

  @override
  String get friend_copy => '복사';

  @override
  String get friend_copyCode => '친구 코드 복사';

  @override
  String get friend_codeCopied => '친구 코드를 복사했어요';

  @override
  String get friend_codeLoadFailed => '친구 코드를 불러오지 못했어요';

  @override
  String get friend_changeCode => '내 코드 바꾸기';

  @override
  String get friend_changeCodeTitle => '친구 코드를 바꿀까요?';

  @override
  String get friend_changeCodeBody =>
      '지금 코드로는 더 이상 나를 찾을 수 없어요. 이미 친구인 사람은 그대로예요.';

  @override
  String get friend_changeCodeConfirm => '바꾸기';

  @override
  String get friend_codeChanged => '새 친구 코드로 바꿨어요';

  @override
  String get friend_changeCodeLimit => '오늘은 더 바꿀 수 없어요. 내일 다시 시도해 주세요';

  @override
  String get friend_codeLabel => '친구 코드';

  @override
  String get friend_codeHint => 'PERCH- 뒤 4자리(영문·숫자)를 입력해 주세요';

  @override
  String get friend_clear => '지우기';

  @override
  String get friend_searchResult => '검색 결과';

  @override
  String get friend_notFound => '이 코드로는 찾을 수 없어요. 코드를 다시 확인해 주세요';

  @override
  String get friend_searchLimit => '너무 많이 찾아봤어요. 잠시 뒤에 다시 시도해 주세요';

  @override
  String get friend_searchFailed => '찾지 못했어요. 연결을 확인하고 다시 시도해 주세요';

  @override
  String get friend_searchSelf => '내 친구 코드예요';

  @override
  String get friend_searchAlready => '이미 친구예요';

  @override
  String get friend_requested => '요청 보냄';

  @override
  String friend_requestSent(String name) {
    return '$name님에게 친구 요청을 보냈어요';
  }

  @override
  String friend_requestReceived(String name) {
    return '$name님이 친구 요청을 보냈어요';
  }

  @override
  String get friend_requests => '받은 친구 요청';

  @override
  String get friend_accept => '수락';

  @override
  String get friend_decline => '거절';

  @override
  String friend_accepted(String name) {
    return '$name님과 친구가 됐어요';
  }

  @override
  String get friend_declined => '요청을 거절했어요';

  @override
  String get friend_requestGone => '이미 답했거나 사라진 요청이에요';

  @override
  String get friend_limit => '두 사람 중 한 명의 친구가 가득 찼어요';

  @override
  String get friend_actionFailed => '처리하지 못했어요. 다시 시도해 주세요';

  @override
  String get friend_block => '차단';

  @override
  String friend_blockTitle(String name) {
    return '$name님을 차단할까요?';
  }

  @override
  String get friend_blockBody =>
      '요청을 거절하고, 앞으로 서로 찾거나 요청할 수 없어요. 상대에게는 알리지 않아요.';

  @override
  String get friend_blocked => '차단했어요';

  @override
  String friend_blockedCount(int count) {
    return '차단한 사람 $count명';
  }

  @override
  String get friend_blockedTitle => '차단한 사람';

  @override
  String get friend_unblock => '차단 해제';

  @override
  String get friend_streak => '연속 기록';

  @override
  String friend_days(int count) {
    return '$count일';
  }

  @override
  String get friend_state => '상태';

  @override
  String get friend_stateStable => '안정';

  @override
  String get friend_stateChanged => '변화 있음';

  @override
  String get friend_stateUnknown => '아직 알 수 없어요';

  @override
  String get friend_shareNotice =>
      '친구에게는 연속 기록, 오늘 기록했는지, 대략적인 상태만 공유돼요. 뒤의 두 가지는 설정에서 끌 수 있어요';

  @override
  String get friend_acceptNotice =>
      '수락하면 서로의 연속 기록, 오늘 기록했는지, 대략적인 상태가 보여요. 뒤의 두 가지는 설정에서 끌 수 있어요';

  @override
  String get friend_gone => '친구 목록에 없는 사람이에요';

  @override
  String get faq_friendQ => '친구에게 무엇이 보여요?';

  @override
  String get faq_friendA =>
      '내 이름, 연속 기록 일수, 오늘 기록했는지, 대략적인 상태(안정·변화 있음)만 보여요. 새 이름, 체중 수치, 사진, 메모, 상담 내용은 보이지 않아요. 오늘 기록했는지와 상태는 설정의 ‘친구에게 보이는 것’에서 끌 수 있어요.';

  @override
  String deleteAccount_friends(int count) {
    return '친구 $count명과의 연결';
  }

  @override
  String get deleteAccount_friendsDetail => '친구 코드 포함';

  @override
  String friend_countTogether(int count, int together) {
    return '친구 $count명 · 함께 기록 $together명';
  }

  @override
  String get friend_togetherStart => '함께 연속 기록 시작하기';

  @override
  String get friend_togetherRule => '둘 다 기록한 날만 함께 연속 기록이 쌓여요';

  @override
  String friend_togetherAsked(String name) {
    return '$name님에게 함께하기를 요청했어요';
  }

  @override
  String get friend_togetherWaiting => '요청 보냄 · 수락 대기 중';

  @override
  String friend_togetherReceived(String name) {
    return '$name님이 함께 연속 기록을 하자고 해요';
  }

  @override
  String get friend_togetherReceivedShort => '함께 연속 기록을 하자고 해요';

  @override
  String friend_togetherStarted(String name) {
    return '$name님과 함께 연속 기록을 시작했어요';
  }

  @override
  String get friend_togetherOn => '함께 연속 기록 중';

  @override
  String friend_togetherDay(int count) {
    return '함께 $count일째';
  }

  @override
  String friend_togetherDays(int count) {
    return '함께 $count일';
  }

  @override
  String get friend_poke => '콕 찌르기';

  @override
  String get friend_cheer => '응원';

  @override
  String friend_poked(String name) {
    return '$name님에게 콕! 보냈어요';
  }

  @override
  String get friend_cheered => '응원을 보냈어요';

  @override
  String get friend_oncePerDay => '콕 찌르기와 응원은 하루에 한 번씩 보낼 수 있어요';

  @override
  String friend_recordedToday(String name) {
    return '$name님은 오늘 기록을 마쳤어요';
  }

  @override
  String friend_todayNotShared(String name) {
    return '$name님은 오늘 기록했는지를 공유하지 않아요. 연속 기록은 어제까지 보이고 콕 찌르기는 쓸 수 없어요';
  }

  @override
  String get friendSharing_title => '친구에게 보이는 것';

  @override
  String get friendSharing_state => '상태';

  @override
  String get friendSharing_stateHint =>
      '‘안정’이나 ‘변화 있음’으로 보여요. 끄면 ‘아직 알 수 없어요’로 보여요.';

  @override
  String get friendSharing_today => '오늘 기록했는지';

  @override
  String get friendSharing_todayHint =>
      '끄면 친구가 콕 찌를 수 없어요. 친구에게 보이는 일수와 상태에는 오늘 기록이 다음 날부터 들어가요.';

  @override
  String get friendSharing_notice => '이름과 연속 기록은 언제나 보여요. 바꿔도 친구에게 알림은 가지 않아요.';

  @override
  String get friendSharing_loadFailed => '설정을 불러오지 못했어요';

  @override
  String get friend_greeting => '안부 보내기';

  @override
  String get friend_greetingText => '요즘 어떻게 지내요? 새도 잘 지내는지 궁금해서 연락했어요.';

  @override
  String get friend_more => '더보기';

  @override
  String get friend_unfriend => '친구 끊기';

  @override
  String friend_unfriendTitle(String name) {
    return '$name님과 친구를 끊을까요?';
  }

  @override
  String get friend_unfriendBody => '서로의 연속 기록이 더 이상 보이지 않아요.';

  @override
  String get friend_unfriendBodyTogether =>
      '서로의 연속 기록이 더 이상 보이지 않고, 함께 연속 기록도 끝나요.';

  @override
  String get friend_unfriendConfirm => '끊기';

  @override
  String get friend_unfriended => '친구를 끊었어요';

  @override
  String get friend_blockFriendBody =>
      '친구가 끊기고, 앞으로 서로 찾거나 요청할 수 없어요. 상대에게는 알리지 않아요.';

  @override
  String streak_togetherFriends(int count) {
    return '함께하는 친구 $count명';
  }

  @override
  String get deleteAccount_friendsTogether => '함께 연속 기록 포함';

  @override
  String get emergency_button => '위급해요';

  @override
  String get emergency_title => '위급한 증상인가요?';

  @override
  String get emergency_body => '새가 위급해 보이면 앵박사의 답을 기다리지 말고 바로 조류 병원에 전화해 주세요.';

  @override
  String get emergency_callBefore =>
      '문을 연 병원이라도 새를 보지 않을 수 있어요. 가기 전에 전화해서 지금 새를 볼 수 있는지 꼭 물어보세요.';

  @override
  String get emergency_signsTitle => '이런 증상이면 지금 바로 전화하세요';

  @override
  String get emergency_signs =>
      '숨쉬기 힘들어해요\n피가 멈추지 않아요\n발작하거나 쓰러졌거나 반응이 없어요\n균형을 잃거나 고개가 기울었어요\n바닥에 주저앉아 있거나 횃대에 앉지 못해요\n전혀 먹지 않아요\n삼키지 못해요\n연기나 독성 물질을 들이마셨거나 해로운 것을 먹었어요\n고양이나 개에게 물리거나 할퀴였어요. 상처가 안 보여도요\n떨어지거나 부딪혔어요\n데었어요\n깊은 상처가 있거나 뼈가 부러진 것 같아요\n눈을 다쳤어요\n다리나 날개를 쓰지 못해요\n알을 낳지 못하고 힘을 주고 있어요\n총배설강(배설하는 곳)에서 무언가 빠져나와 있어요\n변이 붉거나 검어요\n변이 없거나 크게 줄었어요\n더워서 헐떡이며 날개를 벌리고 있어요\n손으로 먹이는 새끼의 소낭이 비지 않아요';

  @override
  String get emergency_notListed => '여기에 없어도 걱정되면 전화하세요.';

  @override
  String get emergency_onTheWayTitle => '병원에 가는 동안';

  @override
  String get emergency_onTheWay =>
      '어둡고 조용한 이동장에 두고, 세 면을 수건으로 가려 주세요.\n가슴을 누르지 말고, 되도록 만지지 마세요.\n억지로 먹이거나 물을 넣지 마세요.\n처방받지 않은 약은 주지 마세요.\n상처에 기름진 연고를 바르지 마세요.\n알이 나오게 하려고 기름을 먹이거나 바르지 마세요.';

  @override
  String get hospital_emergency => '응급 진료';

  @override
  String hospital_emergencyCount(int count) {
    return '야간 조류 진료 · $count곳';
  }

  @override
  String get hospital_emergencyNoneBody =>
      '이름에 \'24시\'가 있어도 밤에는 새를 보지 않을 수 있어요. 출발 전에 꼭 전화해서 지금 새를 볼 수 있는지 물어보세요.';

  @override
  String get hospital_emergencyNoPhones => '전체 목록에서 병원을 골라 지도로 전화번호를 찾아보세요.';

  @override
  String hospital_emergencySeeConfirmed(int count) {
    return '다른 지역 $count곳 보기';
  }

  @override
  String hospital_callFirstTitle(int count) {
    return '먼저 전화해 볼 병원 · $count곳';
  }

  @override
  String get hospital_callFirstElsewhere => '다른 지역의 병원을 가까운 순으로 보여 드려요.';

  @override
  String get hospital_showAll => '전체 병원 목록 보기';

  @override
  String get hospital_todayVisit => '오늘 방문';

  @override
  String get hospital_phoneConsult => '전화 상담';

  @override
  String hospital_todayVisitCount(int count) {
    return '오늘 방문할 수 있는 곳 · $count곳';
  }

  @override
  String hospital_phoneConsultCount(int count) {
    return '전화 상담을 하는 곳 · $count곳';
  }

  @override
  String get hospital_todayVisitAsk => '가기 전에 전화해서 새를 진료하는지, 오늘 가도 되는지 물어보세요.';

  @override
  String get hospital_phoneConsultAsk =>
      '전화 상담은 진료를 대신하지 않아요. 새가 위급해 보이면 응급 진료에서 병원을 찾아 주세요.';

  @override
  String hospital_askByPhoneTitle(int count) {
    return '전화로 먼저 물어보세요 · $count곳';
  }

  @override
  String get hospital_visitWalkIn => '예약 없이 갈 수 있어요';

  @override
  String get hospital_visitSameDayCall => '그날 전화하고 갈 수 있어요';

  @override
  String get hospital_visitReservation => '예약이 필요해요';

  @override
  String get hospital_consultYes => '전화로 상담할 수 있어요';

  @override
  String get hospital_consultNo => '전화 상담은 하지 않아요';

  @override
  String get hospital_hospitalOpenOnly => '병원은 진료 시간이에요 · 새 진료는 전화로 문의';

  @override
  String get hospital_nightConfirmed => '야간 조류 진료';

  @override
  String hospital_nightConfirmedOn(String date) {
    return '야간 조류 진료 · $date 병원에 확인';
  }

  @override
  String hospital_nightOutdated(String date) {
    return '야간 조류 진료는 전화로 문의 ($date 기준)';
  }

  @override
  String hospital_listFrom(String time) {
    return '$time에 받은 목록';
  }

  @override
  String hospital_listRefreshing(String time) {
    return '$time에 받은 목록 · 새로 받는 중';
  }

  @override
  String hospital_listOutdated(String time) {
    return '$time에 받은 목록이에요. 새로 받지 못해서 전화번호나 시간이 바뀌었을 수 있어요.';
  }

  @override
  String hospital_outdated(String date) {
    return '$date 기준 정보예요 · 방문 전에 전화해 주세요';
  }

  @override
  String get hospital_outdatedBody =>
      '그사이 바뀌었을 수 있으니, 방문 전에 전화로 새 진료가 되는지와 진료 시간을 물어보세요.';

  @override
  String get hospital_hoursOutdated => '전에 병원에 물어본 시간이에요. 방문 전에 전화해 주세요.';

  @override
  String get hospital_viewMap => '지도';

  @override
  String get hospital_viewList => '목록';

  @override
  String hospital_mapCount(int count) {
    return '조류 진료 $count곳';
  }

  @override
  String get hospital_mapFromNaver =>
      '네이버가 제공하는 지도예요. 지도를 쓰면 화면에 보이는 지역이 네이버로 전달돼요.';

  @override
  String get hospital_mapUnavailable => '지금은 지도를 볼 수 없어서 목록으로 보여 드려요';

  @override
  String get hospital_mapSlow => '지도가 아직 다 나오지 않았어요. 같은 병원을 목록에서 볼 수 있어요.';

  @override
  String hospital_mapUnlocated(int count) {
    return '지도에 없는 병원 $count곳은 목록에서 볼 수 있어요.';
  }

  @override
  String get hospital_mapShowList => '목록으로 보기';

  @override
  String get hospital_mapReader => '병원 지도예요. 화면 읽기를 쓰면 같은 병원을 목록에서 볼 수 있어요.';

  @override
  String get hospital_mapPinClinic => '조류 진료 병원';

  @override
  String get hospital_mapPinCall => '먼저 전화해 볼 병원';

  @override
  String get graph_periodLabel => '그래프 기간';

  @override
  String get graph_week => '주';

  @override
  String get graph_month => '월';

  @override
  String get graph_all => '전체';

  @override
  String graph_dates(String start, String end) {
    return '$start~$end';
  }

  @override
  String graph_datesSpoken(String start, String end) {
    return '$start부터 $end까지';
  }

  @override
  String graph_recorded(int total, int days) {
    return '$total일 중 $days일 기록';
  }

  @override
  String graph_dayCount(int count) {
    return '$count일';
  }

  @override
  String graph_weightTotal(String name, String days) {
    return '$name의 체중 총 $days 기록 중';
  }

  @override
  String graph_weightSpoken(
    String dates,
    String recorded,
    String first,
    String last,
    String low,
    String high,
  ) {
    return '체중 그래프, $dates, $recorded. 처음 ${first}g, 마지막 ${last}g, 가장 낮은 체중 ${low}g, 가장 높은 체중 ${high}g';
  }

  @override
  String get graph_weightEmpty => '이 기간에는 잰 체중이 없어요';

  @override
  String graph_foodAverage(int days, String grams) {
    return '$days일 기록 · 평균 ${grams}g';
  }

  @override
  String graph_foodUnknown(int days) {
    return '모르는 $days일 제외';
  }

  @override
  String get graph_foodOnlyUnknown => '이 기간에는 준 양만 적혀 있어 먹은 양을 알 수 없어요';

  @override
  String get graph_foodEmpty => '이 기간에는 사료 기록이 없어요';

  @override
  String get graph_foodLoading => '사료 기록을 불러오는 중이에요';

  @override
  String get graph_foodFailed => '사료 기록을 다 불러오지 못했어요';

  @override
  String graph_foodSpoken(
    String dates,
    String summary,
    String low,
    String high,
  ) {
    return '사료 그래프, $dates. $summary. 가장 적은 날 ${low}g, 가장 많은 날 ${high}g';
  }

  @override
  String graph_foodSpokenShort(String dates, String summary) {
    return '사료 그래프, $dates. $summary';
  }

  @override
  String graph_needForTrend(int count) {
    return '$count번 더 기록하면 체중 흐름을 볼 수 있어요';
  }

  @override
  String graph_left(int count) {
    return '$count번 남음 · 하루에 여러 번 재도 1번이에요';
  }

  @override
  String graph_reference(String range) {
    return '성체 참고 체중 $range';
  }

  @override
  String graph_referenceTitle(String breed) {
    return '$breed 참고 체중이란?';
  }

  @override
  String get graph_thisBreed => '이 품종';

  @override
  String graph_referenceBody(String range) {
    return '같은 품종 성체에서 알맞다고 보는 체중 범위($range)예요. Perch Care의 품종 체중표에 있는 참고용 값이에요. 성별이나 타고난 몸집에 따라 알맞은 체중이 다를 수 있으니 수의사 상담과 함께 참고해 주세요.';
  }

  @override
  String get graph_referenceGrowing => '자라는 새는 성체의 참고 체중과 비교하지 않아요';

  @override
  String get graph_referenceNone => '품종을 모르거나 체중표에 없어서 참고 체중을 보여 드리지 않아요';

  @override
  String get graph_referenceReview => '이 품종은 참고 체중을 제공하지 않아요';

  @override
  String get graph_referenceAge => '생일이나 대략 나이를 등록하면 성체인 새의 참고 체중을 보여 드려요';

  @override
  String get accuracy_title => '분석 정확도';

  @override
  String get accuracy_low => '낮음';

  @override
  String get accuracy_medium => '보통';

  @override
  String get accuracy_high => '높음';

  @override
  String get accuracy_veryHigh => '매우 높음';

  @override
  String get accuracy_lowHint => '며칠 더 체중을 기록하면 올라가요';

  @override
  String get accuracy_mediumHint => '체중을 이어서 기록하면 더 올라가요';

  @override
  String get accuracy_highHint => '최근 체중 기록이 잘 쌓여 있어요';

  @override
  String get accuracy_veryHighHint => '충분한 체중 기록으로 보고 있어요';

  @override
  String get accuracy_meaning => '기록이 얼마나 충분한지예요. 건강한 정도가 아니에요';

  @override
  String get accuracy_waiting => '지금 기록이 서버에 전해지면 계산해서 보여 드려요';

  @override
  String get graph_weekly => '선은 주 평균';

  @override
  String get hospital_areaKorea => '한국';

  @override
  String get hospital_areaChinese => '중국어권';

  @override
  String get hospital_cityAll => '모든 도시';

  @override
  String get hospital_cityNote =>
      '도시를 누르면 그곳의 병원을 보여 드려요. 숫자는 병원 수예요. 간단히 그린 그림이라 위치와 거리는 실제와 달라요.';

  @override
  String get hospital_openMap => '지도 열기';

  @override
  String get hospital_copyAddress => '주소 복사';

  @override
  String get hospital_copiedLocal => '병원 이름과 주소를 복사했어요';

  @override
  String get hospital_mapOpenTitle => '어떤 지도로 열까요?';

  @override
  String get hospital_mapSearchCity =>
      '병원 이름과 도시로 검색해요. 찾은 곳이 맞는지 주소를 확인해 주세요.';

  @override
  String get hospital_mapAmap => '고덕지도로 열기';

  @override
  String get hospital_mapAmapWeb => '고덕지도 웹으로 열기';

  @override
  String get hospital_mapBaidu => '바이두지도로 열기';

  @override
  String get hospital_mapBaiduWeb => '바이두지도 웹으로 열기';

  @override
  String get hospital_mapApple => 'Apple 지도로 열기';

  @override
  String get hospital_todayHoursLocal => '오늘 진료 시간 (현지 시간)';

  @override
  String get hospital_holidayLocal => '오늘은 현지 공휴일이에요';
}
