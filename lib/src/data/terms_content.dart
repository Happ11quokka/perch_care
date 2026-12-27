/// 약관 유형
enum TermsType {
  termsOfService,
  privacyPolicy,
  marketing,
}

/// 약관 내용 데이터 (다국어 지원)
class TermsContent {
  TermsContent._();

  /// 지금 보여 주는 세 글의 시행일. 동의와 함께 서버에 남긴다. 글을 고치면 함께 바꾼다.
  /// 이 값 하나만 올리면 앞선 글에 동의한 사용자에게 앱을 켤 때 한 번 더 묻는다.
  static const String version = '2026-12-28';

  static String getContent(TermsType type, {String locale = 'ko'}) {
    switch (type) {
      case TermsType.termsOfService:
        return switch (locale) {
          'zh' => _termsOfServiceZh,
          'en' => _termsOfServiceEn,
          _ => _termsOfServiceKo,
        };
      case TermsType.privacyPolicy:
        return switch (locale) {
          'zh' => _privacyPolicyZh,
          'en' => _privacyPolicyEn,
          _ => _privacyPolicyKo,
        };
      case TermsType.marketing:
        return switch (locale) {
          'zh' => _marketingZh,
          'en' => _marketingEn,
          _ => _marketingKo,
        };
    }
  }

  // ─── 한국어 ───

  static const String _termsOfServiceKo = '''
제1조 (목적)
이 약관은 퍼치(이하 "회사")가 제공하는 반려동물 건강 관리 서비스 "퍼치케어"(이하 "서비스")의 이용과 관련하여 회사와 이용자 간의 권리, 의무 및 책임사항, 기타 필요한 사항을 규정함을 목적으로 합니다.

제2조 (정의)
① "서비스"란 회사가 제공하는 반려동물 건강 관리, AI 건강 체크, 체중 추적, 사료·음수 기록 등 관련 제반 서비스를 의미합니다.
② "이용자"란 이 약관에 따라 회사가 제공하는 서비스를 이용하는 회원을 말합니다.
③ "회원"이란 회사에 개인정보를 제공하여 회원등록을 한 자로서, 서비스를 계속적으로 이용할 수 있는 자를 말합니다.

제3조 (약관의 효력 및 변경)
① 이 약관은 서비스를 이용하고자 하는 모든 이용자에 대하여 그 효력을 발생합니다.
② 회사는 관련 법령을 위배하지 않는 범위에서 이 약관을 개정할 수 있으며, 약관이 변경된 경우에는 변경된 약관의 내용과 시행일을 정하여, 그 시행일의 7일 전부터 시행일 전일까지 공지합니다.
③ 이용자가 변경된 약관에 동의하지 않는 경우, 서비스 이용을 중단하고 탈퇴할 수 있습니다.

제4조 (서비스의 제공)
① 회사는 다음과 같은 서비스를 제공합니다.
  1. 반려동물 건강 정보 관리 서비스
  2. AI 기반 건강 체크 서비스
  3. 체중 추적 및 분석 서비스
  4. 사료 및 음수 기록 서비스
  5. 건강 백과사전 서비스
  6. 푸시 알림 서비스 (건강 기록 리마인더 등)
  7. AI 비전 건강체크 서비스 (이미지 기반 건강 분석)
  8. 품종별 표준 체중 정보 서비스
  9. BHI(Bird Health Index) 건강 점수 서비스
  10. AI 대화 기록 저장 서비스
  11. 기타 회사가 추가 개발하거나 제휴를 통해 이용자에게 제공하는 서비스
② 회사는 서비스 개선 및 이용자 편의를 위해 푸시 알림을 발송할 수 있으며, 이용자는 기기 설정을 통해 알림 수신을 거부할 수 있습니다.

제5조 (서비스의 중단)
① 회사는 컴퓨터 등 정보통신설비의 보수점검, 교체 및 고장, 통신의 두절 등의 사유가 발생한 경우에는 서비스의 제공을 일시적으로 중단할 수 있습니다.
② 회사는 제1항의 사유로 서비스의 제공이 일시적으로 중단됨으로 인하여 이용자 또는 제3자가 입은 손해에 대하여 배상합니다. 단, 회사에 고의 또는 과실이 없는 경우에는 그러하지 아니합니다.

제6조 (회원가입)
① 이용자는 회사가 정한 가입 양식에 따라 회원정보를 기입한 후 이 약관에 동의한다는 의사표시를 함으로서 회원가입을 신청합니다.
② 회사는 제1항과 같이 회원으로 가입할 것을 신청한 이용자 중 다음 각 호에 해당하지 않는 한 회원으로 등록합니다.

제7조 (회원 탈퇴 및 자격 상실)
① 회원은 회사에 언제든지 탈퇴를 요청할 수 있으며 회사는 즉시 회원탈퇴를 처리합니다.
② 회원이 다음 각 호의 사유에 해당하는 경우, 회사는 회원자격을 제한 및 정지시킬 수 있습니다.
  1. 가입 신청 시에 허위 내용을 등록한 경우
  2. 다른 사람의 서비스 이용을 방해하거나 그 정보를 도용하는 등 전자상거래 질서를 위협하는 경우
  3. 서비스를 이용하여 법령 또는 이 약관이 금지하거나 공서양속에 반하는 행위를 하는 경우

제8조 (이용자의 의무)
① 이용자는 다음 행위를 하여서는 안 됩니다.
  1. 신청 또는 변경 시 허위내용의 등록
  2. 타인의 정보 도용
  3. 회사가 게시한 정보의 변경
  4. 회사가 정한 정보 이외의 정보 등의 송신 또는 게시
  5. 회사 기타 제3자의 저작권 등 지적재산권에 대한 침해
  6. 회사 기타 제3자의 명예를 손상시키거나 업무를 방해하는 행위

제9조 (면책조항)
① 회사는 천재지변 또는 이에 준하는 불가항력으로 인하여 서비스를 제공할 수 없는 경우에는 서비스 제공에 관한 책임이 면제됩니다.
② 회사는 이용자의 귀책사유로 인한 서비스 이용의 장애에 대하여는 책임을 지지 않습니다.
③ AI 건강 체크 및 AI 백과사전 서비스는 참고용 정보를 제공하며, 전문 수의사의 진단을 대체하지 않습니다. 회사는 AI 분석 결과의 정확성에 대해 보증하지 않습니다.
④ 회사는 서비스 품질 향상을 위해 AI 백과사전 및 AI 비전 서비스의 이용 메타데이터(질문 길이, 응답 시간, 분석 모드 등)를 기록할 수 있습니다.
⑤ AI 비전 분석을 위해 업로드된 이미지는 분석 및 기록 보관 목적으로 사용되며, 업로드 후 30일 경과 시 자동 삭제됩니다.

제10조 (분쟁 해결)
이 약관에 명시되지 않은 사항은 관계 법령 및 상관례에 따릅니다.

부칙
이 약관은 2026년 3월 7일부터 시행합니다.
''';

  static const String _privacyPolicyKo = '''
퍼치케어 개인정보처리방침

퍼치(이하 "회사")는 앱 "퍼치케어"와 웹사이트(perch.ai.kr)를 운영하며, 「개인정보 보호법」에 따라 개인정보를 처리합니다. 이 방침은 앱과 웹사이트에 함께 적용됩니다.

1. 계정 정보
가입과 로그인에 필요한 정보입니다.
 - 이메일, 비밀번호, 닉네임: 비밀번호는 알아볼 수 없게 바꾼 값만 저장합니다.
 - 소셜 로그인 정보: Google이나 Apple(예전 버전은 Kakao)이 알려 주는 고유 번호, 이메일, 이름
 - 동의 기록: 약관에 동의한 날짜와 동의한 글의 버전, 만 14세 이상이라는 확인

2. 새와 기록
이용자가 직접 적는 정보입니다.
 - 새의 이름, 종, 품종, 생일이나 나이, 데려온 날, 성별
 - 체중, 먹은 사료, 기운, 메모, 등록한 사료. 예전 버전에서 적은 물과 일정
 - 프로필 사진은 휴대폰에만 저장하고 서버로 보내지 않습니다.

3. 사진 확인과 성분표 읽기
 - 새 사진: 사진 확인에 올린 사진은 30일 동안 보관한 뒤 자동으로 지웁니다. 저장하기 전에 사진에 든 촬영 위치를 지웁니다.
 - 확인 결과: 결과를 적은 글은 지우거나 탈퇴할 때까지 보관합니다.
 - 사료 성분표 사진: 읽은 뒤 저장하지 않습니다.

4. 앵박사 상담
앵박사의 답과 사진 확인 결과는 AI가 만듭니다. 질문과 메모는 적은 그대로 AI 회사에 전송되니 이름, 연락처, 주소는 적지 마세요.
 - 질문과 답, 답할 때 쓴 새의 기록과 사진 확인 결과를 저장합니다.
 - 새나 사진 확인 결과를 지워도 지난 상담에 적힌 내용은 남습니다. 상담은 따로 지울 수 있습니다.

5. 위치
가까운 병원을 찾을 때만 쓰고, 허용하지 않아도 병원 목록을 볼 수 있습니다.
 - 병원까지의 거리는 휴대폰 안에서 계산합니다. 위치를 회사 서버로 보내거나 저장하지 않습니다.
 - 앱에서 지도를 열면 화면에 보이는 지역이 네이버 지도에 전송됩니다. 지도 가운데가 내 위치이면 네이버가 대략 어느 동네인지 알 수 있습니다.

6. 친구
친구 기능을 쓸 때만 처리합니다.
 - 친구 코드, 친구 요청과 관계, 차단, 콕 찌르기와 응원을 저장합니다.
 - 친구에게는 닉네임, 연속 기록, 오늘 기록했는지, 새의 대략적인 상태가 보입니다. 뒤의 두 가지는 설정에서 숨길 수 있습니다.
 - 체중, 사진, 메모, 상담 내용은 친구에게 보이지 않습니다.

7. 신고와 문의
 - AI 글 신고: 앵박사의 답이나 사진 확인 결과를 신고하면 고른 까닭과 적은 내용을 저장합니다. 운영자는 신고한 글과 그 앞의 질문을 읽습니다. 신고한 상담이나 결과를 지우면 신고도 지워집니다.
 - 병원 정보 신고: 고른 항목과 적은 내용을 저장하고 병원에 확인하는 데 씁니다.
 - 웹사이트 문의: 이름, 이메일, 문의 내용을 답하는 데 씁니다.

8. 공유 링크
병원에 보여 줄 요약 링크를 만들면 받은 사람은 누구나 7일 동안 로그인 없이 볼 수 있고, 중간에 취소할 수 없습니다. 새의 이름, 종, 나이, 성별과 최근 30일의 체중, 기운, 메모, 사진 확인 결과가 보입니다. 사진과 이용자의 정보는 보이지 않습니다.

9. 자동으로 생기는 정보
 - 알림: 기기의 알림 주소(FCM 토큰), 기기 종류, 언어, 시간대. 토큰은 로그아웃하거나 탈퇴하면 지웁니다.
 - 접속 기록: 접속 IP, 접속한 시각, 요청한 주소
 - AI 처리 기록: 질문과 답의 길이, 걸린 시간, 쓴 모델, 사진 크기. 이용 횟수를 세고 오류를 고치는 데 씁니다.
 - 이용 통계: 어떤 화면과 기능을 쓰는지, 기기 정보, 앱이 만든 임의의 번호. 3.0.0부터는 약관에 동의한 뒤에만 모으고 설정에서 끌 수 있습니다. 광고 식별자는 모으지 않습니다.

10. 쓰는 목적
 - 회원 관리, 기록 저장, 건강 변화 안내, 상담과 사진 확인
 - 기록 알림과 서비스 공지
 - 신고와 문의 처리, 부정 이용 방지
 - 서비스 개선과 오류 수정

11. 보관과 삭제
따로 적지 않은 정보는 이용자가 지우거나 탈퇴할 때까지 보관합니다. 탈퇴하면 계정, 새, 기록, 사진, 상담, 친구, 신고를 서버와 그 휴대폰에서 바로 지우며 되돌릴 수 없습니다. 다만 아래는 잠시 남을 수 있습니다.
 - OpenAI가 받은 내용: 부정 이용을 살피기 위해 최대 30일
 - 이용 통계: 이용자를 알아볼 수 없는 상태로 최대 14개월
 - 서버의 백업과 접속 기록: 정해진 기간이 지나면 자동으로 지워짐
 - 법에서 보관하도록 정한 정보: 그 법이 정한 기간

12. 다른 사람에게 주는 경우
회사는 개인정보를 팔지 않습니다. 이용자가 동의했거나 법에 따라 요구받은 경우가 아니면 아래의 외부 서비스 말고는 다른 곳에 주지 않습니다.

13. 외부 서비스
서비스를 운영하려고 아래 회사에 처리를 맡깁니다. 정보가 미국 등 해외에서 처리될 수 있습니다.
 - OpenAI (미국): 앵박사 답변, 사진 확인, 사료 성분표 읽기. 이 기능을 쓸 때마다 질문과 최근 대화, 고른 새의 이름·종·나이·성별과 최근 30일 기록(체중, 먹은 양, 기운, 메모), 사진 확인 결과, 올린 사진이 암호화되어 전송됩니다. 이메일과 회원 번호는 보내지 않습니다. 이 기능을 쓰지 않으면 전송하지 않으며, 기록 기능은 그대로 쓸 수 있습니다.
 - LangChain (미국): AI가 답하는 데 걸린 시간, 모델, 처리량. 질문, 답, 사진은 보내지 않습니다.
 - Railway (미국): 서버, 데이터베이스, 사진 파일 보관
 - Google: 푸시 알림(알림 주소와 알림 글), 이용 통계, 인증 메일, Google 로그인, 웹사이트 문의 보관
 - Apple: Apple 로그인, iPhone 푸시 알림
 - 네이버 지도: 지도를 열 때 화면에 보이는 지역과 접속 IP
 - Kakao: 예전 버전의 로그인 확인
 - Vercel (미국): 웹사이트 운영

14. 안전을 위한 조치
 - 앱과 서버 사이의 통신을 암호화합니다.
 - 비밀번호는 되돌릴 수 없는 방식으로 바꾸어 저장합니다.
 - 운영에 필요한 사람만 정보에 접근합니다.

15. 이용자의 권리와 탈퇴
언제든지 자신의 정보를 보고, 고치고, 지우고, 처리를 멈추도록 요구할 수 있습니다.
 - 앱: 프로필 > 설정에서 정보를 고치거나 기록을 내려받고, 회원 탈퇴를 할 수 있습니다.
 - 앱을 쓸 수 없을 때: https://perch.ai.kr/ko/delete-account 의 안내에 따라 이메일로 요청할 수 있습니다.

16. 개인정보 보호 문의
 - 담당: 퍼치 개인정보보호팀
 - 이메일: contact@perch.ai.kr

17. 방침이 바뀔 때
바뀐 내용과 시행일을 앱과 웹사이트에서 알리고, 필요하면 다시 동의를 받습니다.

시행일: 2026년 12월 28일
''';

  // ─── English ───

  static const String _termsOfServiceEn = '''
Article 1 (Purpose)
These Terms of Service govern the rights, obligations, and responsibilities between Perch (hereinafter "the Company") and users regarding the use of the pet health management service "Perch Care" (hereinafter "the Service").

Article 2 (Definitions)
1. "Service" refers to all services provided by the Company, including pet health management, AI health checks, weight tracking, food and water intake recording, and related services.
2. "User" refers to a member who uses the Service in accordance with these Terms.
3. "Member" refers to a person who has registered as a member by providing personal information to the Company and can continuously use the Service.

Article 3 (Effect and Amendment of Terms)
1. These Terms shall be effective for all users who wish to use the Service.
2. The Company may amend these Terms to the extent that they do not violate applicable laws. When Terms are changed, the Company shall announce the amended Terms and the effective date at least 7 days before the effective date.
3. If a user does not agree with the amended Terms, the user may discontinue use of the Service and withdraw membership.

Article 4 (Provision of Service)
1. The Company provides the following services:
  a. Pet health information management
  b. AI-based health check service
  c. Weight tracking and analysis
  d. Food and water intake recording
  e. Health encyclopedia service
  f. Push notification service (health record reminders, etc.)
  g. AI Vision Health Check service (image-based health analysis)
  h. Breed-specific standard weight information service
  i. BHI (Bird Health Index) health scoring service
  j. AI chat history storage service
  k. Other services developed or provided through partnerships
2. The Company may send push notifications for service improvement and user convenience. Users can opt out of notifications through device settings.

Article 5 (Service Interruption)
1. The Company may temporarily suspend the Service due to maintenance, replacement, malfunction of IT equipment, or communication disruptions.
2. The Company shall compensate for damages incurred by users or third parties due to temporary service suspension under Paragraph 1, unless the Company is free from intention or negligence.

Article 6 (Membership Registration)
1. Users apply for membership by filling in member information according to the registration form prescribed by the Company and expressing consent to these Terms.
2. The Company shall register applicants as members unless they fall under any disqualifying conditions.

Article 7 (Membership Withdrawal and Disqualification)
1. Members may request withdrawal at any time, and the Company shall process the withdrawal immediately.
2. The Company may restrict or suspend membership if a member:
  a. Registered false information during registration
  b. Interfered with others' use of the Service or misappropriated their information
  c. Engaged in activities prohibited by law or these Terms, or activities against public morals

Article 8 (User Obligations)
1. Users shall not engage in the following activities:
  a. Registering false information during application or modification
  b. Misappropriating others' information
  c. Altering information posted by the Company
  d. Transmitting or posting information other than that designated by the Company
  e. Infringing on intellectual property rights of the Company or third parties
  f. Damaging the reputation of or interfering with the business of the Company or third parties

Article 9 (Disclaimer)
1. The Company shall be exempt from liability for service provision when it cannot provide the Service due to force majeure such as natural disasters.
2. The Company shall not be liable for service interruptions caused by the user's own fault.
3. AI health check and AI encyclopedia services provide reference information only and do not replace professional veterinary diagnosis. The Company does not guarantee the accuracy of AI analysis results.
4. The Company may record usage metadata (question length, response time, analysis mode, etc.) for AI encyclopedia and AI vision service quality improvement.
5. Images uploaded for AI vision analysis are used for analysis and record-keeping purposes and are automatically deleted 30 days after upload.

Article 10 (Dispute Resolution)
Matters not specified in these Terms shall be governed by applicable laws and customs.

Addendum
These Terms shall be effective from March 7, 2026.
''';

  static const String _privacyPolicyEn = '''
Perch Care Privacy Policy

Perch ("we") runs the Perch Care app and the website perch.ai.kr, and handles personal information in line with the Korean Personal Information Protection Act. This policy covers both the app and the website.

1. Account information
We need this for sign-up and login.
 - Email, password and nickname: We store only a scrambled form of your password that cannot be turned back.
 - Social login information: The identifier, email and name that Google or Apple (Kakao in older versions) gives us
 - Consent records: When you agreed to our terms, which version you agreed to, and your confirmation that you are 14 or older

2. Birds and records
You enter this yourself.
 - Your bird's name, species, breed, birth date or age, the day it came home, and sex
 - Weight, food, energy, notes and the foods you register. Water and schedules entered in older versions
 - Profile pictures stay on your phone and are not sent to our server.

3. Photo checks and food labels
 - Bird photos: Photos you upload for a photo check are kept for 30 days and then deleted automatically. We remove the location stored in the photo before saving it.
 - Check results: The written result is kept until you delete it or delete your account.
 - Food label photos: Not stored after they are read.

4. Chats with Dr. Parrot
Dr. Parrot's answers and photo check results are written by AI. Questions and notes are sent to an AI company exactly as you wrote them, so please leave out names, phone numbers and addresses.
 - We store your questions, the answers, and the bird records and photo check results used for them.
 - If you delete a bird or a photo check result, what past chats say about it remains. You can delete chats separately.

5. Location
Used only to find nearby clinics. You can see the clinic list without allowing it.
 - Distances are worked out on your phone. We do not send your location to our server or store it.
 - When you open the map in the app, the area shown is sent to NAVER Map. If the map is centered on you, NAVER can tell roughly which neighborhood you are in.

6. Friends
Handled only if you use the friends feature.
 - We store your friend code, friend requests and connections, blocks, pokes and cheers.
 - Friends see your nickname, your streak, whether you recorded today and your birds' general status. You can hide the last two in Settings.
 - Friends never see weights, photos, notes or chats.

7. Reports and inquiries
 - Reports about AI text: If you report an answer or a photo check result, we store the reason you chose and what you wrote. We read the reported text and the question before it. Deleting the chat or result you reported deletes the report too.
 - Reports about clinic details: We store what you chose and wrote, and use it to check with the clinic.
 - Website inquiries: We use your name, email and message to reply.

8. Shared links
If you create a summary link for a vet, anyone who has the link can open it for 7 days without logging in, and it cannot be cancelled early. It shows your bird's name, species, age and sex, and the last 30 days of weight, energy, notes and photo check results. It does not show photos or information about you.

9. Information created automatically
 - Notifications: Your device's notification address (FCM token), device type, language and time zone. The token is deleted when you log out or delete your account.
 - Access records: IP address, time of access and the address requested
 - AI processing records: Length of questions and answers, time taken, model used and photo size. We use these to count usage and fix errors.
 - Usage statistics: Which screens and features are used, device information, and a random number made by the app. From version 3.0.0 we collect these only after you agree to our terms, and you can turn them off in Settings. We do not collect advertising identifiers.

10. Why we use it
 - Managing accounts, saving records, pointing out changes, chats and photo checks
 - Record reminders and service notices
 - Handling reports and inquiries, and preventing misuse
 - Improving the service and fixing errors

11. Keeping and deleting
Unless stated otherwise, we keep information until you delete it or delete your account. When you delete your account, your account, birds, records, photos, chats, friends and reports are deleted right away from our server and that phone, and cannot be restored. The following may remain for a while:
 - What OpenAI received: up to 30 days, to watch for misuse
 - Usage statistics: up to 14 months, in a form that does not identify you
 - Server backups and access records: deleted automatically after a set period
 - Information we must keep by law: for the period the law sets

12. Sharing with others
We do not sell personal information. Apart from the services below, we do not give it to anyone unless you agree or the law requires it.

13. External services
We rely on these companies to run the service. Information may be processed abroad, including in the United States.
 - OpenAI (United States): Dr. Parrot answers, photo checks, and reading food labels. Each time you use one of these features, your question and recent messages, the selected bird's name, species, age, and sex, its records from the last 30 days (weight, food, energy, notes), photo check results, and any photo you upload are sent in encrypted form. Your email address and member ID are not sent. Nothing is sent if you do not use these features, and record keeping works without them.
 - LangChain (United States): Time taken, model and amount of processing for AI answers. Questions, answers and photos are not sent.
 - Railway (United States): Hosting of the server, database and photo files
 - Google: Push notifications (notification address and text), usage statistics, verification emails, Google login, and storage of website inquiries
 - Apple: Apple login and iPhone push notifications
 - NAVER Map: The area shown and your IP address when you open the map
 - Kakao: Login checks for older versions
 - Vercel (United States): Website hosting

14. Keeping it safe
 - Traffic between the app and our server is encrypted.
 - Passwords are stored in a form that cannot be reversed.
 - Only people who need it to run the service can access the information.

15. Your rights and deleting your account
You can ask to see, correct or delete your information, or to stop its processing, at any time.
 - In the app: go to Profile > Settings to change your information, export your records or delete your account.
 - Without the app: follow the steps at https://perch.ai.kr/en/delete-account to ask by email.

16. Privacy contact
 - Team: Perch Privacy Team
 - Email: contact@perch.ai.kr

17. When this policy changes
We announce the changes and their effective date in the app and on the website, and ask for your consent again when needed.

Effective date: December 28, 2026
''';

  // ─── 中文 ───

  static const String _termsOfServiceZh = '''
第一条（目的）
本条款旨在规定Perch（以下简称"公司"）提供的宠物健康管理服务"Perch Care"（以下简称"服务"）的使用相关事项，包括公司与用户之间的权利、义务及责任事项等。

第二条（定义）
① "服务"是指公司提供的宠物健康管理、AI健康检查、体重追踪、饲料及饮水记录等相关所有服务。
② "用户"是指根据本条款使用公司提供的服务的会员。
③ "会员"是指向公司提供个人信息并完成注册，可持续使用服务的人。

第三条（条款的效力及变更）
① 本条款对所有希望使用服务的用户生效。
② 公司可在不违反相关法律法规的范围内修订本条款。条款变更时，公司将在生效日前7天公告变更内容和生效日期。
③ 用户不同意变更后的条款时，可停止使用服务并注销账户。

第四条（服务的提供）
① 公司提供以下服务：
  1. 宠物健康信息管理服务
  2. 基于AI的健康检查服务
  3. 体重追踪及分析服务
  4. 饲料及饮水记录服务
  5. 健康百科服务
  6. 推送通知服务（健康记录提醒等）
  7. AI视觉健康检查服务（基于图像的健康分析）
  8. 品种标准体重信息服务
  9. BHI（Bird Health Index）健康评分服务
  10. AI对话记录存储服务
  11. 公司另行开发或通过合作向用户提供的其他服务
② 公司可为改善服务和方便用户发送推送通知，用户可通过设备设置拒绝接收通知。

第五条（服务的中断）
① 因信息通信设备的维修、更换、故障或通信中断等原因，公司可暂时中断服务。
② 因第一项原因导致服务暂时中断，给用户或第三方造成损害的，公司应予以赔偿。但公司无故意或过失的情况除外。

第六条（会员注册）
① 用户按照公司规定的注册格式填写信息，并表示同意本条款，即可申请注册。
② 公司对申请注册的用户，除符合以下各项情形外，均予以注册。

第七条（会员退出及资格丧失）
① 会员可随时向公司申请退出，公司将立即处理。
② 会员存在以下情形时，公司可限制或暂停其会员资格：
  1. 注册时登记虚假信息的
  2. 妨碍他人使用服务或盗用他人信息等威胁电子商务秩序的
  3. 利用服务从事法律法规或本条款禁止的行为，或违反公序良俗的

第八条（用户的义务）
① 用户不得从事以下行为：
  1. 申请或变更时登记虚假信息
  2. 盗用他人信息
  3. 篡改公司发布的信息
  4. 发送或发布公司规定以外的信息
  5. 侵犯公司及第三方的著作权等知识产权
  6. 损害公司及第三方的名誉或妨碍其业务

第九条（免责条款）
① 因不可抗力（如自然灾害等）导致无法提供服务时，公司免除服务提供责任。
② 因用户自身原因导致的服务使用障碍，公司不承担责任。
③ AI健康检查及AI百科服务仅提供参考信息，不能替代专业兽医诊断。公司不保证AI分析结果的准确性。
④ 公司可记录AI百科及AI视觉服务的使用元数据（提问长度、响应时间、分析模式等）以提升服务质量。
⑤ 为AI视觉分析上传的图片用于分析及记录保管目的，上传30天后自动删除。

第十条（争议解决）
本条款未规定的事项，按照相关法律法规及商业惯例处理。

附则
本条款自2026年3月7日起施行。
''';

  static const String _privacyPolicyZh = '''
Perch Care 隐私政策

Perch（以下简称“我们”）运营应用 Perch Care 和网站 perch.ai.kr，并依据韩国《个人信息保护法》处理个人信息。本政策同时适用于应用和网站。

1. 账号信息
用于注册和登录。
 - 邮箱、密码、昵称: 密码只以无法还原的形式保存。
 - 第三方登录信息: Google 或 Apple（旧版本为 Kakao）提供的标识符、邮箱和名字
 - 同意记录: 您同意条款的日期、所同意的版本，以及已满 14 周岁的确认

2. 鸟和记录
由您自己填写。
 - 鸟的名字、种类、品种、生日或年龄、到家日期、性别
 - 体重、食量、精神状态、备注、登记的饲料，以及在旧版本中填写的饮水和日程
 - 头像只保存在手机上，不会发送到服务器。

3. 照片查看和成分表读取
 - 鸟的照片: 为照片查看上传的照片保存 30 天后自动删除。保存前会去除照片中的拍摄位置。
 - 查看结果: 文字结果保存到您删除它或注销账号为止。
 - 饲料成分表照片: 读取后不保存。

4. 鹦鹉博士咨询
鹦鹉博士的回答和照片查看结果由 AI 生成。问题和备注会原样发送给 AI 公司，请勿填写姓名、联系方式或地址。
 - 我们会保存问题、回答，以及回答时使用的鸟的记录和照片查看结果。
 - 即使删除鸟或照片查看结果，以往咨询中写到的内容仍会保留。咨询可以单独删除。

5. 位置
仅用于查找附近的医院。不允许使用位置也可以查看医院列表。
 - 到医院的距离在手机上计算。我们不会把您的位置发送到服务器，也不会保存。
 - 在应用中打开地图时，屏幕显示的区域会发送给 NAVER 地图。如果地图以您的位置为中心，NAVER 可以大致知道您所在的街区。

6. 好友
仅在您使用好友功能时处理。
 - 我们会保存好友码、好友申请和关系、拉黑、戳一戳和加油。
 - 好友可以看到您的昵称、连续记录、今天是否已记录，以及鸟的大致状态。后两项可以在设置中隐藏。
 - 好友看不到体重、照片、备注和咨询内容。

7. 举报和咨询
 - 举报 AI 内容: 举报鹦鹉博士的回答或照片查看结果时，我们会保存您选择的原因和填写的内容，并查看被举报的内容及其前面的问题。删除相关咨询或结果后，举报也会一并删除。
 - 反馈医院信息: 我们会保存您选择和填写的内容，用于向医院核实。
 - 网站咨询: 我们使用您的姓名、邮箱和咨询内容来回复您。

8. 分享链接
生成给医院看的摘要链接后，任何拿到链接的人都可以在 7 天内免登录查看，且无法提前取消。链接会显示鸟的名字、种类、年龄、性别，以及最近 30 天的体重、精神状态、备注和照片查看结果，不会显示照片和您的个人信息。

9. 自动产生的信息
 - 通知: 设备的通知地址（FCM 令牌）、设备类型、语言和时区。退出登录或注销账号时会删除令牌。
 - 访问记录: 访问 IP、访问时间和请求的地址
 - AI 处理记录: 问题和回答的长度、所用时间、所用模型和照片大小，用于统计使用次数和修复错误。
 - 使用统计: 使用了哪些页面和功能、设备信息，以及应用生成的随机编号。从 3.0.0 版本起，仅在您同意条款后收集，并可在设置中关闭。我们不收集广告标识符。

10. 使用目的
 - 管理账号、保存记录、提示健康变化、咨询和照片查看
 - 记录提醒和服务公告
 - 处理举报和咨询，防止滥用
 - 改进服务和修复错误

11. 保存与删除
除另有说明外，信息会保存到您删除它或注销账号为止。注销后，账号、鸟、记录、照片、咨询、好友和举报会立即从服务器和该手机上删除，且无法恢复。但以下内容可能会保留一段时间：
 - OpenAI 收到的内容：为监测滥用，最长 30 天
 - 使用统计：以无法识别您身份的形式，最长 14 个月
 - 服务器备份和访问记录：到期后自动删除
 - 法律要求保存的信息：法律规定的期限

12. 向他人提供
我们不会出售个人信息。除下列外部服务外，未经您同意或法律要求，我们不会向他人提供。

13. 外部服务
为运营服务，我们委托以下公司处理信息。信息可能在美国等境外地区处理。
 - OpenAI（美国）: 鹦鹉博士回答、照片查看、读取饲料成分表。每次使用这些功能时，您的问题和最近的对话、所选鸟的名字、品种、年龄、性别及最近30天的记录（体重、食量、精神状态、备注）、照片查看结果以及您上传的照片会加密传输。不会发送电子邮箱和会员编号。不使用这些功能就不会传输，记录功能仍可照常使用。
 - LangChain（美国）: AI 回答所用的时间、模型和处理量。不会发送问题、回答和照片。
 - Railway（美国）: 保管服务器、数据库和照片文件
 - Google: 推送通知（通知地址和通知内容）、使用统计、验证邮件、Google 登录、保存网站咨询
 - Apple: Apple 登录、iPhone 推送通知
 - NAVER 地图: 打开地图时屏幕显示的区域和访问 IP
 - Kakao: 旧版本的登录验证
 - Vercel（美国）: 网站运营

14. 安全措施
 - 应用与服务器之间的通信经过加密。
 - 密码以无法还原的方式保存。
 - 只有运营所需的人员才能访问信息。

15. 您的权利与注销
您可以随时要求查看、更正、删除自己的信息，或停止处理。
 - 在应用中：前往“我的 > 设置”修改信息、导出记录或注销账号。
 - 无法使用应用时：请按照 https://perch.ai.kr/zh/delete-account 的说明通过邮件申请。

16. 隐私咨询
 - 负责: Perch 隐私保护团队
 - 邮箱: contact@perch.ai.kr

17. 政策变更
我们会在应用和网站上公布变更内容和生效日期，并在需要时重新征求您的同意。

生效日期: 2026年12月28日
''';

  // ─── 마케팅 정보 수신 동의 ───

  static const String _marketingKo = '''
마케팅 정보 수신 동의

퍼치케어(이하 "회사")는 이용자에게 유용한 정보를 제공하기 위해 아래와 같이 마케팅 정보를 수집·이용하고자 합니다.

1. 수집·이용 목적
 - 신규 서비스 및 기능 안내
 - 이벤트, 프로모션 정보 제공
 - 맞춤형 반려동물 건강 관리 팁 제공
 - 서비스 이용 통계 분석 및 서비스 개선

2. 수집 항목
 - 이메일 주소, 닉네임
 - 앱 내 서비스 이용 기록 (기록 빈도, 주요 이용 기능)
 - 기기 정보 (푸시 알림 토큰)

3. 보유 및 이용 기간
 - 마케팅 수신 동의 철회 시까지
 - 회원 탈퇴 시 즉시 삭제

4. 마케팅 정보 수신 방법
 - 앱 푸시 알림
 - 이메일

5. 동의 거부권 및 불이익
 - 마케팅 정보 수신 동의는 선택사항이며, 동의하지 않아도 서비스 이용에 제한이 없습니다.
 - 동의 후에도 앱 설정에서 언제든지 수신을 거부할 수 있습니다.

본 동의는 2026년 3월 7일부터 적용됩니다.
''';

  static const String _marketingEn = '''
Consent to Receive Marketing Communications

Perch Care ("Company") would like to collect and use the following information to provide useful updates to users.

1. Purpose of Collection and Use
 - Notifications about new services and features
 - Event and promotion information
 - Personalized pet health care tips
 - Service usage analysis and improvement

2. Information Collected
 - Email address, nickname
 - In-app usage records (usage frequency, key features used)
 - Device information (push notification token)

3. Retention Period
 - Until withdrawal of marketing consent
 - Immediately deleted upon account deletion

4. Communication Methods
 - App push notifications
 - Email

5. Right to Refuse
 - Consent to receive marketing communications is optional and does not affect your ability to use the service.
 - You can opt out at any time through the app settings.

This consent is effective from March 7, 2026.
''';

  static const String _marketingZh = '''
营销信息接收同意

Perch Care（以下简称"公司"）希望收集和使用以下信息，以便为用户提供有用的信息。

1. 收集和使用目的
 - 新服务和功能通知
 - 活动和促销信息
 - 个性化宠物健康管理建议
 - 服务使用分析和改进

2. 收集项目
 - 电子邮箱、昵称
 - 应用内使用记录（使用频率、主要使用功能）
 - 设备信息（推送通知令牌）

3. 保留和使用期限
 - 直至撤回营销同意
 - 退出会员时立即删除

4. 营销信息接收方式
 - 应用推送通知
 - 电子邮件

5. 拒绝权利
 - 接收营销信息为可选项，不同意不影响服务使用。
 - 同意后可随时通过应用设置取消接收。

本同意自2026年3月7日起适用。
''';
}
