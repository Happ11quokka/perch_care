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
  String get common_later => '나중에 하기';

  @override
  String get common_view => '보기';

  @override
  String get common_noData => '데이터가 없습니다';

  @override
  String get common_loading => '로딩 중...';

  @override
  String get common_saveSuccess => '저장되었습니다.';

  @override
  String common_saveError(String error) {
    return '저장 중 오류가 발생했습니다: $error';
  }

  @override
  String get common_collapse => '접기';

  @override
  String common_showAll(int count) {
    return '전체 보기 ($count건)';
  }

  @override
  String get onboarding_title => '만나서 반가워요!';

  @override
  String get onboarding_description =>
      '단순한 기록을 넘어, AI 분석으로 앵무새의\n상태를 더 깊이 이해해 보세요.';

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
  String get account_continueGoogle => 'Google 계정으로 계속하기';

  @override
  String get account_continueApple => 'Apple로 계속하기';

  @override
  String get account_createPassword => '비밀번호 만들기';

  @override
  String get account_otherMethods => '다른 방법 보기';

  @override
  String get login_title => '로그인';

  @override
  String get login_google => 'Google 계정으로 로그인';

  @override
  String get login_apple => 'Apple로 로그인';

  @override
  String get login_email => '이메일로 로그인';

  @override
  String get login_button => '로그인';

  @override
  String get login_notMember => '아직 회원이 아니신가요?';

  @override
  String get login_signup => '회원가입';

  @override
  String get login_saveId => '아이디 저장';

  @override
  String get login_findIdPassword => '아이디/비밀번호 찾기';

  @override
  String get input_email => '이메일';

  @override
  String get input_email_hint => '이메일을 입력해 주세요';

  @override
  String get input_password => '비밀번호';

  @override
  String get input_password_hint => '비밀번호를 입력해 주세요';

  @override
  String get input_name => '이름';

  @override
  String get input_name_hint => '이름을 입력해 주세요';

  @override
  String get dialog_goSignup => '회원가입하기';

  @override
  String get signup_title => '가입하기';

  @override
  String get signup_confirmEmail => '이메일을 확인해 주세요';

  @override
  String get signup_button => '회원가입';

  @override
  String get signup_alreadyMember => '이미 계정이 있으신가요?';

  @override
  String get signup_completeTitle => '회원가입 완료';

  @override
  String get signup_completeMessage => '회원가입이 완료되었습니다!\n로그인 후 서비스를 이용할 수 있습니다.';

  @override
  String get terms_agreeAll => '전체 동의';

  @override
  String get terms_requiredTerms => '[필수] 이용약관';

  @override
  String get terms_requiredPrivacy => '[필수] 개인정보 수집 · 이용';

  @override
  String get terms_optionalMarketing => '[선택] 소식 · 혜택 알림';

  @override
  String get terms_termsOfService => '이용약관';

  @override
  String get terms_privacyPolicy => '개인정보처리방침';

  @override
  String get terms_marketing => '마케팅 정보 수신 동의';

  @override
  String get terms_sectionTitle => '약관 및 정책';

  @override
  String get forgot_title => '비밀번호 찾기';

  @override
  String get forgot_description =>
      '가입 시 사용한 이메일을 입력해 주세요.\n비밀번호 재설정 코드를 보내드립니다.';

  @override
  String get btn_sendCode => '코드 보내기';

  @override
  String get forgot_codeTitle => '코드 입력';

  @override
  String get forgot_codeDescription =>
      '복구 코드가 귀하에게 전달되었습니다.\n전달 받은 코드를 2분안에 입력 하시길 바랍니다.';

  @override
  String forgot_codeSentTo(String destination) {
    return '$destination(으)로 코드를 보냈습니다.';
  }

  @override
  String forgot_timeRemaining(String time) {
    return '코드 입력까지 $time 남았습니다.';
  }

  @override
  String get btn_resendCode => '코드 다시 보내기';

  @override
  String get forgot_newPasswordTitle => '새로운 비밀번호';

  @override
  String get forgot_newPasswordDescription =>
      '새로운 비밀번호를 입력해 주세요,\n이전에 사용하신 비밀번호는 사용 하실 수 없습니다.';

  @override
  String get input_newPassword => '새 비밀번호';

  @override
  String get input_confirmPassword => '비밀번호 재입력';

  @override
  String get password_strength_weak => '약함';

  @override
  String get password_strength_medium => '보통';

  @override
  String get password_strength_strong => '강함';

  @override
  String get btn_resetComplete => '재설정 완료';

  @override
  String get home_monthlyUnit => '매월 단위';

  @override
  String get home_weeklyUnit => '매주 단위';

  @override
  String get home_wciHealthStatus => 'WCI* 건강 상태';

  @override
  String home_updatedAgo(int minutes) {
    return '$minutes분 전에 업데이트됨';
  }

  @override
  String home_updatedHoursAgo(int hours) {
    return '$hours시간 전에 업데이트됨';
  }

  @override
  String home_updatedOnDate(int month, int day) {
    return '$month월 $day일에 업데이트됨';
  }

  @override
  String get home_noUpdateData => '데이터 없음';

  @override
  String home_enterDataPrompt(String petName) {
    return '데이터를 입력해 $petName의';
  }

  @override
  String get home_checkStatus => '상태를 확인해 보세요.';

  @override
  String home_level(int level) {
    return '$level단계';
  }

  @override
  String get home_weight => '체중';

  @override
  String get home_weightHint => '체중을 입력해주세요';

  @override
  String get home_food => '사료';

  @override
  String get home_foodHint => '취식량을 입력해주세요';

  @override
  String get home_water => '수분';

  @override
  String get home_waterHint => '음수량을 입력해주세요';

  @override
  String get home_recordsView => '지난 기록';

  @override
  String get home_recordsViewHint => '달력과 그래프로 봐요';

  @override
  String get home_todayHealthSignal => '오늘의';

  @override
  String get home_healthSignal => '건강 신호';

  @override
  String home_monthFormat(int month) {
    return '$month월';
  }

  @override
  String home_weekFormat(int week) {
    return '$week주';
  }

  @override
  String get wci_level1 => '몸이 가볍고 마른 인상이 강해요.\n식사량이나 컨디션을 한 번 더 살펴보는 게 좋아요.';

  @override
  String get wci_level2 =>
      '갈비뼈가 보이지는 않지만 살짝 만지면 쉽게 느껴져요.\n옆에서 봤을 때 배가 쏙 들어간 부분이 보여요.';

  @override
  String get wci_level3 => '전체적인 체형은 안정적이에요.\n지금 습관을 유지하면서 가볍게 관찰해 주세요.';

  @override
  String get wci_level4 => '몸이 전체적으로 둥글어 보여요.\n식사량과 간식을 한 번 점검해 보세요.';

  @override
  String get wci_level5 => '전체적으로 무거운 인상이 들어요.\n건강을 위해 식단과 활동을 조절하는 것이 좋아요.';

  @override
  String get weight_title => '체중';

  @override
  String get weight_wciHealthStatus => 'WCI 건강 상태';

  @override
  String get weight_inputWeight => '체중 입력';

  @override
  String get weight_inputHint => '예: 58.3';

  @override
  String get weight_formula => '계산 공식';

  @override
  String get weight_formulaText => 'WCI(%) = (현재 체중 - 기준 체중) ÷ 기준 체중 × 100';

  @override
  String get weight_calculation => '계산 과정';

  @override
  String get weight_noData => '데이터가 없습니다.';

  @override
  String get weight_level0Title => 'Level 0';

  @override
  String get weight_level0Desc => '몸무게를 입력해 주세요';

  @override
  String get weight_level1Title => 'Level 1 | 가벼운 상태';

  @override
  String get weight_level1Desc => '몸이 많이 가벼워요. 식사량과 컨디션을 점검해 주세요.';

  @override
  String get weight_level2Title => 'Level 2 | 약간 가벼운 상태';

  @override
  String get weight_level2Desc => '슬림한 편이에요. 현재 습관을 유지하며 관찰하세요.';

  @override
  String get weight_level3Title => 'Level 3 | 이상적인 상태';

  @override
  String get weight_level3Desc => '체중 균형이 가장 좋은 범위에 있어요. 현재 상태를 유지하는 것이 좋아요.';

  @override
  String get weight_level4Title => 'Level 4 | 약간 무거운 상태';

  @override
  String get weight_level4Desc => '몸이 조금 묵직해 보여요. 식사 균형을 점검해 보세요.';

  @override
  String get weight_level5Title => 'Level 5 | 무거운 상태';

  @override
  String get weight_level5Desc => '체중이 많이 늘었어요. 식단과 활동 조절이 필요해요.';

  @override
  String get weight_unitGram => 'g';

  @override
  String get weight_breedRange => '품종별 체중 범위';

  @override
  String weight_breedRangeIdeal(double min, double max) {
    return '이상적: ${min}g - ${max}g';
  }

  @override
  String weight_breedRangeFull(double min, double max) {
    return '범위: ${min}g - ${max}g';
  }

  @override
  String get weightDetail_title => '기록';

  @override
  String get weightDetail_headerLine1 => '꾸준히 기록을 남기며';

  @override
  String weightDetail_headerLine2(String petName) {
    return '$petName 체중 변화를 한 눈에!';
  }

  @override
  String get weightDetail_subLine1 => '지금 바로 기록하고 우리 아이 건강 상태를';

  @override
  String get weightDetail_subLine2 => '편하게 관리해 보세요.';

  @override
  String get weightDetail_toggleWeek => '주';

  @override
  String get weightDetail_toggleMonth => '월';

  @override
  String weightDetail_recordSummary(String petName, int days) {
    return '$petName의 몸무게 총 $days일 기록 중';
  }

  @override
  String weightDetail_yearMonth(int year, int month) {
    return '$year년 $month월';
  }

  @override
  String weightDetail_monthChartLabel(int month) {
    return '$month월';
  }

  @override
  String schedule_dateDisplay(int month, int day, String weekday) {
    return '$month월 $day일 ($weekday)';
  }

  @override
  String get weightDetail_noPet => '활성화된 펫이 없습니다. 펫을 먼저 추가해주세요.';

  @override
  String get weightDetail_noSchedule => '등록된 일정이 없습니다';

  @override
  String get weightDetail_addScheduleHint => '아래 버튼을 눌러 일정을 추가해보세요';

  @override
  String get weightDetail_monthSchedule => '이번 달 일정';

  @override
  String weightDetail_dateSchedule(int month, int day) {
    return '$month월 $day일 일정';
  }

  @override
  String get weightDetail_noScheduleOnDate => '이 날에 등록된 일정이 없습니다';

  @override
  String get weightDetail_noWeightRecord => '이번 달 체중 기록이 없습니다';

  @override
  String weightDetail_monthWeightRecord(int month) {
    return '$month월 체중 기록';
  }

  @override
  String get btn_addRecord => '기록 추가';

  @override
  String get weightDetail_today => '오늘';

  @override
  String get profile_title => '프로필';

  @override
  String get profile_myPets => '나의 반려가족';

  @override
  String get profile_addNewPet => '새로운 아이 등록하기';

  @override
  String get pet_delete => '반려동물 삭제';

  @override
  String get pet_deleteConfirmTitle => '반려동물 삭제';

  @override
  String get pet_deleteConfirmMessage =>
      '이 반려동물을 삭제하시겠습니까? 체중, 사료, 수분 기록 등 모든 관련 데이터가 영구적으로 삭제됩니다.';

  @override
  String get pet_deleteConfirmButton => '삭제';

  @override
  String get profile_socialAccounts => '소셜 계정 연동';

  @override
  String get profile_link => '연동';

  @override
  String get profile_linked => '연동됨';

  @override
  String get profile_notLinked => '미연동';

  @override
  String get profile_unlink => '해제';

  @override
  String get profile_appSupport => '앱 지원';

  @override
  String get profile_rateApp => '앱 평가하기';

  @override
  String get profile_accountManagement => '계정 관리';

  @override
  String get profile_logout => '로그아웃';

  @override
  String get profile_deleteAccount => '회원 탈퇴';

  @override
  String get profile_noSpecies => '종 정보 없음';

  @override
  String get profile_noAge => '나이 정보 없음';

  @override
  String profile_ageFormat(int years, int months, int days) {
    return '$years년 $months개월 $days일';
  }

  @override
  String get dialog_unlinkTitle => '소셜 계정 연동 해제';

  @override
  String dialog_unlinkContent(String provider) {
    return '$provider 계정 연동을 해제하시겠습니까?';
  }

  @override
  String get dialog_logoutTitle => '로그아웃';

  @override
  String get dialog_logoutContent => '로그아웃 하시겠습니까?';

  @override
  String get dialog_deleteAccountTitle => '회원 탈퇴';

  @override
  String get dialog_deleteAccountContent =>
      '탈퇴하시면 체중, 사료, 수분, 건강체크 등 기록된 모든 데이터가 영구적으로 삭제되며 복구할 수 없습니다.';

  @override
  String get dialog_deleteAccountFinalTitle => '정말 탈퇴하시겠습니까?';

  @override
  String get dialog_deleteAccountFinalContent => '이 작업은 되돌릴 수 없습니다.';

  @override
  String get dialog_delete => '탈퇴';

  @override
  String get pet_profile => '프로필';

  @override
  String get pet_name_hint => '이름을 입력해 주세요';

  @override
  String get pet_gender_hint => '성별을 선택해 주세요';

  @override
  String get pet_weight_hint => '몸무게';

  @override
  String get pet_birthday_hint => '생일';

  @override
  String get pet_adoptionDate_hint => '가족이 된 날';

  @override
  String get pet_species_hint => '종';

  @override
  String get pet_genderMale => '수컷';

  @override
  String get pet_genderFemale => '암컷';

  @override
  String get pet_genderUnknown => '모름';

  @override
  String get error_googleLogin => 'Google 로그인 중 오류가 발생했습니다.';

  @override
  String get error_appleLogin => 'Apple 로그인 중 오류가 발생했습니다.';

  @override
  String get error_login => '로그인 중 오류가 발생했습니다.';

  @override
  String get error_loginRetry => '로그인 중 오류가 발생했습니다. 다시 시도해주세요.';

  @override
  String get error_sendCode => '코드 전송 중 오류가 발생했습니다.';

  @override
  String get error_invalidCode => '코드가 맞지 않거나 시간이 지났어요';

  @override
  String get error_passwordChange => '비밀번호 변경 중 오류가 발생했습니다.';

  @override
  String get error_unexpected => '예상치 못한 오류가 발생했습니다. 다시 시도해 주세요.';

  @override
  String error_saveFailed(String error) {
    return '저장 중 오류가 발생했습니다: $error';
  }

  @override
  String get error_loadPet => '펫 정보를 불러오는데 실패했습니다.';

  @override
  String get error_deleteAccount => '회원 탈퇴에 실패했습니다. 다시 시도해주세요.';

  @override
  String get error_linkGoogle => 'Google 계정 연동에 실패했습니다.';

  @override
  String get error_linkApple => 'Apple 계정 연동에 실패했습니다.';

  @override
  String error_unlinkFailed(String provider) {
    return '$provider 계정 연동 해제에 실패했습니다.';
  }

  @override
  String get snackbar_codeResent => '코드를 다시 보냈어요';

  @override
  String get snackbar_passwordChanged => '비밀번호를 바꿨어요';

  @override
  String get snackbar_saved => '저장되었습니다.';

  @override
  String get snackbar_updated => '수정되었습니다.';

  @override
  String get snackbar_registered => '등록되었습니다.';

  @override
  String get snackbar_deleted => '삭제되었습니다.';

  @override
  String get snackbar_googleLinked => 'Google 계정이 연동되었습니다.';

  @override
  String get snackbar_appleLinked => 'Apple 계정이 연동되었습니다.';

  @override
  String snackbar_unlinked(String provider) {
    return '$provider 계정 연동이 해제되었습니다.';
  }

  @override
  String get validation_enterEmail => '이메일을 입력해 주세요.';

  @override
  String get validation_invalidEmail => '올바른 이메일 형식을 입력해 주세요.';

  @override
  String get validation_enterPassword => '비밀번호를 입력해 주세요.';

  @override
  String get validation_passwordMin8 => '비밀번호는 8자 이상이어야 합니다';

  @override
  String get validation_enterName => '이름을 입력해 주세요';

  @override
  String get validation_checkInput => '입력 정보를 확인해 주세요';

  @override
  String get validation_enterNewPassword => '새로운 비밀번호를 입력해 주세요.';

  @override
  String get validation_confirmPassword => '비밀번호를 다시 입력해 주세요.';

  @override
  String get validation_passwordMismatch => '비밀번호가 일치하지 않습니다.';

  @override
  String get datetime_weekday_mon => '월';

  @override
  String get datetime_weekday_tue => '화';

  @override
  String get datetime_weekday_wed => '수';

  @override
  String get datetime_weekday_thu => '목';

  @override
  String get datetime_weekday_fri => '금';

  @override
  String get datetime_weekday_sat => '토';

  @override
  String get datetime_weekday_sun => '일';

  @override
  String datetime_dateFormat(int year, int month, int day, String weekday) {
    return '$year년 $month월 $day일 ($weekday)';
  }

  @override
  String datetime_dateShort(int month, int day, String weekday) {
    return '$month/$day ($weekday)';
  }

  @override
  String get social_google => 'Google';

  @override
  String get social_apple => 'Apple';

  @override
  String get profile_user => '사용자';

  @override
  String get profile_userSuffix => '님';

  @override
  String get profile_languageSettings => '언어 설정';

  @override
  String get profile_languageSelect => '언어 선택';

  @override
  String get profile_deviceDefault => '기기 설정';

  @override
  String get profile_deviceDefaultSubtitle => '시스템 언어를 따릅니다';

  @override
  String get profile_zeroDay => '0일';

  @override
  String get bhi_title => '건강 점수';

  @override
  String get bhi_noDataTitle => '건강 데이터가 아직 없습니다';

  @override
  String get bhi_noDataSubtitle => '체중, 사료 데이터를 입력해주세요';

  @override
  String get bhi_scoreComposition => '점수 구성';

  @override
  String get bhi_healthScore => 'BHI 건강 점수';

  @override
  String get bhi_scoreMax => '/100';

  @override
  String get bhi_noData => '데이터 없음';

  @override
  String get bhi_wciLevel => 'WCI 레벨';

  @override
  String get bhi_growthStage => '성장 단계';

  @override
  String bhi_stageNumber(int stage) {
    return '$stage단계';
  }

  @override
  String get bhi_accuracyHint => '기록을 오래 할수록 더 정확한 건강 점수를 확인할 수 있어요.';

  @override
  String bhi_baseDate(String date) {
    return '기준 날짜: $date';
  }

  @override
  String get bhi_statusHealthy => '건강한 상태';

  @override
  String get bhi_statusStable => '안정적인 상태';

  @override
  String get bhi_statusCaution => '주의가 필요해요';

  @override
  String get bhi_statusManagement => '관리가 필요해요';

  @override
  String get bhi_statusInsufficient => '데이터 부족';

  @override
  String get bhi_descHealthy => '체중, 식사, 수분 모두 양호합니다.\n지금 습관을 유지해 주세요.';

  @override
  String get bhi_descStable => '전반적으로 괜찮지만\n일부 항목을 확인해 보세요.';

  @override
  String get bhi_descCaution => '몇 가지 항목에서 변화가 감지되었어요.\n데이터를 확인해 보세요.';

  @override
  String get bhi_descManagement => '건강 지표가 낮은 편이에요.\n식사량과 수분을 점검해 주세요.';

  @override
  String get bhi_descInsufficient => '데이터를 입력하면 건강 점수를 확인할 수 있어요.';

  @override
  String get bhi_growthAdult => '성체 (청년기)';

  @override
  String get bhi_growthPostGrowth => '후속 성장기';

  @override
  String get bhi_growthRapidGrowth => '빠른 성장기';

  @override
  String get food_title => '사료';

  @override
  String get food_addTitle => '사료 추가';

  @override
  String get food_editTitle => '사료 수정';

  @override
  String get food_nameLabel => '사료 이름';

  @override
  String get food_totalIntake => '총 섭취량(g)';

  @override
  String get food_targetAmount => '목표 사료량(g)';

  @override
  String get food_intakeCount => '섭취 횟수(회)';

  @override
  String get food_routine => '사료 섭취 루틴';

  @override
  String get food_addFood => '취식 중인 음식 등록하기';

  @override
  String get food_dailyTarget => '1일 목표 사료량';

  @override
  String food_recommendedRange(int min, int max) {
    return '권장 사료량: $min~${max}g/일';
  }

  @override
  String get food_dailyCount => '1일 섭취 횟수';

  @override
  String food_perMeal(int amount) {
    return '1회 당: ${amount}g씩';
  }

  @override
  String food_timesCount(int count) {
    return '$count회';
  }

  @override
  String get pet_defaultName => '새';

  @override
  String get wciIndex_title => 'WCI 지수란?';

  @override
  String get wciIndex_description =>
      '섭취 습관의 변화가 체중에 어떤 영향을 주고 있는지를\n백분율로 보여주는 건강 지표입니다.';

  @override
  String get wciIndex_calculationMethod => '계산 방법';

  @override
  String get wciIndex_levelCriteria => 'WCI 5단계 기준';

  @override
  String get chatbot_title => '챗봇';

  @override
  String get chatbot_clearHistory => '대화 내역 삭제';

  @override
  String get chatbot_clearHistoryConfirm => '모든 대화 내역이 삭제됩니다. 계속하시겠습니까?';

  @override
  String get chatbot_historyCleared => '대화 내역이 삭제되었습니다.';

  @override
  String get chatbot_welcomeTitle => '안녕하세요! 앵박사입니다!';

  @override
  String get chatbot_welcomeDescription => '앵무새에 대해 궁금한 점이 있다면\n무엇이든 물어보세요!';

  @override
  String get chatbot_preparingAnswer => '답변을 준비하고 있어요...';

  @override
  String get chatbot_aiError => 'AI 응답에 실패했어요. 잠시 후 다시 시도해 주세요.';

  @override
  String get chatbot_inputHint => '궁금한 점을 입력하세요';

  @override
  String get chatbot_suggestion1 => '초기 비타민 섭취량';

  @override
  String get chatbot_suggestion2 => '털 갈이 때 돌봄 방법';

  @override
  String get chatbot_suggestion3 => '건강검진 주기 추천';

  @override
  String get chatbot_suggestion4 => '체중 기록 팁';

  @override
  String chatbot_aiCallFailed(String error) {
    return 'AI 호출 실패: $error';
  }

  @override
  String get water_title => '수분';

  @override
  String get water_inputTitle => '음수량 입력';

  @override
  String get water_totalIntake => '총 음수량(ml)';

  @override
  String get water_intakeCount => '섭취 횟수(회)';

  @override
  String get water_routine => '수분 섭취 루틴';

  @override
  String get water_water => '물';

  @override
  String get water_dailyTarget => '1일 목표 음수량';

  @override
  String water_recommendedRange(String amount) {
    return '권장 음수량: ${amount}ml/일';
  }

  @override
  String get water_dailyCount => '1일 섭취 횟수';

  @override
  String water_perDrink(String amount) {
    return '1회 당: ${amount}ml씩';
  }

  @override
  String water_timesCount(int count) {
    return '$count회';
  }

  @override
  String get water_tapToInput => '탭하여 입력';

  @override
  String get water_tapToEdit => '탭하여 수정';

  @override
  String get weight_bodyWeight => '몸무게*';

  @override
  String get weight_addStickerHint => '여기를 눌러 스티커를 추가해 보세요.';

  @override
  String get weight_inputLabel => '체중 입력 (g)';

  @override
  String get weight_recordSuccess => '오늘의 체중이 기록되었습니다!';

  @override
  String get weight_bcs1 => '뼈가 쉽게 만져지고 옆에서 봐도 매우 마른 모습이에요.\n조금 더 영양을 챙겨 주세요.';

  @override
  String get weight_bcs2 =>
      '갈비뼈가 잘 느껴지고 얇은 실루엣입니다.\n체중이 낮아진 편이라 조금 더 먹이를 늘려 주세요.';

  @override
  String get weight_bcs3 =>
      '갈비뼈가 보이진 않지만 살짝 만지면 쉽게 느껴져요.\n옆에서 봤을 때 배가 쑥 들어간 부분이 보여요.';

  @override
  String get weight_bcs4 =>
      '갈비뼈가 만져지지만 살짝 지방층이 느껴져요.\n옆모습이 둥글게 보이고 체중이 살짝 늘었어요.';

  @override
  String get weight_bcs5 =>
      '갈비뼈가 잘 만져지지 않고 옆모습이 동그랗게 보입니다.\n먹이량을 줄이고 활동량을 늘려 주세요.';

  @override
  String get validation_enterWeight => '체중을 입력해주세요.';

  @override
  String get validation_enterValidNumber => '올바른 숫자를 입력해주세요.';

  @override
  String get validation_weightGreaterThanZero => '체중은 0보다 커야 합니다.';

  @override
  String get error_noPetFound => '활성 펫을 찾을 수 없습니다.';

  @override
  String datetime_lunar(int month, int day) {
    return '음력 $month월 $day일';
  }

  @override
  String get datetime_weekdayFull_sun => '일요일';

  @override
  String get datetime_weekdayFull_mon => '월요일';

  @override
  String get datetime_weekdayFull_tue => '화요일';

  @override
  String get datetime_weekdayFull_wed => '수요일';

  @override
  String get datetime_weekdayFull_thu => '목요일';

  @override
  String get datetime_weekdayFull_fri => '금요일';

  @override
  String get datetime_weekdayFull_sat => '토요일';

  @override
  String datetime_minutes(int minutes) {
    return '$minutes분';
  }

  @override
  String datetime_seconds(int seconds) {
    return '$seconds초';
  }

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
  String get schedule_saveError => '일정 저장 중 오류가 발생했습니다.';

  @override
  String get schedule_deleted => '일정이 삭제되었습니다.';

  @override
  String get schedule_deleteError => '일정 삭제 중 오류가 발생했습니다.';

  @override
  String schedule_reminderMinutes(int minutes) {
    return '$minutes분 전';
  }

  @override
  String get btn_save => '저장';

  @override
  String get btn_saveRecord => '저장하기';

  @override
  String get error_network => '네트워크 연결을 확인해 주세요.';

  @override
  String get error_server => '서버에 일시적인 문제가 발생했습니다. 잠시 후 다시 시도해 주세요.';

  @override
  String get error_authRequired => '로그인이 필요합니다.';

  @override
  String get error_conflict => '이미 등록된 정보가 있습니다.';

  @override
  String get error_invalidData => '입력 정보를 다시 확인해 주세요.';

  @override
  String get error_notFound => '요청하신 정보를 찾을 수 없습니다.';

  @override
  String get error_savePetFailed => '펫 정보 저장에 실패했습니다. 다시 시도해 주세요.';

  @override
  String get error_saveWeightFailed => '체중 기록 저장에 실패했습니다. 다시 시도해 주세요.';

  @override
  String get error_loginInvalidCredentials =>
      '이메일 또는 비밀번호가 맞지 않아요. Apple이나 Google로 가입했다면 그 방법으로 로그인해 주세요.';

  @override
  String get error_loginUserNotFound => '등록되지 않은 이메일입니다.';

  @override
  String get error_signupEmailExists => '이미 가입된 이메일입니다. 로그인해 주세요.';

  @override
  String get error_signupInvalidData => '입력 정보를 다시 확인해 주세요. (비밀번호는 8자 이상)';

  @override
  String get error_forgotPasswordUserNotFound => '해당 이메일로 가입된 계정이 없습니다.';

  @override
  String get error_tooManyRequests => '요청이 너무 많습니다. 잠시 후 다시 시도해 주세요.';

  @override
  String get error_socialAccountConflict => '이미 다른 계정에 연동된 소셜 계정입니다.';

  @override
  String get snackbar_savedOffline => '오프라인으로 저장되었습니다. 연결 시 자동 동기화됩니다.';

  @override
  String get coach_wciCard_title => '건강 상태';

  @override
  String get coach_wciCard_body => 'WCI 건강 상태를 확인하세요.\n데이터가 쌓일수록 더 정확해져요!';

  @override
  String get coach_weightCard_title => '체중 기록';

  @override
  String get coach_weightCard_body =>
      '여기서 체중을 기록해보세요!\n매일 기록하면 건강 변화를 추적할 수 있어요.';

  @override
  String get coach_foodCard_title => '사료 기록';

  @override
  String get coach_foodCard_body => '사료 취식량을 기록해보세요.\n정확한 건강 분석에 도움이 돼요.';

  @override
  String get coach_healthSignalCard_title => '오늘의 건강 신호';

  @override
  String get coach_healthSignalCard_body => 'AI가 분석한 건강 신호를 확인해보세요.';

  @override
  String get coach_waterCard_title => '수분 기록';

  @override
  String get coach_waterCard_body => '음수량을 기록해보세요.\n수분 섭취도 건강 관리의 중요한 요소예요.';

  @override
  String get coach_recordsView_title => '지난 기록';

  @override
  String get coach_recordsView_body => '여기서 체중 변화와 일일 기록을\n한눈에 확인할 수 있어요.';

  @override
  String get coach_chatbotTab_title => '앵박사';

  @override
  String get coach_chatbotTab_body => '앵무새에 대해 궁금한 점이 있다면\nAI 앵박사에게 물어보세요!';

  @override
  String get coach_aiHealthCheck_title => 'AI 건강체크';

  @override
  String get coach_aiHealthCheck_body =>
      '사진 한 장으로 건강 상태를 AI가 분석해드려요.\n탭해서 바로 시작해보세요!';

  @override
  String get coach_insights_title => '주간 인사이트';

  @override
  String get coach_insights_body =>
      'AI가 분석한 건강 인사이트를 확인하세요.\n기록이 쌓일수록 더 정확해져요.';

  @override
  String get coach_recordToggle_title => '기간 전환';

  @override
  String get coach_recordToggle_body => '주간/월간 버튼을 눌러 기간별 체중 변화를 확인하세요.';

  @override
  String get coach_recordChart_title => '체중 차트';

  @override
  String get coach_recordChart_body => '차트에서 체중 추이를 한눈에 확인할 수 있어요.';

  @override
  String get coach_recordCalendar_title => '캘린더';

  @override
  String get coach_recordCalendar_body => '날짜를 선택하면 해당 날의 기록을 볼 수 있어요.';

  @override
  String get coach_recordAddBtn_title => '기록 추가';

  @override
  String get coach_recordAddBtn_body => '이 버튼을 눌러 일일 기록을 남기세요.';

  @override
  String get coach_recordSchedule_title => '일정 관리';

  @override
  String get coach_recordSchedule_body =>
      '선택한 날짜의 일정을 확인하고 관리하세요.\n병원 방문, 투약 일정 등을 기록할 수 있어요.';

  @override
  String get coach_recordDailyRecord_title => '일일 기록';

  @override
  String get coach_recordDailyRecord_body =>
      '매일의 상태와 특이사항을 기록하세요.\n건강 패턴 파악에 도움이 돼요.';

  @override
  String get coach_chatSuggestion_title => '추천 질문';

  @override
  String get coach_chatSuggestion_body => '궁금한 주제를 탭하면 바로 AI에게 물어볼 수 있어요.';

  @override
  String get coach_chatInput_title => '질문 입력';

  @override
  String get coach_chatInput_body => '직접 질문을 입력해서 앵박사에게 물어보세요.';

  @override
  String get coach_next => '다음';

  @override
  String get coach_gotIt => '알겠어요!';

  @override
  String get coach_skip => '건너뛰기';

  @override
  String get coach_foodToggle_title => '식단 유형';

  @override
  String get coach_foodToggle_body => '배식과 취식을 전환해서 제공량과 섭취량을 모두 기록하세요.';

  @override
  String get coach_foodAdd_title => '사료 추가';

  @override
  String get coach_foodAdd_body => '여기를 탭해서 사료 이름, 양, 시간을 기록하세요.';

  @override
  String get coach_foodSave_title => '변경사항 저장';

  @override
  String get coach_foodSave_body => '저장을 잊지 마세요! 온라인 시 자동으로 동기화됩니다.';

  @override
  String get coach_waterIcon_title => '음수량 기록';

  @override
  String get coach_waterIcon_body =>
      '물 아이콘을 탭해서 섭취량을 늘리세요. 길게 눌러 직접 입력할 수도 있어요.';

  @override
  String get coach_waterTarget_title => '일일 목표';

  @override
  String get coach_waterTarget_body => '권장 일일 음수량이 표시됩니다. 충분한 수분 섭취가 중요해요!';

  @override
  String get coach_weightGauge_title => '체중 컨디션 지수';

  @override
  String get coach_weightGauge_body => '품종별 건강 체중 범위를 확인할 수 있어요.';

  @override
  String get coach_weightInput_title => '체중 입력';

  @override
  String get coach_weightInput_body =>
      '그램 단위로 입력하세요. 아침에 측정하면 일관성 있게 기록할 수 있어요!';

  @override
  String get coach_weightTime_title => '측정 시간';

  @override
  String get coach_weightTime_body => '체중을 측정한 시간을 선택하세요. 하루에 여러 번 기록할 수 있어요.';

  @override
  String get coach_weightSave_title => '기록 저장';

  @override
  String get coach_weightSave_body =>
      '탭해서 저장하세요. 데이터가 성장 추이와 건강 변화를 감지하는 데 도움이 돼요.';

  @override
  String get coach_hcHistory_title => '기록 보기';

  @override
  String get coach_hcHistory_body =>
      '과거 건강 체크 기록을 확인하세요. 시간에 따른 패턴을 추적할 수 있어요.';

  @override
  String get coach_hcModes_title => '체크 유형 선택';

  @override
  String get coach_hcModes_body =>
      '전체 건강은 Full Body, 특정 부위는 Part-Specific, 배설물/사료는 해당 모드를 선택하세요.';

  @override
  String get coach_hcHistoryVet_title => '수의사 리포트';

  @override
  String get coach_hcHistoryVet_body => '수의사용 종합 리포트를 받아보세요.';

  @override
  String get coach_hcHistoryShare_title => '리포트 공유';

  @override
  String get coach_hcHistoryShare_body => '이메일이나 메시징 앱으로 건강 리포트를 공유하세요.';

  @override
  String get coach_hcHistorySwipe_title => '스와이프 삭제';

  @override
  String get coach_hcHistorySwipe_body =>
      '기록 카드를 왼쪽으로 밀어 삭제하세요. 삭제는 되돌릴 수 없으니 주의하세요!';

  @override
  String get coach_hcResultConfidence_title => '신뢰도 점수';

  @override
  String get coach_hcResultConfidence_body =>
      'AI 분석의 신뢰도를 나타냅니다. 높을수록 좋지만, 우려 사항은 항상 수의사와 상담하세요.';

  @override
  String get coach_hcResultFindings_title => '분석 결과';

  @override
  String get coach_hcResultFindings_body =>
      'AI 건강 체크의 세부 관찰 내용입니다. 카드를 탭해 자세히 보세요.';

  @override
  String get coach_hcResultRecheck_title => '재검사 가능';

  @override
  String get coach_hcResultRecheck_body =>
      '만족스럽지 않으세요? 다른 사진을 찍어 즉시 재검사할 수 있어요.';

  @override
  String get coach_bhiRing_title => '건강 지수';

  @override
  String get coach_bhiRing_body => '체중, 사료, 수분 데이터로 계산된 100점 만점 건강 점수입니다.';

  @override
  String get coach_bhiBreakdown_title => '점수 구성';

  @override
  String get coach_bhiBreakdown_body =>
      '체중(60점), 사료(25점), 수분(15점)이 총점에 어떻게 기여하는지 확인하세요.';

  @override
  String get coach_profileAddPet_title => '반려동물 추가';

  @override
  String get coach_profileAddPet_body =>
      '여러 마리를 키우시나요? 여기서 추가하고 프로필을 쉽게 전환하세요.';

  @override
  String get coach_profilePetCard_title => '활성 반려동물 선택';

  @override
  String get coach_profilePetCard_body =>
      '펫 카드를 탭해 전환하세요. 활성 펫의 데이터가 앱 전체에 표시됩니다.';

  @override
  String get coach_petDetailImage_title => '펫 사진 추가';

  @override
  String get coach_petDetailImage_body =>
      '탭해서 반려조의 사진을 업로드하세요. 한눈에 식별하는 데 도움이 돼요!';

  @override
  String get coach_petDetailInfo_title => '기본 정보';

  @override
  String get coach_petDetailInfo_body =>
      '성별, 생년월일, 품종을 입력하면 더 정확한 건강 권장사항을 받을 수 있어요.';

  @override
  String get coach_petDetailSave_title => '프로필 저장';

  @override
  String get coach_petDetailSave_body => '변경사항을 저장하세요! 모든 기기에서 동기화됩니다.';

  @override
  String get weight_selectTime => '측정 시간';

  @override
  String get weight_timeNotRecorded => '시간 미기록';

  @override
  String get weight_dailyAverage => '일평균';

  @override
  String weight_multipleRecords(int count) {
    return '$count회 측정';
  }

  @override
  String get weight_addAnother => '추가 기록';

  @override
  String get weight_deleteRecord => '이 기록을 삭제하시겠습니까?';

  @override
  String get weight_deleteConfirm => '삭제';

  @override
  String get weight_amPeriod => '오전';

  @override
  String get weight_pmPeriod => '오후';

  @override
  String get diet_serving => '배식';

  @override
  String get diet_eating => '취식';

  @override
  String get diet_addServing => '배식 기록 추가';

  @override
  String get diet_addEating => '취식 기록 추가';

  @override
  String get diet_addRecord => '기록 추가';

  @override
  String get diet_editRecord => '기록 수정';

  @override
  String get diet_recentFoods => '최근 음식';

  @override
  String get diet_totalServed => '총 배식량';

  @override
  String get diet_totalEaten => '총 취식량';

  @override
  String get diet_eatingRate => '취식률';

  @override
  String diet_eatingRateValue(int rate) {
    return '$rate%';
  }

  @override
  String get diet_selectTime => '급여/섭취 시간';

  @override
  String diet_servingSummary(int count, String grams) {
    return '배식 $count회 · ${grams}g';
  }

  @override
  String diet_eatingSummary(int count, String grams) {
    return '취식 $count회 · ${grams}g';
  }

  @override
  String get diet_selectType => '기록 유형';

  @override
  String get diet_foodName => '음식 이름';

  @override
  String get diet_amount => '양(g)';

  @override
  String get diet_memo => '메모 (선택)';

  @override
  String get diet_noServingExists =>
      '배식 기록이 없습니다. 취식 기록을 추가하려면 먼저 배식을 등록해 주세요.';

  @override
  String diet_eatingExceedsServing(String remaining) {
    return '취식량이 배식량을 초과할 수 없습니다. (남은 배식량: ${remaining}g)';
  }

  @override
  String get faq_title => '자주 묻는 질문';

  @override
  String get faq_categoryGeneral => '일반';

  @override
  String get faq_categoryUsage => '기능 사용법';

  @override
  String get faq_categoryAccount => '계정 관리';

  @override
  String get faq_categoryPet => '반려동물 관리';

  @override
  String get faq_q1 => '이 앱은 무료인가요?';

  @override
  String get faq_a1 =>
      '네, Perch Care는 무료로 이용할 수 있어요. 앵박사 질문과 사진 확인도 무료이고, 매달 쓸 수 있는 횟수는 매월 1일에 다시 채워져요. 이번 달 남은 질문 수는 앵박사 탭에서 볼 수 있어요.';

  @override
  String get faq_q2 => 'AI 건강 분석은 얼마나 정확한가요?';

  @override
  String get faq_a2 =>
      'AI 분석은 참고용이며, 정확한 진단을 대체하지 않습니다. 반려동물의 건강에 이상이 있다면 반드시 수의사와 상담해 주세요.';

  @override
  String get faq_q3 => '데이터는 안전하게 보존되나요?';

  @override
  String get faq_a3 =>
      '모든 데이터는 암호화되어 안전하게 서버에 저장됩니다. 기기를 변경하더라도 로그인하면 데이터가 복원됩니다.';

  @override
  String get faq_q4 => '체중은 어떻게 기록하나요?';

  @override
  String get faq_a4 => '기록 탭에서 체중 카드를 탭한 뒤 날짜를 선택하고 체중(g)을 입력하면 됩니다.';

  @override
  String get faq_q5 => '사료 기록은 어떻게 하나요?';

  @override
  String get faq_a5 => '기록 탭의 사료 카드를 탭하면 기록 화면으로 이동합니다. 각 항목을 추가하고 저장하세요.';

  @override
  String get faq_q6 => 'BHI(건강지수)는 무엇인가요?';

  @override
  String get faq_a6 =>
      'BHI(Bird Health Index)는 체중, 사료, 수분 기록을 종합하여 반려조의 건강 상태를 점수로 보여주는 지표입니다.';

  @override
  String get faq_q7 => '기록을 수정하거나 삭제할 수 있나요?';

  @override
  String get faq_a7 => '네, 사료 기록은 항목을 탭하면 수정할 수 있습니다. 삭제는 항목을 왼쪽으로 스와이프하면 됩니다.';

  @override
  String get faq_q8 => '언어를 변경하려면 어떻게 하나요?';

  @override
  String get faq_a8 => '프로필 화면의 \'언어 설정\'에서 한국어, English, 中文 중 선택할 수 있습니다.';

  @override
  String get faq_q9 => '소셜 계정을 연동하거나 해제하려면?';

  @override
  String get faq_a9 =>
      '프로필 화면의 \'소셜 계정 연동\'에서 Google, Apple 계정을 연동하거나 해제할 수 있습니다.';

  @override
  String get faq_q10 => '회원 탈퇴하면 데이터는 어떻게 되나요?';

  @override
  String get faq_a10 => '탈퇴 시 모든 개인정보와 반려동물 기록이 영구적으로 삭제되며 복구할 수 없습니다.';

  @override
  String get faq_q11 => '반려동물을 추가하거나 삭제하려면?';

  @override
  String get faq_a11 =>
      '프로필 화면의 \'나의 반려가족\'에서 (+) 버튼으로 추가하고, (X) 버튼으로 삭제할 수 있습니다.';

  @override
  String get faq_q12 => '어떤 종을 지원하나요?';

  @override
  String get faq_a12 =>
      '현재 앵무새류(사랑앵무, 왕관앵무 등)를 지원하고 있으며, 다른 조류 종은 추후 지원 예정입니다.';

  @override
  String get faq_q13 => 'Android나 HarmonyOS도 지원하나요?';

  @override
  String get faq_a13 =>
      '현재는 iOS만 지원하고 있습니다. Android 및 HarmonyOS 버전은 개발 중이며, 추후 출시 예정입니다.';

  @override
  String get faq_q17 => 'AI 비전 건강체크는 어떻게 사용하나요?';

  @override
  String get faq_a17 =>
      '기록 탭의 \'AI 건강체크\' 버튼을 탭한 후, 분석 유형(전체 외형/부위별/배변/먹이)을 선택하고 사진을 촬영하거나 앨범에서 선택하세요.';

  @override
  String get faq_q18 => '어떤 부위를 분석할 수 있나요?';

  @override
  String get faq_a18 =>
      '전체 외형, 눈, 부리, 깃털, 발을 개별적으로 분석할 수 있으며, 배변 상태 및 먹이 안전성도 확인할 수 있습니다.';

  @override
  String get faq_q19 => '건강체크 기록은 어디서 볼 수 있나요?';

  @override
  String get faq_a19 => 'AI 건강체크 화면 상단의 \'기록\' 버튼을 탭하면 건강체크 결과를 확인할 수 있습니다.';

  @override
  String get faq_q20 => 'AI 백과사전(챗봇)은 어떻게 사용하나요?';

  @override
  String get faq_a20 => '앵박사 탭에서 반려조 관련 질문을 할 수 있습니다. 앱을 열면 가장 먼저 보이는 화면이에요.';

  @override
  String get faq_q21 => '채팅 기록은 저장되나요?';

  @override
  String get faq_a21 =>
      '네, 채팅 기록은 서버에 안전하게 저장됩니다. 로그아웃 후 다시 로그인해도 이전 대화를 확인할 수 있습니다.';

  @override
  String get faq_q22 => '품종별 표준 체중 정보는 어디서 확인하나요?';

  @override
  String get faq_a22 =>
      '체중 기록 화면에서 품종별 표준 체중 범위가 차트에 표시됩니다. 반려동물 프로필에서 품종을 설정하세요.';

  @override
  String get hc_title => 'AI 건강체크';

  @override
  String get hc_photoSubtitle => '사진 한 장으로 건강 상태를 확인하세요';

  @override
  String get hc_selectTarget => '분석 대상을 선택해주세요';

  @override
  String get hc_analyze => '분석하기';

  @override
  String get hc_modeFullBody => '전체 외형';

  @override
  String get hc_modeFullBodyDesc => '전체 모습을 촬영하여 외형을 분석합니다';

  @override
  String get hc_modePartSpecific => '부위별 검사';

  @override
  String get hc_modePartSpecificDesc => '눈, 부리, 깃털, 발 등 특정 부위를 분석합니다';

  @override
  String get hc_modeDroppings => '배변 분석';

  @override
  String get hc_modeDroppingsDesc => '배변 사진으로 건강 상태를 확인합니다';

  @override
  String get hc_modeFood => '먹이 안전성';

  @override
  String get hc_modeFoodDesc => '먹이 사진으로 급여 가능 여부를 확인합니다';

  @override
  String get hc_partEye => '눈';

  @override
  String get hc_partBeak => '부리';

  @override
  String get hc_partFeather => '깃털';

  @override
  String get hc_partFoot => '발';

  @override
  String get hc_imageSizeExceeded => '이미지 크기가 10MB를 초과합니다';

  @override
  String hc_imagePickError(String error) {
    return '이미지 선택 중 오류가 발생했습니다: $error';
  }

  @override
  String get hc_takePhoto => '촬영하기';

  @override
  String get hc_selectFromAlbum => '앨범에서 선택';

  @override
  String get hc_photoHint => '사진을 촬영하거나\n앨범에서 선택해주세요';

  @override
  String get hc_registerPetFirst => '펫을 먼저 등록해주세요';

  @override
  String get hc_analysisError => '분석 중 오류가 발생했습니다.\n다시 시도해주세요.';

  @override
  String get hc_cancelAnalysis => '분석 취소';

  @override
  String get hc_cancelAnalysisConfirm => '분석을 취소하시겠습니까?';

  @override
  String get hc_continueAnalysis => '계속 분석';

  @override
  String get hc_analyzing => '분석 중입니다...';

  @override
  String get hc_aiAnalyzing => 'AI가 이미지를 분석하고 있어요';

  @override
  String get hc_analysisErrorTitle => '분석 중 오류가 발생했습니다';

  @override
  String get hc_retry => '다시 시도';

  @override
  String get hc_goBack => '돌아가기';

  @override
  String get hc_resultTitle => '분석 결과';

  @override
  String get hc_analysisItems => '분석 항목';

  @override
  String get hc_recommendations => '권장 사항';

  @override
  String get hc_overallStatus => '종합 상태';

  @override
  String get hc_confidence => '신뢰도';

  @override
  String get hc_vetVisitRecommended => '수의사 방문을 권장합니다';

  @override
  String get hc_possibleCauses => '가능한 원인';

  @override
  String get hc_possibleCausesPrefix => '가능 원인: ';

  @override
  String get hc_nutritionBalance => '영양 균형';

  @override
  String get hc_goHome => '홈으로';

  @override
  String get hc_recheckButton => '다시 체크하기';

  @override
  String hc_colorTexture(String color, String texture) {
    return '색상: $color, 질감: $texture';
  }

  @override
  String get hc_severityNormal => '정상';

  @override
  String get hc_severityCaution => '주의';

  @override
  String get hc_severityWarning => '경고';

  @override
  String get hc_severityCritical => '위험';

  @override
  String get hc_severityUnknown => '확인 필요';

  @override
  String get hc_areaFeather => '깃털 상태';

  @override
  String get hc_areaPosture => '자세/균형';

  @override
  String get hc_areaEye => '눈 상태';

  @override
  String get hc_areaBeak => '부리 상태';

  @override
  String get hc_areaFoot => '발/발톱';

  @override
  String get hc_areaBodyShape => '체형';

  @override
  String get hc_areaFeces => '변';

  @override
  String get hc_areaUrates => '요산';

  @override
  String get hc_areaUrine => '소변';

  @override
  String get hc_areaInjuryDetected => '부상 감지';

  @override
  String get hc_aspectPlantarSurface => '발바닥 상태';

  @override
  String get hc_aspectNailLength => '발톱 길이';

  @override
  String get hc_aspectSwelling => '부종';

  @override
  String get hc_aspectSkinTexture => '피부 질감';

  @override
  String get hc_aspectGripStrength => '쥐는 힘';

  @override
  String get hc_aspectToeAlignment => '발가락 정렬';

  @override
  String get hc_aspectBurns => '화상';

  @override
  String get hc_aspectLacerations => '열상';

  @override
  String get hc_aspectFractures => '골절';

  @override
  String get hc_aspectBiteWounds => '교상';

  @override
  String get hc_aspectBandInjuries => '밴드 손상';

  @override
  String get hc_aspectDischarge => '분비물';

  @override
  String get hc_aspectPupilResponse => '동공 반응';

  @override
  String get hc_aspectCornealClarity => '각막 투명도';

  @override
  String get hc_aspectPeriorbitalArea => '눈 주변부';

  @override
  String get hc_aspectSymmetry => '대칭성';

  @override
  String get hc_aspectCornealScratches => '각막 손상';

  @override
  String get hc_aspectForeignBody => '이물질';

  @override
  String get hc_aspectColor => '색상';

  @override
  String get hc_aspectTexture => '질감';

  @override
  String get hc_aspectOvergrowth => '과성장';

  @override
  String get hc_aspectCracks => '갈라짐';

  @override
  String get hc_aspectPeeling => '벗겨짐';

  @override
  String get hc_aspectCereCondition => '코비늘 상태';

  @override
  String get hc_aspectAlignment => '정렬 상태';

  @override
  String get hc_aspectDensity => '밀도';

  @override
  String get hc_aspectLuster => '윤기';

  @override
  String get hc_aspectDiscoloration => '변색';

  @override
  String get hc_aspectDamagePatterns => '손상 패턴';

  @override
  String get hc_aspectPluckingSigns => '깃털 뽑기 흔적';

  @override
  String get hc_aspectPinFeathers => '솜깃털';

  @override
  String get hc_aspectStressBars => '스트레스 바';

  @override
  String get hc_aspectMoltingStatus => '환우 상태';

  @override
  String get hc_firstAidTitle => '응급 처치';

  @override
  String get hc_notesHint => '부상이나 사고 상황을 설명해 주세요 (선택사항)';

  @override
  String get hc_notesHintFullBody => '전반적인 건강 상태나 특이사항을 설명해 주세요 (선택사항)';

  @override
  String get hc_notesHintDroppings => '배변의 색상, 형태, 빈도 등 특이사항을 설명해 주세요 (선택사항)';

  @override
  String get hc_notesHintFood => '먹이 종류, 섭취량, 식욕 변화 등을 설명해 주세요 (선택사항)';

  @override
  String get ai_petInfoPrefix => '이름';

  @override
  String get ai_breedPrefix => '품종';

  @override
  String get ai_agePrefix => '나이';

  @override
  String get ai_birthdayPrefix => '생일';

  @override
  String get ai_genderMale => '수컷';

  @override
  String get ai_genderFemale => '암컷';

  @override
  String get ai_genderUnknown => '성별 미상';

  @override
  String get ai_petContextInstruction => '사용자가 다중 프로필에서 선택한 앵무새 정보를 참고해.';

  @override
  String get ai_petContextAdvice => '가능한 한 위 앵무새 조건(특히 품종)을 기준으로 맞춤 조언을 제공해.';

  @override
  String ai_ageYears(int years) {
    return '$years세';
  }

  @override
  String ai_ageMonths(int months) {
    return '$months개월';
  }

  @override
  String get ai_ageLessThanMonth => '1개월 미만';

  @override
  String get hc_history => '기록';

  @override
  String get hc_historyTitle => '건강체크 기록';

  @override
  String get hc_historyEmpty => '아직 건강체크 기록이 없어요';

  @override
  String get hc_historyEmptyDesc => 'AI 건강체크를 통해 앵무새의 건강을 확인해보세요';

  @override
  String get hc_savedSuccessfully => '결과가 저장되었습니다';

  @override
  String get hc_deleteConfirm => '이 기록을 삭제하시겠습니까?';

  @override
  String get hc_deleteSuccess => '기록이 삭제되었습니다';

  @override
  String get hc_dateToday => '오늘';

  @override
  String get hc_dateYesterday => '어제';

  @override
  String get hc_dateLast7Days => '최근 7일';

  @override
  String get hc_dateEarlier => '이전';

  @override
  String get report_shareFailed => '공유 링크 생성에 실패했습니다.';

  @override
  String get report_shareHealth => '건강 리포트 공유';

  @override
  String get report_vetSummary => '병원 방문 요약';

  @override
  String get report_vetShareButton => '요약 링크 공유하기';

  @override
  String get home_healthSummaryTitle => '건강 변화 요약';

  @override
  String get home_healthSummaryWeightChange => '체중 변화';

  @override
  String get home_healthSummaryAbnormal => '이상 소견 (30일)';

  @override
  String get home_healthSummaryFoodConsistency => '급여 일관성';

  @override
  String get home_healthSummaryWaterConsistency => '음수 일관성';

  @override
  String get home_insightsTitle => '이번 주 인사이트';

  @override
  String get home_insightsEmpty => '아직 인사이트가 없습니다';

  @override
  String get home_insightsRecommendations => '추천 사항';

  @override
  String get dailyRecord_title => '일일 기록';

  @override
  String get dailyRecord_mood => '기분';

  @override
  String get dailyRecord_activity => '활동량';

  @override
  String get dailyRecord_notes => '메모';

  @override
  String get dailyRecord_notesHint => '오늘 반려조의 특이사항을 기록하세요';

  @override
  String get dailyRecord_moodGreat => '최고';

  @override
  String get dailyRecord_moodGood => '좋음';

  @override
  String get dailyRecord_moodNormal => '보통';

  @override
  String get dailyRecord_moodBad => '나쁨';

  @override
  String get dailyRecord_moodSick => '아픔';

  @override
  String get dailyRecord_saved => '일일 기록이 저장되었습니다';

  @override
  String get dailyRecord_deleted => '일일 기록이 삭제되었습니다';

  @override
  String get dailyRecord_saveError => '일일 기록 저장 중 오류가 발생했습니다';

  @override
  String get dailyRecord_deleteError => '일일 기록 삭제 중 오류가 발생했습니다';

  @override
  String get weightDetail_monthDailyRecord => '이번 달 일일 기록';

  @override
  String weightDetail_dateDailyRecord(int month, int day) {
    return '$month월 $day일 일일 기록';
  }

  @override
  String get weightDetail_noDailyRecord => '등록된 일일 기록이 없습니다';

  @override
  String get weightDetail_noDailyRecordOnDate => '이 날에 등록된 일일 기록이 없습니다';

  @override
  String get weightDetail_addDailyRecordHint => '아래 버튼을 눌러 기록을 추가해보세요';

  @override
  String get btn_addSchedule => '일정 추가';

  @override
  String get btn_addDailyRecord => '일일 기록 추가';

  @override
  String get profileSetup_title => '프로필 설정';

  @override
  String get profileSetup_emailNone => '등록된 이메일이 없습니다';

  @override
  String get profileSetup_complete => '입력완료';

  @override
  String get profileSetup_saveError => '프로필 저장 중 오류가 발생했습니다.';

  @override
  String get timePicker_title => '시간을 선택해주세요';

  @override
  String get timePicker_confirm => '선택 완료';

  @override
  String get datetime_am => '오전';

  @override
  String get datetime_pm => '오후';

  @override
  String datetime_yearMonth(int year, int month) {
    return '$year년 $month월';
  }

  @override
  String get schedule_noPetInfo => '펫 정보가 없습니다.';

  @override
  String get schedule_noTitle => '제목 없음';

  @override
  String get schedule_endTimeAfterStart => '종료 시간은 시작 시간 이후여야 합니다.';

  @override
  String get schedule_titleHint => '제목';

  @override
  String get bottomNav_angbaksa => '앵박사';

  @override
  String get bottomNav_records => '기록';

  @override
  String get bottomNav_profile => '프로필';

  @override
  String get hc_analysisTimeout => '분석 시간이 너무 오래 걸려요. 네트워크를 확인하고 다시 시도해주세요.';

  @override
  String get quota_limitReachedTitle => '사용 한도 도달';

  @override
  String get quota_limitReachedMessage =>
      '이번 달 사용 한도에 도달했어요. 다음 달에 다시 이용할 수 있어요.';

  @override
  String get common_defaultPetName => '사랑이';

  @override
  String profile_ageYears(int years) {
    return '$years년';
  }

  @override
  String profile_ageMonths(int months) {
    return '$months개월';
  }

  @override
  String profile_ageDays(int days) {
    return '$days일';
  }

  @override
  String get a11y_goBack => '뒤로 가기';

  @override
  String get a11y_close => '닫기';

  @override
  String get a11y_dismissKeyboard => '키보드 닫기';

  @override
  String get a11y_previousMonth => '이전 달';

  @override
  String get a11y_nextMonth => '다음 달';

  @override
  String get a11y_selectDate => '날짜 선택';

  @override
  String get a11y_selectColor => '색상 선택';

  @override
  String get a11y_sendMessage => '메시지 보내기';

  @override
  String get a11y_editFoodRecord => '사료 기록 수정';

  @override
  String get a11y_deleteFoodRecord => '사료 기록 삭제';

  @override
  String get a11y_editDailyRecord => '일일 기록 수정';

  @override
  String get a11y_editProfilePhoto => '프로필 사진 수정';

  @override
  String get a11y_editPetProfilePhoto => '펫 프로필 사진 수정';

  @override
  String get a11y_toggleInputSheet => '입력 시트 펼치기/접기';

  @override
  String get a11y_selectPet => '펫 선택';

  @override
  String get a11y_wciHealthStatus => 'WCI 건강 상태';

  @override
  String get a11y_selectLanguage => '언어 선택';

  @override
  String get a11y_editProfile => '프로필 수정';

  @override
  String get a11y_editPetProfile => '펫 프로필 수정';

  @override
  String get a11y_removeSelectedImage => '선택한 이미지 제거';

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
  String get notificationSettings_weeklySummaryHint => '한 주의 기록을 정리해 알려 드려요';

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
  String get reminderSheet_morning => '오전 9시';

  @override
  String get reminderSheet_evening => '오후 8시';

  @override
  String get reminderSheet_custom => '직접 고르기';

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
  String get health_stable => '평소와 비슷해요';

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
    return '$count번 더 기록하면 평소와 비교할 수 있어요';
  }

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
  String angbaksa_noEnergyWeigh(String name) {
    return '$name 최근에 기운이 없다고 기록했어요. 오늘 체중도 재볼까요?';
  }

  @override
  String angbaksa_noEnergyAsk(String name) {
    return '$name 최근에 기운이 없다고 기록했어요. 같이 살펴볼까요?';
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
  String get angbaksa_birdDeleted => '지운 새예요';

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
  String get angbaksa_recordsFew => '평소와 비교하려면 기록이 더 필요해요';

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
  String get angbaksa_urgentBody => '바로 조류를 진료하는 병원에 연락해 주세요.';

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
  String get memoSheet_askAngbaksa => '기운 없는 날이 이어지면 앵박사에게 물어보세요';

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
    return '$_temp0 분석했어요';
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
  String get photo_noticeNotable =>
      '살펴볼 점이 있었어요. 조류를 진료하는 병원에 사진을 보여 주고 물어보세요.';

  @override
  String get photo_noticeNothing =>
      '눈에 띄는 점은 찾지 못했어요. 평소와 다른 모습이 있으면 조류를 진료하는 병원에 물어보세요.';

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
  String get photo_disclaimer => '사진 한 장만 보고 적은 내용이에요. 진단이 아니에요.';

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
    return '이 $provider 계정으로는 더 로그인할 수 없어요. 기록은 그대로 남아요.';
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
  String get faq_photoLimitQ => '사진 확인은 한 달에 몇 번 쓸 수 있어요?';

  @override
  String get faq_photoLimitA => '사진 확인은 월 10번까지 쓸 수 있어요. 매달 1일에 횟수가 다시 채워져요.';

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
      '해당 새의 체중·사료·사진 기록이 모두 함께 삭제되며, 삭제 후에는 되돌릴 수 없어요.';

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
  String visitSummary_weightDays(int count) {
    return '$count일 기록했어요';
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
  String get shelter_disconnected => '연결 끊김';

  @override
  String shelter_battery(int percent) {
    return '배터리 $percent%';
  }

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
      '내 위치에서 병원까지의 거리를 계산할 때만 써요. 위치는 저장하거나 서버로 보내지 않아요.';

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
  String get hospital_nearbyEmptyBody => '위치가 확인된 병원 가운데 가까운 곳이 없어요.';

  @override
  String get hospital_nearRegions => '가까운 지역이지만 정확한 위치를 몰라요';

  @override
  String hospital_unlocated(int count) {
    return '정확한 위치를 모르는 병원이 다른 지역에 $count곳 더 있어요. 지역을 골라 확인해 보세요.';
  }

  @override
  String get hospital_regionEmpty => '이 지역에서 아는 조류 진료 병원이 없어요';

  @override
  String get hospital_listEmpty => '아직 등록된 병원이 없어요';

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
  String get hospital_distanceUnknown => '거리 모름';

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
  String get hospital_hoursUnknown => '시간 확인 필요';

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
  String get hospital_pending => '확인 예정 · 전화 후 방문';

  @override
  String get hospital_pendingBody =>
      '공개된 자료를 옮긴 정보라 지금과 다를 수 있어요. 새를 진료하는지 전화로 확인한 뒤 방문해 주세요.';

  @override
  String hospital_confirmedOn(String date) {
    return '$date에 병원에 확인했어요';
  }

  @override
  String get hospital_nightUnknown => '야간 조류 진료는 확인 안 됨';

  @override
  String get hospital_nightNo => '밤에는 새를 진료하지 않아요';

  @override
  String get hospital_noPhone => '전화번호 모름';

  @override
  String get hospital_noPhoneBody =>
      '아직 전화번호를 몰라요. 지도에서 병원을 찾아 전화해 본 뒤 방문해 주세요.';

  @override
  String get hospital_phoneUnconfirmed => '전화번호 확인 안 됨';

  @override
  String get hospital_phoneUnconfirmedBody => '공공 자료의 번호라 다를 수 있어요';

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
  String get hospital_hoursUnknownBody => '진료 시간을 아직 몰라요. 가기 전에 전화로 물어봐 주세요.';

  @override
  String get hospital_hoursHospitalOnly => '병원 전체 시간이에요. 새를 보는 시간은 다를 수 있어요.';

  @override
  String get hospital_hoursBird => '새를 진료하는 시간이에요';

  @override
  String get hospital_address => '주소';

  @override
  String get hospital_addressUnknown => '주소를 아직 몰라요';

  @override
  String get hospital_addressPartial => '자세한 주소는 아직 몰라요';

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
  String get hospital_mapSearchNote =>
      '정확한 위치를 몰라 이름과 주소로 검색해요. 찾은 곳이 맞는지 확인해 주세요.';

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
  String get birdPhotos_deleteMessage => '사진과 확인 결과가 지워지고 되돌릴 수 없어요.';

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
  String get birdDelete_streak => '이 새만 기록한 날은 연속 기록에서 빠져요.';

  @override
  String get birdDelete_kept => '등록한 사료와 앵박사와 나눈 대화는 남아요.';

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
  String get friend_shareNotice => '친구에게는 연속 기록, 오늘 기록했는지, 대략적인 상태만 공유돼요';

  @override
  String get friend_acceptNotice => '수락하면 서로의 연속 기록, 오늘 기록했는지, 대략적인 상태가 보여요';

  @override
  String get friend_gone => '친구 목록에 없는 사람이에요';

  @override
  String get faq_friendQ => '친구에게 무엇이 보여요?';

  @override
  String get faq_friendA =>
      '내 이름, 연속 기록 일수, 오늘 기록했는지, 대략적인 상태(안정·변화 있음)만 보여요. 새 이름, 체중 수치, 사진, 메모, 상담 내용은 보이지 않아요.';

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
  String get hospital_emergency => '응급 진료';

  @override
  String hospital_emergencyCount(int count) {
    return '야간 조류 진료가 확인된 곳만 · $count곳';
  }

  @override
  String get hospital_emergencyNoneTitle => '밤에 새를 진료한다고 확인된 병원이 아직 없어요';

  @override
  String get hospital_emergencyNoneHereTitle => '여기에는 밤에 새를 진료한다고 확인된 병원이 없어요';

  @override
  String get hospital_emergencyNoneBody =>
      '아래 병원에 먼저 전화해서 지금 새를 볼 수 있는지 물어보세요. 이름에 \'24시\'가 있어도 밤에 새를 보는지는 확인되지 않았어요.';

  @override
  String get hospital_emergencyNoPhones =>
      '전화번호를 아는 병원도 아직 없어요. 전체 목록에서 지도로 찾아 전화해 보세요.';

  @override
  String hospital_emergencySeeConfirmed(int count) {
    return '확인된 $count곳 전국에서 보기';
  }

  @override
  String hospital_callFirstTitle(int count) {
    return '먼저 전화해 볼 병원 · $count곳';
  }

  @override
  String get hospital_callFirstElsewhere =>
      '찾는 곳에는 전화번호를 아는 병원이 없어요. 다른 지역의 병원을 가까운 순으로 보여 드려요.';

  @override
  String get hospital_showAll => '전체 병원 목록 보기';

  @override
  String get hospital_hospitalOpenOnly => '병원은 진료 시간이에요 · 새를 보는지는 전화로 확인';

  @override
  String hospital_nightConfirmedOn(String date) {
    return '야간 조류 진료 확인됨 · $date';
  }

  @override
  String hospital_nightOutdated(String date) {
    return '야간 조류 진료는 $date에 확인해서 다시 확인이 필요해요';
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
    return '확인한 지 오래됐어요 · 전화로 확인하세요 ($date 확인)';
  }

  @override
  String get hospital_outdatedBody =>
      '새 진료, 전화번호, 진료 시간이 그사이 바뀌었을 수 있어요. 새를 진료하는지 전화로 확인한 뒤 방문해 주세요.';

  @override
  String get hospital_hoursOutdated => '전에 확인한 시간이라 바뀌었을 수 있어요';

  @override
  String get hospital_phoneOutdated => '전에 확인한 번호라 바뀌었을 수 있어요';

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
  String graph_weightTotal(String name, int count) {
    return '$name의 체중 총 $count일 기록 중';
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
    return '먹은 양을 적은 $days일의 하루 평균 ${grams}g';
  }

  @override
  String graph_foodUnknown(int days) {
    return '먹은 양을 모르는 $days일은 평균에서 뺐어요';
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
    return '같은 품종 성체에서 알맞다고 보는 체중 범위($range)예요. Perch Care의 품종 체중표에 있는 값이고, 수의사 검토는 아직 받지 않았어요. 성별이나 타고난 몸집에 따라 알맞은 체중이 다를 수 있으니 수의사 상담과 함께 참고해 주세요.';
  }

  @override
  String get graph_referenceGrowing => '자라는 새는 성체의 참고 체중과 비교하지 않아요';

  @override
  String get graph_referenceNone => '품종을 모르거나 체중표에 없어서 참고 체중을 보여 드리지 않아요';

  @override
  String get graph_referenceReview => '이 품종의 참고 체중은 확인하는 중이라 아직 보여 드리지 않아요';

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
  String get graph_weekly => '선은 한 주마다 기록한 날의 평균이에요';
}
