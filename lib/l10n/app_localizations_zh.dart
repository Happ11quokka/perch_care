// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get common_save => '保存';

  @override
  String get common_cancel => '取消';

  @override
  String get common_confirm => '确认';

  @override
  String get common_close => '关闭';

  @override
  String get common_delete => '删除';

  @override
  String get common_edit => '编辑';

  @override
  String get common_view => '查看';

  @override
  String get common_collapse => '收起';

  @override
  String get btn_start => '开始使用';

  @override
  String get intro_skip => '跳过';

  @override
  String get intro_next => '下一步';

  @override
  String get intro_weightTitle => '每天只需记录一次体重';

  @override
  String get intro_weightBody => '细小的变化也会以趋势呈现';

  @override
  String get intro_askTitle => '觉得不对劲？马上问问';

  @override
  String get intro_askBody => '结合记录和照片为您解答';

  @override
  String get intro_friendTitle => '和朋友一起更容易坚持';

  @override
  String get intro_friendBody => '为彼此的连续记录加油';

  @override
  String get intro_sampleStreak => '第7天';

  @override
  String get intro_sampleToday => '· 今天已记录 1/2 只';

  @override
  String get intro_sampleFriend => '小敏';

  @override
  String get intro_sampleTogether => '一起5天';

  @override
  String get intro_sampleFriendStreak => '21天';

  @override
  String intro_page(int page, int total) {
    return '介绍第 $page 页，共 $total 页';
  }

  @override
  String get login_headline => '从今天开始\n记录爱鸟的健康';

  @override
  String get login_continueEmail => '使用邮箱继续';

  @override
  String get email_continue => '继续';

  @override
  String get email_welcomeBack => '欢迎回来';

  @override
  String get email_forgotPassword => '忘记密码';

  @override
  String get email_createPassword => '请设置密码';

  @override
  String get email_passwordAgain => '再次输入';

  @override
  String get email_passwordRule => '至少8位，包含字母和数字';

  @override
  String get reset_title => '重设密码';

  @override
  String reset_codeSent(String email) {
    return '已将6位验证码发送至 $email';
  }

  @override
  String get reset_codeLabel => '6位验证码';

  @override
  String get reset_codeRequired => '请输入完整的6位验证码';

  @override
  String get reset_linkAgain => '之前关联的 Apple 或 Google 可能需要重新关联';

  @override
  String get reset_submit => '修改';

  @override
  String get reset_resend => '重新获取验证码';

  @override
  String get reset_tooMany => '尝试次数过多，请稍后重新获取验证码';

  @override
  String get account_existsGoogle => '此邮箱已通过 Google 注册';

  @override
  String get account_existsApple => '此邮箱已通过 Apple 注册';

  @override
  String get account_existsEmail => '此邮箱已通过密码注册';

  @override
  String get account_exists => '此邮箱已有账号';

  @override
  String get account_existsBody => '要继续登录同一个账号吗？';

  @override
  String get account_noMethodBody => '此设备无法使用原来的登录方式。设置密码后即可用邮箱登录。';

  @override
  String get account_unlinked => '此登录方式已与账号解除关联';

  @override
  String get account_unlinkedBody =>
      '请用您账号的邮箱登录，然后在设置中重新关联。如果没有密码，可以点“忘记密码”来设置。';

  @override
  String get account_continueGoogle => '使用 Google 继续';

  @override
  String get account_continueApple => '使用 Apple 继续';

  @override
  String get account_createPassword => '设置密码';

  @override
  String get account_otherMethods => '查看其他方式';

  @override
  String get login_google => '使用Google登录';

  @override
  String get login_apple => '使用Apple登录';

  @override
  String get login_appleElsewhere =>
      '如果您在 iPhone 上用 Apple 注册，请先在 iPhone 应用的“设置 > 关联账号”中关联 Google。';

  @override
  String get login_appleElsewhereEmail =>
      '如果您在 iPhone 上用 Apple 注册，请用邮箱继续，然后点“忘记密码”来设置密码。';

  @override
  String get login_button => '登录';

  @override
  String get input_email => '邮箱';

  @override
  String get input_email_hint => '请输入邮箱';

  @override
  String get input_password => '密码';

  @override
  String get input_name_hint => '请输入姓名';

  @override
  String get signup_title => '注册';

  @override
  String get signup_confirmEmail => '请验证邮箱';

  @override
  String get terms_agreeAll => '全部同意';

  @override
  String get terms_requiredAge => '[必选] 我已年满 14 周岁';

  @override
  String get terms_requiredTerms => '[必选] 服务条款';

  @override
  String get terms_requiredPrivacy => '[必选] 隐私政策';

  @override
  String get terms_aiNote =>
      '使用鹦鹉博士或照片查看时，您的问题、照片和鸟的记录会发送给外部 AI 公司来生成回答。详情请见隐私政策';

  @override
  String get terms_optionalMarketing => '[可选] 资讯与优惠通知';

  @override
  String get terms_termsOfService => '服务条款';

  @override
  String get terms_privacyPolicy => '隐私政策';

  @override
  String get terms_marketing => '营销信息接收同意';

  @override
  String get input_newPassword => '新密码';

  @override
  String get profile_title => '个人中心';

  @override
  String get profile_rateApp => '评价应用';

  @override
  String get profile_logout => '退出登录';

  @override
  String get profile_deleteAccount => '注销账号';

  @override
  String get pet_name_hint => '请输入名字';

  @override
  String get pet_genderMale => '雄性';

  @override
  String get pet_genderFemale => '雌性';

  @override
  String get pet_genderUnknown => '未知';

  @override
  String get error_loginRetry => '登录时发生错误，请重试。';

  @override
  String get error_invalidCode => '验证码不正确或已过期';

  @override
  String get error_unexpected => '发生意外错误，请重试。';

  @override
  String get error_loadPet => '加载鸟的信息失败。';

  @override
  String get snackbar_codeResent => '验证码已重新发送';

  @override
  String get snackbar_passwordChanged => '密码已修改';

  @override
  String get validation_enterEmail => '请输入邮箱。';

  @override
  String get validation_invalidEmail => '请输入正确的邮箱格式。';

  @override
  String get validation_enterPassword => '请输入密码。';

  @override
  String get validation_passwordMismatch => '密码不一致。';

  @override
  String get profile_languageSelect => '选择语言';

  @override
  String get chatbot_preparingAnswer => '正在准备回答...';

  @override
  String get notification_title => '通知';

  @override
  String get notification_markAllRead => '全部已读';

  @override
  String get notification_empty => '还没有通知';

  @override
  String get notification_deleteError => '无法删除通知';

  @override
  String get notification_emptyHint => '有新消息时会显示在这里';

  @override
  String get notification_loadFailed => '无法加载通知';

  @override
  String get notification_markReadFailed => '无法标记为已读';

  @override
  String get notification_actionFailed => '操作未成功，请重试';

  @override
  String get notification_today => '今天';

  @override
  String get notification_yesterday => '昨天';

  @override
  String get notification_earlier => '更早';

  @override
  String notification_yesterdayAt(String time) {
    return '昨天 $time';
  }

  @override
  String get notification_unread => '未读';

  @override
  String get notification_openUnread => '通知，有未读通知';

  @override
  String get notification_justNow => '刚刚';

  @override
  String notification_minutesAgo(int minutes) {
    return '$minutes分钟前';
  }

  @override
  String notification_hoursAgo(int hours) {
    return '$hours小时前';
  }

  @override
  String get error_network => '请检查网络连接。';

  @override
  String get error_server => '服务器出现临时问题，请稍后重试。';

  @override
  String get error_authRequired => '需要登录。';

  @override
  String get error_conflict => '该信息已注册。';

  @override
  String get error_invalidData => '请重新检查输入信息。';

  @override
  String get error_notFound => '找不到请求的信息。';

  @override
  String get error_savePetFailed => '保存鸟的信息失败，请重试。';

  @override
  String get error_saveWeightFailed => '保存体重记录失败，请重试。';

  @override
  String get login_sessionExpired => '请重新登录。';

  @override
  String get error_loginInvalidCredentials =>
      '邮箱或密码不正确。如果您是通过 Apple 或 Google 注册的，请使用该方式登录。';

  @override
  String get error_loginUserNotFound => '未找到该邮箱注册的账号。';

  @override
  String get error_signupEmailExists => '该邮箱已注册，请登录。';

  @override
  String get error_signupInvalidData => '请检查输入信息（密码需8位以上）。';

  @override
  String get error_forgotPasswordUserNotFound => '未找到该邮箱注册的账号。';

  @override
  String get error_tooManyRequests => '请求过多，请稍后重试。';

  @override
  String get error_socialAccountConflict => '该社交账号已绑定其他账号。';

  @override
  String get faq_title => '常见问题';

  @override
  String get hc_retry => '重试';

  @override
  String get report_shareFailed => '创建分享链接失败。';

  @override
  String get report_vetSummary => '就诊摘要';

  @override
  String get report_vetShareButton => '分享摘要链接';

  @override
  String get bottomNav_angbaksa => '鹦鹉博士';

  @override
  String get bottomNav_records => '记录';

  @override
  String get bottomNav_profile => '我的';

  @override
  String get a11y_goBack => '返回';

  @override
  String get a11y_close => '关闭';

  @override
  String get a11y_previousMonth => '上个月';

  @override
  String get a11y_nextMonth => '下个月';

  @override
  String get a11y_sendMessage => '发送消息';

  @override
  String get a11y_addBird => '添加鸟儿';

  @override
  String get a11y_recordedToday => '今天已记录';

  @override
  String get notificationSettings_title => '通知设置';

  @override
  String get notificationSettings_recordReminder => '记录提醒';

  @override
  String get notificationSettings_recordReminderHint => '每天提醒您，不会忘记';

  @override
  String get notificationSettings_reminderTime => '提醒时间';

  @override
  String notificationSettings_everyDayAt(String time) {
    return '每天$time';
  }

  @override
  String get notificationSettings_friendNews => '好友动态';

  @override
  String get notificationSettings_friendNewsHint => '戳一戳 · 加油 · 好友申请';

  @override
  String get notificationSettings_togetherStreak => '一起连续记录';

  @override
  String get notificationSettings_answerArrived => '鹦鹉博士回复';

  @override
  String get notificationSettings_weeklySummary => '每周总结';

  @override
  String get notificationSettings_weeklySummaryHint => '有记录的一周结束后，提醒您回顾';

  @override
  String get notificationSettings_marketing => '资讯与优惠通知';

  @override
  String get notificationSettings_loadFailed => '无法加载通知设置';

  @override
  String get notificationSettings_saveFailed => '更改失败，请重试';

  @override
  String get notificationPermission_deniedTitle => '手机的通知已关闭';

  @override
  String get notificationPermission_deniedBody => '请在手机设置中开启通知后接收';

  @override
  String get notificationPermission_openSettings => '打开手机设置';

  @override
  String get notificationPermission_notAskedTitle => '尚未开启通知';

  @override
  String get notificationPermission_notAskedBody => '允许通知后，我们会准时提醒您';

  @override
  String get notificationPermission_allow => '接收通知';

  @override
  String get reminderSheet_title => '什么时候提醒您？';

  @override
  String get reminderSheet_message => '每天同一时间，只需记录1分钟';

  @override
  String get reminderSheet_custom => '自选时间';

  @override
  String reminderSheet_period(String part) {
    String _temp0 = intl.Intl.selectLogic(part, {
      'dawn': '凌晨',
      'morning': '上午',
      'noon': '中午',
      'afternoon': '下午',
      'other': '晚上',
    });
    return '$_temp0';
  }

  @override
  String reminderSheet_hour(String period, int hour) {
    return '$period$hour点';
  }

  @override
  String reminderSheet_saved(String time) {
    return '我们会在每天$time提醒您';
  }

  @override
  String get birdRegister_add => '添加鸟儿';

  @override
  String get birdRegister_first => '登记第一只鸟';

  @override
  String birdRegister_progress(int step) {
    return '第 $step 步，共 4 步';
  }

  @override
  String get birdRegister_nameTitle => '告诉我们鸟儿的名字';

  @override
  String get birdRegister_nameLabel => '名字';

  @override
  String birdRegister_speciesTitle(String name) {
    return '$name是什么鹦鹉？';
  }

  @override
  String get birdRegister_speciesSearch => '按品种搜索';

  @override
  String get birdRegister_speciesUnknown => '不太清楚';

  @override
  String birdRegister_speciesCustom(String name) {
    return '使用“$name”';
  }

  @override
  String birdRegister_speciesExhibition(String name) {
    return '$name（展示型）';
  }

  @override
  String get birdRegister_speciesLoadError => '无法加载品种列表';

  @override
  String birdRegister_birthTitle(String name) {
    return '$name是什么时候出生的？';
  }

  @override
  String get birdRegister_birthLabel => '生日';

  @override
  String get birdRegister_birthHint => '请选择出生月份';

  @override
  String get birdRegister_birthHelp => '不知道具体日期也没关系';

  @override
  String get birdRegister_birthUnsure => '不清楚具体时间';

  @override
  String get birdRegister_birthEnter => '直接输入生日';

  @override
  String get birdRegister_dayUnknown => '不清楚';

  @override
  String get birdRegister_adoptionLabel => '成为家人的日子（选填）';

  @override
  String get birdRegister_adoptionTitle => '成为家人的日子';

  @override
  String get birdRegister_adoptionNone => '未选择';

  @override
  String birdRegister_adoptionConflict(String date) {
    return '成为家人的日子（$date）早于出生时间，请修改其中一项。';
  }

  @override
  String get birdRegister_roughTitle => '大概多大了？';

  @override
  String get birdRegister_roughUnderOne => '不到1岁';

  @override
  String get birdRegister_roughOneToThree => '1~3岁';

  @override
  String get birdRegister_roughThreeOrMore => '3岁以上';

  @override
  String birdRegister_genderTitle(String name) {
    return '知道$name的性别吗？';
  }

  @override
  String get birdRegister_next => '下一步';

  @override
  String get birdRegister_skip => '跳过';

  @override
  String birdRegister_doneTitle(String name) {
    return '$name已登记';
  }

  @override
  String birdRegister_doneMessage(String name) {
    return '记录第一次体重后，就能看到$name的样子';
  }

  @override
  String get birdRegister_firstWeight => '记录第一次体重';

  @override
  String get birdRegister_later => '以后再说';

  @override
  String get records_title => '记录';

  @override
  String get records_recordWeight => '记录体重';

  @override
  String get records_recordFood => '记录食物';

  @override
  String get records_writeMemo => '写备注';

  @override
  String records_recordNextBird(String name) {
    return '也记录$name';
  }

  @override
  String records_doneToday(String name) {
    return '今天$name的记录已完成';
  }

  @override
  String records_weightToday(String weight) {
    return '今天 ${weight}g';
  }

  @override
  String records_weightYesterday(String weight) {
    return '昨天 ${weight}g';
  }

  @override
  String records_weightLast(String weight, String date) {
    return '上次记录 ${weight}g · $date';
  }

  @override
  String get records_weightNone => '还没有体重记录';

  @override
  String get records_sameAsYesterday => '与昨天相同';

  @override
  String records_lessThanYesterday(String diff) {
    return '比昨天少 ${diff}g';
  }

  @override
  String records_moreThanYesterday(String diff) {
    return '比昨天多 ${diff}g';
  }

  @override
  String get records_sameAsLast => '与上次记录相同';

  @override
  String records_lessThanLast(String diff) {
    return '比上次记录少 ${diff}g';
  }

  @override
  String records_moreThanLast(String diff) {
    return '比上次记录多 ${diff}g';
  }

  @override
  String get records_noBird => '添加鸟儿后即可开始记录';

  @override
  String get health_stable => '体重记录和平时差不多';

  @override
  String get health_changed => '和平时不太一样';

  @override
  String get health_reweigh => '要不要再称一次？';

  @override
  String get health_notDiagnosis => '根据记录对比得出，不是诊断';

  @override
  String get health_trackingOnly => '正处于成长期，只显示体重变化';

  @override
  String health_needRecords(int count) {
    return '再称 $count 次，就能和平时比较';
  }

  @override
  String get health_stableNote => '体重没变也可能生病。这不是诊断';

  @override
  String get healthNotice_noEnergy => '您记录了没精神';

  @override
  String get healthNotice_noEnergyAdvice => '请现在就给鸟类医院打电话。';

  @override
  String get healthNotice_noEnergyLayingAdvice => '产蛋期没精神更紧急。请立刻给鸟类医院打电话。';

  @override
  String get healthNotice_bigDrop => '比平时轻了 10% 以上';

  @override
  String get healthNotice_bigDropPartly => '大幅下降后还没有完全恢复';

  @override
  String get healthNotice_bigDropAdvice => '请今天给鸟类医院打电话。体重恢复之前会一直提醒。';

  @override
  String get healthNotice_bigDropFirstAdvice =>
      '比平时低了 10% 以上。再称一次还是低的话，请给鸟类医院打电话。';

  @override
  String get healthNotice_returningAdvice => '大幅下降的体重正在恢复。请再称几天确认一下。';

  @override
  String get healthNotice_afterWeaning => '断奶结束后轻了 5% 以上';

  @override
  String get healthNotice_notGaining => '体重好几天没有增加';

  @override
  String get healthNotice_notGainingAdvice =>
      '现在正是快速成长的时候。请咨询鸟类医院。如果已经开始断奶，请标记一下。';

  @override
  String get healthNotice_losing => '体重正在下降';

  @override
  String get healthNotice_losingAdvice => '请继续称重。如果下降超过 10% 或感到担心，请给鸟类医院打电话。';

  @override
  String get healthNotice_losingWeaningAdvice =>
      '断奶期间可能会轻一点。请每天称重。下降 10% 以上会马上提醒。';

  @override
  String get healthNotice_slowlyLosing => '体重正在慢慢下降';

  @override
  String healthNotice_slowlyLosingAdvice(int percent) {
    return '比两三个月前轻了 $percent%。请继续称重，下次就诊时告诉医生。';
  }

  @override
  String get healthNotice_yearAgo => '一年前';

  @override
  String healthNotice_monthsAgo(int months) {
    return '约 $months 个月前';
  }

  @override
  String get healthNotice_lighter => '比以前轻了';

  @override
  String get healthNotice_nextVisit => '请在下次就诊时告诉医生。';

  @override
  String healthNotice_lighterFact(String before, int percent) {
    return '比$before轻 $percent%。';
  }

  @override
  String get healthNotice_bigDropHeld => '体重仍比平时低很多';

  @override
  String healthNotice_bigDropHeldAdvice(String month, int percent) {
    return '$month下降后还没有恢复，比之前轻 $percent%。如果已经就诊，或现在就是平时体重，请标记。';
  }

  @override
  String get healthNotice_checkWeight => '请确认体重';

  @override
  String healthNotice_checkWeightAdvice(String date, String weight) {
    return '$date记录的 ${weight}g 和其他记录相差很大。如果写错了，请改正。';
  }

  @override
  String get healthNotice_checkWeightCall => '如果没有写错，请现在就给鸟类医院打电话。';

  @override
  String get healthNotice_fastGain => '一个月内增加了 10% 以上';

  @override
  String get healthNotice_fastGainEggAdvice => '如果是雌鸟，也可能是因为有蛋。请咨询鸟类医院。';

  @override
  String get healthNotice_plannedLoss => '正在按计划减重';

  @override
  String get healthNotice_plannedLossNote => '7 天内下降 10% 以上或没精神时会提醒您。';

  @override
  String get healthNotice_askVet => '请咨询鸟类医院。';

  @override
  String get healthNotice_eatingButLosing => '食量没有减少，体重却下降了。';

  @override
  String get healthNotice_mark => '已经就诊，或知道原因？';

  @override
  String health_belowUsual(int percent) {
    return '比这只鸟平时轻 $percent%';
  }

  @override
  String health_aboveUsual(int percent) {
    return '比这只鸟平时重 $percent%';
  }

  @override
  String get health_sameAsUsual => '和这只鸟平时的体重差不多';

  @override
  String get care_title => '鸟的状态';

  @override
  String get care_none => '无';

  @override
  String get care_weaning => '断奶中';

  @override
  String get care_laying => '产蛋期';

  @override
  String get care_plannedLoss => '与兽医约定的减重';

  @override
  String get care_weaningNote => '体重略降时会说明可能与断奶有关。下降 10% 以上照常提醒。';

  @override
  String get care_layingNote => '会和产蛋前的平时体重比较。提醒照常。';

  @override
  String get care_plannedLossNote => '只关闭缓慢下降的提醒。7 天内下降 10% 以上或没精神仍会提醒。';

  @override
  String get care_startDate => '开始日期';

  @override
  String get care_endDate => '结束日期';

  @override
  String get care_vetVisit => '已经就诊';

  @override
  String get care_vetVisitNote => '只记录就诊日期，用来比较的平时体重不变。';

  @override
  String get care_vetVisitResets => '把现在的体重当作新的平时体重，并结束这次提醒。再下降 10% 以上会重新提醒。';

  @override
  String get care_vetVisitLaying => '结束这次提醒。如果比产蛋前重，仍以产蛋前的体重作为平时体重。';

  @override
  String get care_usualNow => '现在就是平时体重';

  @override
  String get care_confirmTitle => '要标记为今天吗？';

  @override
  String get care_confirm => '标记';

  @override
  String care_marked(String date) {
    return '$date标记：就诊或平时体重';
  }

  @override
  String get care_undo => '撤销';

  @override
  String get care_undone => '已取消标记';

  @override
  String get care_wrong => '标记错了';

  @override
  String get care_weaningEnded => '断奶结束了吗？';

  @override
  String get care_layingEnded => '产蛋期结束了吗？';

  @override
  String get care_saved => '已保存';

  @override
  String get care_failed => '保存失败。请检查网络后重试';

  @override
  String get memoSheet_noEnergyMeaning => '“没精神”不是打盹，而是叫醒后仍然无力或反应很少';

  @override
  String get bodyShape_title => '体型';

  @override
  String bodyShape_position(int number) {
    return '体型，共5级，第$number级';
  }

  @override
  String get bodyShape_howToMethod => '查看计算方法';

  @override
  String bodyShape_step(int number, String name) {
    return '体型第$number级 · $name';
  }

  @override
  String bodyShape_row(int number, String name) {
    return '第$number级 · $name';
  }

  @override
  String get bodyShape_thin => '偏瘦';

  @override
  String get bodyShape_slightlyLight => '稍轻';

  @override
  String get bodyShape_justRight => '合适';

  @override
  String get bodyShape_slightlyPlump => '稍胖';

  @override
  String get bodyShape_overweight => '超重';

  @override
  String bodyShape_below(String grams) {
    return '低于${grams}g';
  }

  @override
  String bodyShape_range(String low, String high) {
    return '$low~${high}g';
  }

  @override
  String bodyShape_above(String grams) {
    return '超过${grams}g';
  }

  @override
  String get bodyShape_trend => '体重趋势';

  @override
  String get bodyShape_howTo => '查看分级和计算方法';

  @override
  String bodyShape_similar(String weight) {
    return '最近体重${weight}g，与合适范围相近';
  }

  @override
  String bodyShape_lighter(String weight, int percent) {
    return '最近体重${weight}g，比合适范围轻$percent%';
  }

  @override
  String bodyShape_heavier(String weight, int percent) {
    return '最近体重${weight}g，比合适范围重$percent%';
  }

  @override
  String bodyShape_edge(String weight) {
    return '最近体重${weight}g，接近合适范围的边缘';
  }

  @override
  String get bodyShape_method => '计算方法：将最近体重与同品种成鸟的参考体重范围比较。不考虑性别和天生体格的差异。';

  @override
  String bodyShape_median(int count) {
    return '最近体重取最后$count天称重的中间值。偶尔一次偏重或输错不容易改变分级，在分界附近要明显超过才会变化。';
  }

  @override
  String bodyShape_fewWeights(int count) {
    return '目前只根据$count天的记录判断，继续称重后可能会变化。';
  }

  @override
  String get bodyShape_growing => '还在成长期，因此显示体重趋势而不是体型分级';

  @override
  String get bodyShape_noReference => '没有可参考的品种体重，因此只显示体重趋势';

  @override
  String get bodyShape_underReview => '正在核对这个品种的体重标准，目前只显示体重趋势';

  @override
  String get bodyShape_ageUnknown => '填写生日或大致年龄后也能看到体型';

  @override
  String get bodyShape_noRecentWeight => '最近没有称重。重新称重后会显示体型';

  @override
  String get bodyShape_firstWeight => '记录第一次体重后就能看到体型';

  @override
  String get angbaksa_pastChats => '以前的对话';

  @override
  String get angbaksa_photo => '用照片查看';

  @override
  String get angbaksa_detach => '移除附加内容';

  @override
  String angbaksa_aboutDay(String date) {
    return '关于 $date 的记录';
  }

  @override
  String get angbaksa_photoDeleted => '这个照片结果已删除';

  @override
  String get angbaksa_photoCannotAttach => '这个结果无法附加到对话。请用文字提问';

  @override
  String get angbaksa_photoGone => '附加的照片结果已不存在，问题没有发送。可以不带照片重新发送';

  @override
  String angbaksa_recordsDay(String date) {
    return '也查看了 $date 的记录';
  }

  @override
  String angbaksa_recordsDayNone(String date) {
    return '$date 没有记录';
  }

  @override
  String angbaksa_judgmentOwner(String lines) {
    return '您告诉我们的：$lines';
  }

  @override
  String angbaksa_judgmentPhoto(String lines) {
    return '照片中看到的：$lines';
  }

  @override
  String angbaksa_judgmentRecords(String lines) {
    return '记录中看到的：$lines';
  }

  @override
  String get angbaksa_noJudgment => '没有显示等级卡片并不表示没事。如果担心，请致电医院。';

  @override
  String get angbaksa_nearbyHospital => '附近的鸟类医院';

  @override
  String get angbaksa_photoWhich => '是哪只鸟的照片？';

  @override
  String get angbaksa_twoBirdsMax => '一次最多可以问两只鸟';

  @override
  String angbaksa_notWeighed(String name) {
    return '$name今天还没有称体重。一起记录一下吧？';
  }

  @override
  String angbaksa_firstWeight(String name) {
    return '$name还没有体重记录。要称第一次体重吗？';
  }

  @override
  String angbaksa_lastWeightDiffers(String name) {
    return '$name最近的体重和平时不太一样。今天也称一下吧？';
  }

  @override
  String angbaksa_lastRecordsDiffer(String name) {
    return '$name最近的记录和平时不太一样。今天也称一下体重吧？';
  }

  @override
  String angbaksa_noEnergyAsk(String name) {
    return '$name最近记录了没精神。请现在就给鸟类医院打电话。';
  }

  @override
  String angbaksa_reweigh(String name, String weight) {
    return '$name今天的体重 ${weight}g 和平时不太一样。要不要再称一次？';
  }

  @override
  String angbaksa_weightLess(String name, int days, String grams) {
    return '$name的体重和平时不太一样，$days 天内减少了 ${grams}g。一起看看吧？';
  }

  @override
  String angbaksa_weightMore(String name, int days, String grams) {
    return '$name的体重和平时不太一样，$days 天内增加了 ${grams}g。一起看看吧？';
  }

  @override
  String angbaksa_weightDiffers(String name) {
    return '$name的体重和平时不太一样。一起看看吧？';
  }

  @override
  String angbaksa_recordsDiffer(String name) {
    return '$name最近的记录和平时不太一样。一起看看吧？';
  }

  @override
  String angbaksa_weighedToday(String name, String weight) {
    return '$name今天的体重是 ${weight}g。';
  }

  @override
  String angbaksa_bothWeighed(String names) {
    return '$names今天都称过体重了。';
  }

  @override
  String angbaksa_shelterWeighed(String time, String name, String weight) {
    return 'Lopi 休息屋在$time称了$name的体重：${weight}g。要继续记录食物吗？';
  }

  @override
  String get angbaksa_continueRecord => '继续记录';

  @override
  String get angbaksa_goRecord => '去记录';

  @override
  String get angbaksa_weighAgain => '再称一次';

  @override
  String get angbaksa_viewRecords => '查看记录';

  @override
  String get angbaksa_lookTogether => '一起看';

  @override
  String get angbaksa_lookQuestion => '请一起看看最近的记录和平时有什么不同';

  @override
  String get angbaksa_quickTitle => '常见问题';

  @override
  String get angbaksa_quickPlucking => '会拔羽毛';

  @override
  String get angbaksa_quickDroppings => '便便颜色不对劲';

  @override
  String get angbaksa_quickNoEnergy => '没精神';

  @override
  String get angbaksa_quickWeightNormal => '这个体重正常吗？';

  @override
  String get angbaksa_quickWeightLess => '体重减少了';

  @override
  String get angbaksa_quickWeightMore => '体重增加了';

  @override
  String get angbaksa_quickRecordsDiffer => '最近的记录和平时不一样';

  @override
  String get angbaksa_quickGrowing => '这个阶段体重会怎么变化？';

  @override
  String get angbaksa_quickHowToWeigh => '什么时候、怎么称体重？';

  @override
  String angbaksa_remaining(int count) {
    return '本月还可以提问 $count 次';
  }

  @override
  String angbaksa_limitTitle(int count) {
    return '本月的 $count 次提问已用完';
  }

  @override
  String get angbaksa_findHospital => '查找附近的鸟类医院';

  @override
  String angbaksa_inputHint(String name) {
    return '关于$name，什么都可以问';
  }

  @override
  String get angbaksa_inputHintNoBird => '什么都可以问';

  @override
  String get a11y_questionField => '问题输入框';

  @override
  String angbaksa_talkingAbout(String names) {
    return '正在聊$names';
  }

  @override
  String get angbaksa_followUpHint => '请补充症状或继续提问';

  @override
  String get angbaksa_visitSummary => '给医院看的摘要';

  @override
  String get angbaksa_visitSummaryWhich => '要看哪只鸟的摘要？';

  @override
  String get angbaksa_birdDeleted => '已删除的鸟';

  @override
  String angbaksa_recordsTitle(String name, int days) {
    return '$name · 最近$days天记录';
  }

  @override
  String get angbaksa_recordsNone => '没有可用的记录';

  @override
  String angbaksa_recordsWeight(String grams) {
    return '体重 ${grams}g';
  }

  @override
  String angbaksa_recordsMeals(int count) {
    return '进食 $count天';
  }

  @override
  String angbaksa_recordsNotes(int count) {
    return '精神·备注 $count天';
  }

  @override
  String angbaksa_recordsPhotos(int count) {
    return '照片查看 $count次';
  }

  @override
  String get angbaksa_recordsFew => '最近的记录不够，还不能和平时比较';

  @override
  String get angbaksa_recordsSame => '使用了与上次相同的记录';

  @override
  String get angbaksa_fromRecords => '从记录中看到的';

  @override
  String get angbaksa_care => '护理建议';

  @override
  String get angbaksa_seeVet => '何时去医院';

  @override
  String get angbaksa_more => '展开';

  @override
  String get angbaksa_aiNotice => '鹦鹉博士是 AI，回答可能有误';

  @override
  String get angbaksa_aiAnswer => 'AI 生成的回答';

  @override
  String get angbaksa_answerNote => '回答基于您的记录和一般护理信息，并非诊断';

  @override
  String get angbaksa_notAnswered => '没有得到回答，本次提问不计入次数';

  @override
  String get angbaksa_noResponse => '还没有收到回答，请稍后重新打开对话查看';

  @override
  String get angbaksa_lateTitle => '回答有些慢';

  @override
  String get angbaksa_lateBody => '回答到了会显示在这里。即使离开，回答也会保存在这段对话中。如果网络断开过，请重新发送。';

  @override
  String get angbaksa_offlineBody => '没有网络，无法查看回答。恢复连接后会继续查看。';

  @override
  String get angbaksa_failedTitle => '没有得到回答';

  @override
  String get angbaksa_failedBody => '本次提问不计入次数，请稍后重新发送。';

  @override
  String get angbaksa_resend => '重新发送';

  @override
  String get angbaksa_urgentTitle => '情况紧急请不要等待';

  @override
  String get angbaksa_urgentBody => '如果现在有任何紧急症状，请马上联系诊治鸟类的医院。';

  @override
  String get angbaksa_arrived => '回答已送达';

  @override
  String get angbaksa_notFound => '这段对话已删除或找不到';

  @override
  String get angbaksa_loadFailed => '无法加载对话';

  @override
  String get angbaksa_delete => '删除对话';

  @override
  String get angbaksa_deleteTitle => '要删除这段对话吗？';

  @override
  String get angbaksa_deleteBody => '删除后无法恢复，鸟的记录会保留';

  @override
  String get angbaksa_deleteFailed => '无法删除对话，请重试';

  @override
  String get angbaksa_pastEmpty => '还没有对话';

  @override
  String get angbaksa_pastEmptyHint => '向鹦鹉博士提问后，可以在这里再次查看';

  @override
  String get angbaksa_pastAsk => '去提问';

  @override
  String get angbaksa_pastLoadFailed => '无法加载以前的对话';

  @override
  String get angbaksa_pastLoadFailedHint => '请检查网络连接后重试';

  @override
  String get angbaksa_untitled => '无标题对话';

  @override
  String get angbaksa_earlier => '查看更早的消息';

  @override
  String get angbaksa_oldChat => '这是在旧版应用中的对话，回答仅供参考。继续提问会开始新的对话，鹦鹉博士不会看到这个对话';

  @override
  String get angbaksa_askInNewChat => '继续提问';

  @override
  String get angbaksa_switchFailed => '没能切换鸟。请再试一次';

  @override
  String weightSheet_title(String name) {
    return '$name的体重';
  }

  @override
  String weightSheet_centerToday(String weight) {
    return '中间 = 今天 ${weight}g';
  }

  @override
  String weightSheet_centerYesterday(String weight) {
    return '中间 = 昨天 ${weight}g';
  }

  @override
  String weightSheet_centerLast(String weight) {
    return '中间 = 上次记录 ${weight}g';
  }

  @override
  String get weightSheet_first => '这是第一次记录';

  @override
  String weightSheet_changeTime(String time) {
    return '$time · 更改时间';
  }

  @override
  String get weightSheet_chooseTime => '选择时间';

  @override
  String get weightSheet_futureTime => '不能选择比现在更晚的时间';

  @override
  String get a11y_weightDial => '体重转盘';

  @override
  String get a11y_typeWeight => '输入数字';

  @override
  String foodSheet_title(String name) {
    return '$name的食物';
  }

  @override
  String get foodSheet_addFood => '添加食物';

  @override
  String get foodSheet_empty => '添加鸟儿吃的食物后，下次只需选择克数';

  @override
  String foodSheet_today(String grams, String food) {
    return '今天 ${grams}g · $food';
  }

  @override
  String foodSheet_yesterday(String grams, String food) {
    return '昨天 ${grams}g · $food';
  }

  @override
  String foodSheet_last(String date, String grams, String food) {
    return '$date ${grams}g · $food';
  }

  @override
  String foodSheet_first(String food) {
    return '第一次记录$food';
  }

  @override
  String get memoSheet_title => '今日备注';

  @override
  String get memoSheet_mood => '今日精神';

  @override
  String get memoSheet_notes => '备注';

  @override
  String get memoSheet_hint => '写下今天注意到的事';

  @override
  String get memoSheet_askAngbaksa => '也问问鹦鹉博士';

  @override
  String get mood_great => '很有精神';

  @override
  String get mood_good => '不错';

  @override
  String get mood_normal => '一般';

  @override
  String get mood_bad => '低落';

  @override
  String get mood_sick => '没精神';

  @override
  String mood_ofDay(String mood) {
    return '精神: $mood';
  }

  @override
  String get foodForm_manualTitle => '手动输入';

  @override
  String get foodForm_name => '食物名称';

  @override
  String get foodForm_nameHint => '例：小颗粒滋养丸';

  @override
  String get foodForm_nameRequired => '请输入食物名称';

  @override
  String get foodForm_kind => '食物种类';

  @override
  String get foodForm_kindPellet => '滋养丸';

  @override
  String get foodForm_kindSeed => '种子';

  @override
  String get foodForm_kindFormula => '奶粉';

  @override
  String get foodForm_kindTreat => '零食';

  @override
  String get foodForm_nutrients => '成分表';

  @override
  String get foodForm_nutrientsOptional => '不知道的成分可以留空';

  @override
  String get foodForm_columnNutrient => '成分';

  @override
  String get foodForm_columnLabel => '标示值';

  @override
  String get foodForm_columnPerGram => '每 1g';

  @override
  String get foodForm_protein => '粗蛋白';

  @override
  String get foodForm_fat => '粗脂肪';

  @override
  String get foodForm_fiber => '粗纤维';

  @override
  String get foodForm_ash => '粗灰分';

  @override
  String get foodForm_calcium => '钙';

  @override
  String get foodForm_phosphorus => '磷';

  @override
  String get foodForm_moisture => '水分';

  @override
  String get foodForm_energy => '热量';

  @override
  String foodForm_atLeast(String amount) {
    return '≥ $amount';
  }

  @override
  String foodForm_atMost(String amount) {
    return '≤ $amount';
  }

  @override
  String foodForm_example(String amount) {
    return '例：$amount';
  }

  @override
  String foodForm_percentTooBig(String nutrient) {
    return '$nutrient：不能超过100%';
  }

  @override
  String get foodForm_energyTooBig => '热量按每 1g 填写。如果标示为 kcal/kg，请除以 1000';

  @override
  String get foodForm_saved => '已添加食物';

  @override
  String get foodForm_saveFailed => '无法添加食物，请重试';

  @override
  String get foodForm_boundMin => '≥';

  @override
  String get foodForm_boundMax => '≤';

  @override
  String get foodForm_boundNone => '无';

  @override
  String get foodForm_changeBound => '更改最低或最高';

  @override
  String get foodLabel_heading => '请拍下包装背面的\n成分表';

  @override
  String get foodLabel_exampleTitle => '成分分析保证值 · Guaranteed Analysis';

  @override
  String get foodLabel_exampleNote => '标有“成分分析保证值”或“Guaranteed Analysis”的表格';

  @override
  String get foodLabel_aiNote => 'AI 读取后按每 1g 的营养保存';

  @override
  String foodLabel_remaining(int limit, int count) {
    return '今天共 $limit 次，还剩 $count 次';
  }

  @override
  String get foodLabel_take => '拍摄成分表';

  @override
  String get foodLabel_frameGuide => '请让文字占满画面';

  @override
  String get foodLabel_badge => '请把成分表拍进方框内';

  @override
  String get foodLabel_runningTitle => '正在读取成分表';

  @override
  String get foodLabel_runningHeading => '正在读取成分表';

  @override
  String get foodLabel_runningBody => '正在整理营养成分';

  @override
  String get foodLabel_confirmTitle => '确认成分表';

  @override
  String get foodLabel_readValues => '从成分表读取的数值';

  @override
  String get foodLabel_someMissing => '未能读取或包装上没有标示的成分已留空';

  @override
  String get foodLabel_notRead => '未读到';

  @override
  String get foodLabel_canEdit => '读错的数值可以点按修改';

  @override
  String get foodLabel_compare => '这些数值由 AI 读取，请与包装上的标示核对';

  @override
  String get foodLabel_unreadableTitle => '看不清成分表上的文字';

  @override
  String get foodLabel_unreadableBody => '请在明亮的地方拍摄，让文字占满画面';

  @override
  String foodLabel_limitTitle(int count) {
    return '今天的 $count 次\n成分表读取已用完';
  }

  @override
  String get foodLabel_failuresTitle => '今天无法再读取成分表';

  @override
  String get foodLabel_failuresBody => '未能读取的照片太多了。明天可以再拍。\n在此之前可以手动输入';

  @override
  String get foodLabel_limitBody => '明天可以再拍。\n在此之前可以手动输入';

  @override
  String get foodLabel_errorTitle => '无法读取成分表';

  @override
  String get error_saveFoodFailed => '无法保存食物记录，请重试';

  @override
  String get error_saveMemoFailed => '无法保存备注，请重试';

  @override
  String get a11y_foodWheel => '食物克数';

  @override
  String get calendar_title => '日历';

  @override
  String get calendar_locked => '已锁定';

  @override
  String calendar_lockedMessage(String name) {
    return '今天给$name称重后\n即可查看过往记录';
  }

  @override
  String get calendar_weigh => '去称重';

  @override
  String calendar_dayEmpty(String date) {
    return '$date · 无记录';
  }

  @override
  String calendar_weight(String weight) {
    return '体重 ${weight}g';
  }

  @override
  String get calendar_noWeight => '没有体重记录';

  @override
  String get calendar_sameAsDayBefore => '与前一天相同';

  @override
  String calendar_lessThanDayBefore(String diff) {
    return '比前一天少 ${diff}g';
  }

  @override
  String calendar_moreThanDayBefore(String diff) {
    return '比前一天多 ${diff}g';
  }

  @override
  String calendar_food(String grams) {
    return '食量 ${grams}g';
  }

  @override
  String get calendar_foodRecorded => '有喂食记录';

  @override
  String calendar_activity(String level) {
    return '活动量 $level/5';
  }

  @override
  String calendar_memo(String memo) {
    return '备注：$memo';
  }

  @override
  String get calendar_loadFailed => '无法加载喂食和备注';

  @override
  String get calendar_openDay => '查看当天详情';

  @override
  String get dayDetail_addRecord => '补充当天记录';

  @override
  String get dayDetail_pastHint => '补充的往日记录不计入连续记录';

  @override
  String get dayDetail_openToday => '查看或添加今天的记录';

  @override
  String get dayDetail_weight => '体重';

  @override
  String get dayDetail_food => '食物';

  @override
  String get dayDetail_memo => '精神和备注';

  @override
  String get dayDetail_photos => '照片查看';

  @override
  String get dayDetail_addWeight => '添加体重';

  @override
  String get dayDetail_addFood => '添加喂食';

  @override
  String get dayDetail_addPhoto => '添加照片';

  @override
  String get dayDetail_noFood => '没有喂食记录';

  @override
  String get dayDetail_noMemo => '没有备注';

  @override
  String get dayDetail_unknownTime => '时间未知';

  @override
  String get dayDetail_shelter => 'Lopi 休息屋记录';

  @override
  String get dayDetail_representative => '当天的代表体重';

  @override
  String get dayDetail_served => '喂食量';

  @override
  String get dayDetail_edited => '已修改';

  @override
  String get dayDetail_deleted => '已删除';

  @override
  String get dayDetail_excluded => '已排除这次测量';

  @override
  String get dayDetail_exclude => '排除这次测量';

  @override
  String get dayDetail_excludeConfirm => '要排除这次测量吗？';

  @override
  String get dayDetail_excludeMessage =>
      '休息屋测量的数值不能修改，只能排除。休息屋保持连接时，可以在“休息屋测量”中恢复。';

  @override
  String get dayDetail_excludeAction => '排除';

  @override
  String get dayDetail_deleteMessage => '删除的记录无法恢复。';

  @override
  String get dayDetail_deleteAction => '删除';

  @override
  String get dayDetail_changeFailed => '无法修改记录，请重试';

  @override
  String get dayDetail_ask => '向鹦鹉博士咨询这一天';

  @override
  String get dayDetail_collapse => '返回日历';

  @override
  String dayDetail_added(String date) {
    return '已添加$date的记录';
  }

  @override
  String dayDetail_weightTitle(String date) {
    return '$date体重';
  }

  @override
  String dayDetail_foodTitle(String date) {
    return '$date食物';
  }

  @override
  String dayDetail_memoTitle(String date) {
    return '$date备注';
  }

  @override
  String dayDetail_editWeightTitle(String date) {
    return '修改$date体重';
  }

  @override
  String dayDetail_editFoodTitle(String date) {
    return '修改$date食物';
  }

  @override
  String dayDetail_deleteWeightConfirm(String date) {
    return '要删除$date的体重记录吗？';
  }

  @override
  String dayDetail_deleteFoodConfirm(String date) {
    return '要删除$date的喂食记录吗？';
  }

  @override
  String dayDetail_deleteMemoConfirm(String date) {
    return '要删除$date的精神和备注吗？';
  }

  @override
  String dayDetail_recordedAt(String time) {
    return '$time 记录';
  }

  @override
  String dayDetail_foodTotal(String grams) {
    return '共 ${grams}g';
  }

  @override
  String dayDetail_photoOf(String target) {
    return '$target照片查看';
  }

  @override
  String dayDetail_more(String record) {
    return '$record的更多选项';
  }

  @override
  String dayDetail_centerOriginal(String weight) {
    return '中间 = 原来 ${weight}g';
  }

  @override
  String dayDetail_centerThatDay(String weight) {
    return '中间 = 当天 ${weight}g';
  }

  @override
  String dayDetail_centerDayBefore(String weight) {
    return '中间 = 前一天 ${weight}g';
  }

  @override
  String dayDetail_centerLater(String weight) {
    return '中间 = 之后的记录 ${weight}g';
  }

  @override
  String foodSheet_original(String grams, String food) {
    return '原来 ${grams}g · $food';
  }

  @override
  String get memoSheet_moodOnDay => '精神';

  @override
  String get memoSheet_hintOnDay => '请写下您注意到的情况';

  @override
  String get calendar_dayRecorded => '有记录';

  @override
  String get photo_title => '拍照查看';

  @override
  String get photo_frameGuide => '请把想了解的部位拍进画面';

  @override
  String get photo_noNeedToPick => '不用选择部位';

  @override
  String get photo_shutter => '拍照';

  @override
  String get photo_album => '从相册选择';

  @override
  String get photo_accessDeniedTitle => '无法使用相机或照片';

  @override
  String get photo_accessDeniedBody => '请在设置中允许访问，或从相册中选择照片';

  @override
  String get photo_openSettings => '打开设置';

  @override
  String get photo_pickFailed => '无法获取照片。请重试或从相册中选择';

  @override
  String get photo_runningTitle => '正在查看照片';

  @override
  String get photo_runningHeading => '正在看照片';

  @override
  String get photo_runningBody => '正在寻找照片中能看到的地方';

  @override
  String get photo_resultTitle => '照片查看结果';

  @override
  String get photo_retakeBlurryTitle => '照片模糊，难以判断';

  @override
  String get photo_retakeBlurryBody => '请在明亮的地方靠近一点拍';

  @override
  String get photo_retakeNoSubjectTitle => '照片中没有找到鸟或粪便';

  @override
  String get photo_retakeNoSubjectBody => '请让想了解的部位拍得大一些。如果判断有误，请自己选择部位';

  @override
  String get photo_retakeNotVisibleTitle => '想查看的部位看不清楚';

  @override
  String get photo_retakeNotCounted => '这张照片没有计入次数';

  @override
  String get photo_retake => '重新拍';

  @override
  String get photo_pickTarget => '自己选择部位';

  @override
  String get photo_askInText => '用文字问鹦鹉博士';

  @override
  String get photo_askMore => '继续问鹦鹉博士';

  @override
  String get photo_retry => '重试';

  @override
  String photo_limitTitle(int count) {
    return '本月的 $count 次\n照片查看已用完';
  }

  @override
  String photo_limitBody(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString起可以再次使用';
  }

  @override
  String get photo_errorTitle => '无法查看照片';

  @override
  String get photo_errorFailed => '请检查网络连接，稍后重试';

  @override
  String get photo_errorTooLarge => '照片太大。请选择小于 10MB 的照片';

  @override
  String get photo_errorUnreadable => '无法打开这张照片。请选择其他照片';

  @override
  String get photo_errorTooMany => '短时间内查看次数过多。请稍后重试';

  @override
  String photo_targetName(String target) {
    String _temp0 = intl.Intl.selectLogic(target, {
      'full_body': '全身',
      'eye': '眼睛',
      'beak': '喙',
      'feather': '羽毛',
      'foot': '脚',
      'droppings': '粪便',
      'other': '照片',
    });
    return '$_temp0';
  }

  @override
  String photo_checkedAs(String target) {
    String _temp0 = intl.Intl.selectLogic(target, {
      'full_body': '全身',
      'eye': '眼睛',
      'beak': '喙',
      'feather': '羽毛',
      'foot': '脚',
      'droppings': '粪便',
      'other': '照片',
    });
    return 'AI 按$_temp0查看';
  }

  @override
  String get photo_change => '更改';

  @override
  String get photo_changeTitle => '是哪个部位？';

  @override
  String get photo_changeNotice => '同一张照片更改部位也只算一次';

  @override
  String get photo_changeNotVisible => '这张照片中看不清所选的部位';

  @override
  String get photo_changeFailed => '无法更改部位。请重试';

  @override
  String get photo_seen => '照片中能看到的';

  @override
  String get photo_possibleCauses => '可能的原因';

  @override
  String get photo_nextStep => '可以这样做';

  @override
  String get photo_callNowTitle => '请现在就打电话';

  @override
  String get photo_noticeNotable => '有需要留意的地方。请致电可诊治鸟类的医院，把照片给他们看并咨询。';

  @override
  String get photo_noticeCallNow => '请现在就致电可诊治鸟类的医院。照片可以在路上再给他们看。';

  @override
  String get photo_noticeNothing =>
      '没有发现明显的地方。这并不表示它是健康的。如果有与平时不同的地方，请咨询可诊治鸟类的医院。';

  @override
  String get photo_noticeUnclear => '仅凭照片难以判断。如果担心，请咨询可诊治鸟类的医院。';

  @override
  String get photo_statusNotable => '有需要留意的地方';

  @override
  String get photo_statusNothing => '没有明显的地方';

  @override
  String get photo_statusUnclear => '难以判断';

  @override
  String get photo_statusCallNow => '有需要马上打电话的地方';

  @override
  String get photo_nothingNote => '这并不表示它是健康的。如果担心，请咨询医院。';

  @override
  String get photo_disclaimer => '这是 AI 仅根据一张照片写的内容，不是诊断。';

  @override
  String get answerReport_button => '举报';

  @override
  String get answerReport_buttonLabel => '举报这段 AI 生成的内容';

  @override
  String get answerReport_title => '哪里有问题？';

  @override
  String get answerReport_harmful => '危险或有害';

  @override
  String get answerReport_offensive => '令人不适或不当';

  @override
  String get answerReport_wrong => '与事实不符';

  @override
  String get answerReport_other => '其他';

  @override
  String get answerReport_detail => '请补充说明（选填）';

  @override
  String get answerReport_detailRequired => '请说明哪里有问题';

  @override
  String get answerReport_noteAnswer =>
      '提交后，我们会查看这条回答和它前面的问题。请勿填写姓名、联系方式等个人信息。';

  @override
  String get answerReport_notePhoto => '提交后，我们会查看这份结果。请勿填写姓名、联系方式等个人信息。';

  @override
  String get answerReport_send => '举报';

  @override
  String get answerReport_sent => '已收到举报，我们会核实';

  @override
  String get answerReport_limit => '今天的举报次数已用完，请明天再试';

  @override
  String get answerReport_failed => '发送失败，请稍后重试';

  @override
  String streak_days(int count) {
    return '第$count天';
  }

  @override
  String get streak_gained => '+1';

  @override
  String streak_birdsToday(int total, int done) {
    return '今天$total只中已记录$done只';
  }

  @override
  String get streak_start => '今天记录，就能开始连续记录';

  @override
  String streak_best(int count) {
    return '最高纪录 $count天';
  }

  @override
  String get streak_milestoneWeek => '已连续记录7天！坚持了一整周';

  @override
  String get streak_milestoneMonth => '已连续记录30天！坚持了一个月';

  @override
  String streak_milestone(int count) {
    return '已连续记录$count天！';
  }

  @override
  String get streak_rule => '称重当天就记录，才会算入连续记录。之后补填过去的日期，记录会保留，但不会算入连续记录。';

  @override
  String get streak_startedAfterUpdate => '更新前的记录无法确认是何时输入的，因此没有计入。这些记录仍然保留。';

  @override
  String streak_dayCounted(String day) {
    return '$day 已记录';
  }

  @override
  String streak_dayNotCounted(String day) {
    return '$day 未计入';
  }

  @override
  String get shelter_name => 'Lopi 休息屋';

  @override
  String shelter_nameWithCode(String code) {
    return 'Lopi 休息屋 · $code';
  }

  @override
  String get shelter_introTitle => '鸟儿进去休息，\n体重就会自动记录';

  @override
  String get shelter_introHandsFree => '无需动手，每次进去都会称重';

  @override
  String get shelter_introManyBirds => '养多只时按体重区分，不确定时会问您';

  @override
  String get shelter_introCarry => '去医院时，关上就能直接带走';

  @override
  String get shelter_introConnect => '我已经有了 · 去连接';

  @override
  String shelter_progress(int step, int total) {
    return '共 $total 步，第 $step 步';
  }

  @override
  String get shelter_prepareTitle => '请长按主机电源键\n3 秒';

  @override
  String get shelter_prepareBody => '三个绿灯闪烁就准备好了';

  @override
  String get shelter_prepareCharge => '没电时，可以用 USB-C 边充电边操作';

  @override
  String get shelter_prepareDone => '灯在闪烁';

  @override
  String get shelter_searchTitle => '正在寻找附近的\nLopi 休息屋';

  @override
  String get shelter_searchGiveUp => '没有找到';

  @override
  String get shelter_notFoundTitle => '没有找到\nLopi 休息屋';

  @override
  String get shelter_notFoundLights => '绿灯在闪烁吗';

  @override
  String get shelter_notFoundBluetooth => '手机蓝牙打开了吗';

  @override
  String get shelter_notFoundNear => '离主机在 1 米以内吗';

  @override
  String get shelter_searchAgain => '重新寻找';

  @override
  String get shelter_foundTitle => '找到附近的休息屋了';

  @override
  String get shelter_connect => '连接';

  @override
  String get shelter_errorTaken => '这个休息屋已登记在其他账号。请先在该账号中断开连接，再重试';

  @override
  String get shelter_errorConnect => '未能连接休息屋。请检查网络和休息屋后重试';

  @override
  String get shelter_wifiTitle => '连接家里的 Wi-Fi';

  @override
  String get shelter_wifiBody => '手机不在时也能上传记录';

  @override
  String get shelter_wifiUnsupported => '无法连接';

  @override
  String get shelter_wifi5GHz => '不支持 5GHz Wi-Fi';

  @override
  String get shelter_wifiNone => '休息屋没有找到 Wi-Fi';

  @override
  String shelter_wifiPasswordTitle(String network) {
    return '$network 的密码';
  }

  @override
  String get shelter_wifiPasswordHint => 'Wi-Fi 密码';

  @override
  String get shelter_wifiPasswordPrivacy => '密码只会传给休息屋，不会保存在应用或服务器中';

  @override
  String get shelter_errorWifiPassword => '请检查密码';

  @override
  String get shelter_errorWifi => '未能连接 Wi-Fi，请重试';

  @override
  String get shelter_installTitle => '请挂在鸟笼顶部';

  @override
  String get shelter_installScrew => '主机固定螺丝已拧紧';

  @override
  String get shelter_installWire => '已调好吊线长度';

  @override
  String get shelter_installOpening => '入口已转到打开的一侧（环带 0°）';

  @override
  String get shelter_installDone => '都好了';

  @override
  String get shelter_zeroTitle => '请让休息屋空着，\n稍等片刻';

  @override
  String get shelter_zeroBody => '正在把空屋重量调为 0';

  @override
  String get shelter_zeroNotEmptyTitle => '休息屋里\n有东西';

  @override
  String get shelter_zeroNotEmptyBody => '请取出鸟儿和玩具后重试';

  @override
  String get shelter_zeroFailedTitle => '未能归零';

  @override
  String get shelter_zeroFailedBody => '请确认休息屋没有晃动，并且离手机不远';

  @override
  String get shelter_zeroRetry => '重新归零';

  @override
  String get shelter_zeroDoneTitle => '已归零';

  @override
  String get shelter_next => '下一步';

  @override
  String get shelter_birdsTitle => '请选择使用\n这个休息屋的鸟';

  @override
  String shelter_birdWeight(String weight) {
    return '最近 ${weight}g';
  }

  @override
  String get shelter_birdNoWeight => '还没有体重记录';

  @override
  String get shelter_birdsHint => '养多只时按最近体重区分，不确定时会问您';

  @override
  String get shelter_birdsDone => '完成';

  @override
  String get shelter_errorBirds => '未能保存，请重试';

  @override
  String get shelter_doneTitle => '从现在起，进去休息\n就会记录体重';

  @override
  String get shelter_doneBody => '最初几天，请和手动称的体重对比一下';

  @override
  String get shelter_toRecords => '前往记录';

  @override
  String get shelter_hintIntro => '鸟儿坐进休息屋，体重就会自动记录';

  @override
  String shelter_hintMeasured(String time, String weight) {
    return '$time · Lopi 休息屋称得 ${weight}g';
  }

  @override
  String get shelter_hintNotYet => '今天还没有进过 Lopi 休息屋';

  @override
  String get shelter_myDevices => '我的设备';

  @override
  String get shelter_addDevice => '连接 Lopi 休息屋';

  @override
  String get shelter_setupUnfinished => '设置尚未完成';

  @override
  String get shelter_virtualTitle => '虚拟休息屋测试';

  @override
  String get shelter_virtualBody => '这不是真实设备。发送的体重会保留在鸟儿的记录中';

  @override
  String get shelter_virtualSit => '模拟鸟儿进入';

  @override
  String get shelter_virtualSaved => '体重已记录';

  @override
  String get shelter_virtualWaiting => '已收到，但无法确定是哪只鸟';

  @override
  String get shelter_virtualIgnored => '数值不可用，未保存';

  @override
  String get shelter_virtualQueued => '未能发送，下次会重新发送';

  @override
  String get shelter_notRegistered => '此设备的连接已断开，请重新连接';

  @override
  String get terms_consentTitle => '请同意以下条款以继续使用';

  @override
  String get terms_changedTitle => '条款已更新，请重新同意';

  @override
  String get terms_agreeAndContinue => '同意并继续';

  @override
  String get nickname_title => '请设置一个\n好友能看到的名字';

  @override
  String get nickname_note => '以后可以修改';

  @override
  String get shelterAsk_title => '您有 Lopi 休息屋吗？';

  @override
  String get shelterAsk_body => '挂在笼子里，鸟儿每次进去\n都会自动记录体重';

  @override
  String get shelterAsk_yes => '有，现在连接';

  @override
  String get shelterAsk_later => '以后再说';

  @override
  String get reminderPrompt_title => '明天也提醒您记录吗？';

  @override
  String get reminderPrompt_denied => '时间已保存。如需接收提醒，请在手机设置中开启通知';

  @override
  String profile_streak(int current, int best) {
    return '连续 $current 天 · 最长 $best 天';
  }

  @override
  String get profile_birds => '我的鸟';

  @override
  String get profile_addBird => '添加鸟儿';

  @override
  String get profile_birdsLoadFailed => '无法加载鸟的信息';

  @override
  String get profile_accountLoadFailed => '无法加载账号信息';

  @override
  String get profile_noNickname => '请设置名字';

  @override
  String birdAge_days(int days) {
    return '出生 $days 天';
  }

  @override
  String get birdAge_underMonth => '不满 1 个月';

  @override
  String birdAge_months(int months) {
    return '$months 个月';
  }

  @override
  String birdAge_years(int years) {
    return '$years 岁';
  }

  @override
  String birdAge_yearsUpTo(int years) {
    return '$years 岁以下';
  }

  @override
  String birdAge_yearsBetween(int from, int to) {
    return '$from~$to 岁';
  }

  @override
  String birdAge_yearsOrMore(int years) {
    return '$years 岁以上';
  }

  @override
  String get profileEdit_title => '编辑资料';

  @override
  String get profileEdit_photo => '照片';

  @override
  String get profileEdit_changePhoto => '更换照片';

  @override
  String get profileEdit_photoNote => '照片只保存在这部手机上';

  @override
  String get profileEdit_photoFailed => '无法保存照片';

  @override
  String get profileEdit_name => '名字';

  @override
  String get profileEdit_saved => '已保存';

  @override
  String get settings_title => '设置';

  @override
  String get settings_groupAccount => '账号';

  @override
  String get settings_groupNotifications => '通知';

  @override
  String get settings_groupRecords => '记录';

  @override
  String get settings_groupApp => '应用';

  @override
  String get settings_groupHelp => '帮助';

  @override
  String get settings_groupLegal => '条款';

  @override
  String get settings_language => '语言';

  @override
  String get settings_languageDevice => '跟随系统语言';

  @override
  String get settings_contact => '联系我们';

  @override
  String settings_contactCopied(String email) {
    return '无法打开邮件应用，已复制地址\n$email';
  }

  @override
  String get settings_usageStats => '发送使用统计';

  @override
  String get settings_usageStatsHint => '用于改进应用，不会发送名字或记录';

  @override
  String get settings_version => '版本';

  @override
  String get logout_title => '要退出登录吗？';

  @override
  String get logout_message => '重新登录后，记录会原样恢复。';

  @override
  String logout_unsent(int count) {
    return '还有 $count 条记录没有发送。它们会留在这部手机上，等您重新登录此账号时发送。如果在那之前删除应用，这些记录会丢失。';
  }

  @override
  String get logout_noWayBack =>
      '如果现在退出，将无法在此应用中再次登录这个账号。请先在“关联账号”中关联 Apple 或 Google。';

  @override
  String get linkedAccounts_title => '关联账号';

  @override
  String get linkedAccounts_email => '邮箱';

  @override
  String get linkedAccounts_linked => '已关联';

  @override
  String get linkedAccounts_link => '关联';

  @override
  String get linkedAccounts_unlink => '解除关联';

  @override
  String get linkedAccounts_lastMethod => '只剩一种登录方式时无法解除关联';

  @override
  String get linkedAccounts_none => '目前没有可以再次登录此应用的方式。请关联 Apple 或 Google。';

  @override
  String linkedAccounts_linkDone(String provider) {
    return '已关联 $provider 账号';
  }

  @override
  String linkedAccounts_unlinkTitle(String provider) {
    return '要解除 $provider 关联吗？';
  }

  @override
  String linkedAccounts_unlinkMessage(String provider) {
    return '将无法再用这个 $provider 账号登录，其他设备也会退出登录。记录会保留。';
  }

  @override
  String linkedAccounts_unlinkDone(String provider) {
    return '已解除 $provider 关联';
  }

  @override
  String linkedAccounts_otherUser(String provider) {
    return '这个 $provider 账号已被其他用户关联';
  }

  @override
  String get faq_weightQ => '在哪里记录体重？';

  @override
  String get faq_weightA => '在“记录”标签页点击记录体重的按钮即可输入。可以在顶部切换鸟。';

  @override
  String get faq_photoLimitQ => '照片查看有次数限制吗？';

  @override
  String get faq_photoLimitA => '每月可使用的次数有限。用完后会在页面上提示，次数在每月 1 日重置。';

  @override
  String get faq_answerQ => '鹦鹉博士的回答有多准确？';

  @override
  String get faq_answerA => '鹦鹉博士的回答仅供参考，不能代替诊断。如果担心鸟的健康，请务必咨询兽医。';

  @override
  String get faq_editQ => '如何修改或删除记录？';

  @override
  String get faq_editA =>
      '在“记录”标签页打开“日历”，点击日期并上拉下方面板，然后点击体重、食物或备注右侧的“···”即可修改或删除。当天给这只鸟称重后，日历才会打开。删除的记录无法恢复。';

  @override
  String get faq_exportQ => '可以把记录导出为文件吗？';

  @override
  String get faq_exportA =>
      '可以。在设置的“导出记录”中可获取Excel或CSV文件。如需给医院看最近30天的摘要，请在“记录”标签页的“日历”中打开“就诊摘要”，通过链接分享。';

  @override
  String get faq_deleteBirdQ => '删除鸟后，记录会怎样？';

  @override
  String get faq_deleteBirdA =>
      '该鸟的体重、食物和照片记录会一并删除，且无法恢复。连续记录不会减少。与鹦鹉博士以前的对话会保留，可以另行删除。';

  @override
  String get faq_deleteAccountQ => '注销账号后，记录会怎样？';

  @override
  String get faq_deleteAccountA =>
      '您的信息和鸟的所有记录会从服务器和这部手机上删除，且无法恢复。可以在“设置”最下方进行注销。';

  @override
  String get deleteAccount_heading => '注销后会删除的内容';

  @override
  String deleteAccount_records(int birds) {
    String _temp0 = intl.Intl.pluralLogic(
      birds,
      locale: localeName,
      other: '$birds 只鸟和所有记录',
      zero: '所有记录',
    );
    return '$_temp0';
  }

  @override
  String get deleteAccount_recordsDetail => '体重 · 食物 · 备注 · 照片';

  @override
  String get deleteAccount_chats => '与鹦鹉博士的对话';

  @override
  String get deleteAccount_chatsDetail => '所有已保存的咨询';

  @override
  String get deleteAccount_streak => '连续记录';

  @override
  String deleteAccount_streakDetail(int best) {
    return '最长 $best 天';
  }

  @override
  String get deleteAccount_account => '我的信息和设置';

  @override
  String get deleteAccount_accountDetail => '登录 · 同意 · 通知';

  @override
  String get deleteAccount_shelter => '休息屋连接';

  @override
  String deleteAccount_shelterDetail(int count) {
    return '$count 台';
  }

  @override
  String get deleteAccount_note =>
      '服务器和这部手机上的内容都会删除。尚未发送的记录也会一并消失，分享给医院的链接也将无法打开。';

  @override
  String get deleteAccount_confirm => '我已了解所有内容都会删除且无法恢复';

  @override
  String get deleteAccount_action => '注销账号';

  @override
  String get deleteAccount_done => '账号已注销';

  @override
  String get deleteAccount_failed => '注销失败。请检查网络后重试';

  @override
  String visitSummary_period(String date) {
    return '最近30天 · 截至$date';
  }

  @override
  String get visitSummary_weightTitle => '最近30天体重';

  @override
  String visitSummary_weightRange(String low, String high) {
    return '最低 ${low}g · 最高 ${high}g';
  }

  @override
  String visitSummary_weightChange(String date, String diff) {
    return '与$date相比 ${diff}g';
  }

  @override
  String visitSummary_weightDays(String days) {
    return '共记录了$days';
  }

  @override
  String get visitSummary_dailyRule => '一天测量多次时，显示您最后一次手动测量的数值。链接中会显示所有测量值。';

  @override
  String get visitSummary_weightNone => '最近30天没有体重记录';

  @override
  String get visitSummary_photosTitle => '照片中可见的情况';

  @override
  String get visitSummary_photosNote => '链接中不包含照片。就诊时请在应用中出示。';

  @override
  String get visitSummary_photosNone => '最近30天没有确认过照片';

  @override
  String get visitSummary_memosTitle => '最近备注';

  @override
  String visitSummary_memosCount(int count) {
    return '共$count条';
  }

  @override
  String get visitSummary_memosNone => '最近30天没有备注';

  @override
  String visitSummary_mood(String mood) {
    return '精神：$mood';
  }

  @override
  String visitSummary_unsent(int count) {
    return '还有$count条记录未发送。连接网络后会显示在链接中。';
  }

  @override
  String get visitSummary_loadFailed => '无法加载就诊摘要';

  @override
  String get visitSummary_shareNotice =>
      '收到链接的任何人在7天内都可以看到鸟的名字、品种、年龄和性别、每日体重、照片查看结果和备注。备注会原样显示，不包含您的个人信息。链接发送后无法撤回。';

  @override
  String visitSummary_shareText(String name) {
    return '$name 就诊摘要 · 7天内可打开';
  }

  @override
  String get export_title => '导出记录';

  @override
  String get export_birds => '鸟（可多选）';

  @override
  String get export_period => '时间范围';

  @override
  String get export_periodAll => '全部';

  @override
  String export_periodAllDates(String dates) {
    return '全部（$dates）';
  }

  @override
  String get export_period30 => '最近30天';

  @override
  String get export_periodCustom => '自选日期';

  @override
  String get export_start => '开始日期';

  @override
  String get export_end => '结束日期';

  @override
  String get export_items => '包含内容';

  @override
  String get export_photo => '照片查看结果';

  @override
  String get export_format => '文件格式';

  @override
  String get export_xlsx => 'Excel(.xlsx)';

  @override
  String get export_rowNote => '每只鸟每天一行。一天测量多次体重时，采用您最后一次手动测量的数值。';

  @override
  String get export_create => '生成文件';

  @override
  String get export_creating => '正在生成文件';

  @override
  String export_created(String format) {
    String _temp0 = intl.Intl.selectLogic(format, {
      'xlsx': 'Excel',
      'other': 'CSV',
    });
    return '已生成$_temp0文件 · 正在打开分享窗口';
  }

  @override
  String get export_none => '没有符合所选条件的记录。请更换时间范围或内容。';

  @override
  String get export_tooMany => '记录太多，无法放入一个文件。请减少鸟的数量或缩短时间范围。';

  @override
  String get export_unsentTitle => '还有未发送的记录';

  @override
  String export_unsentMessage(int count) {
    return '有$count条记录不会反映在文件中。联网后会自动发送。';
  }

  @override
  String get export_unsentConfirm => '仍然生成';

  @override
  String shelter_hintAsk(String what) {
    return '进休息屋的是哪只鸟？· $what';
  }

  @override
  String shelter_hintBattery(int percent) {
    return 'Lopi 休息屋电量 $percent% · 请充电';
  }

  @override
  String get shelter_hintDisconnected => 'Lopi 休息屋已断开连接';

  @override
  String get shelter_today => '今天';

  @override
  String get shelter_askTitle => '进休息屋的是哪只鸟？';

  @override
  String shelter_askUnlike(String what, String name, String weight) {
    return '$what（与$name平时的 ${weight}g 不同）';
  }

  @override
  String shelter_askAlike(String what, String names) {
    return '$what（$names平时的体重相近）';
  }

  @override
  String shelter_twoBirds(String first, String second) {
    return '$first和$second';
  }

  @override
  String shelter_askCount(String date, int count) {
    return '$date · 共 $count 次测量';
  }

  @override
  String get shelter_askPick => '如果混有多只鸟，请分别选择每只鸟的测量';

  @override
  String shelter_usualWeight(String weight) {
    return '平时 ${weight}g';
  }

  @override
  String get shelter_noRecentWeight => '没有最近体重';

  @override
  String get shelter_askNone => '都不是';

  @override
  String get shelter_askNoneBody => '将不计入这次测量';

  @override
  String shelter_answered(String name) {
    return '已计入$name的记录';
  }

  @override
  String shelter_moved(String name) {
    return '已移到$name的记录';
  }

  @override
  String get shelter_restored => '已恢复这次测量';

  @override
  String get shelter_restoredAsk => '已恢复，请选择是哪只鸟';

  @override
  String get shelter_alreadyChanged => '这次测量已在别处处理';

  @override
  String get shelter_move => '移到另一只鸟';

  @override
  String get shelter_moveTitle => '这是哪只鸟的测量？';

  @override
  String get shelter_restore => '恢复';

  @override
  String shelter_todayTitle(String name) {
    return '今日休息屋测量 · $name';
  }

  @override
  String shelter_mainShelter(String time) {
    return '代表值 · $time 首个稳定值';
  }

  @override
  String get shelter_mainManual => '代表值 · 手动测量';

  @override
  String get shelter_todayWeight => '今日体重';

  @override
  String get shelter_excludedLabel => '已排除';

  @override
  String get shelter_noneOfBirds => '不是任何一只鸟';

  @override
  String get shelter_weighAgain => '手动重新称重';

  @override
  String get shelter_openDay => '查看当天全部记录';

  @override
  String get shelter_readings => '休息屋测量';

  @override
  String shelter_readingsWaiting(int count) {
    return '$count 条待确认';
  }

  @override
  String get shelter_readingsEmpty => '最近 30 天没有测量';

  @override
  String get shelter_readingsFailed => '无法加载休息屋测量';

  @override
  String get shelter_connected => '已连接';

  @override
  String shelter_battery(int percent) {
    return '电量 $percent%';
  }

  @override
  String shelter_batteryLow(int percent) {
    return '电量 $percent% · 请充电';
  }

  @override
  String get shelter_connectionLost => '连接已断开';

  @override
  String shelter_todayCount(int count) {
    return '今日测量 $count 次';
  }

  @override
  String shelter_lastSeen(String time) {
    return '上次连接 $time';
  }

  @override
  String get shelter_chargeSoon => '电量不足，请用 USB-C 充电';

  @override
  String get shelter_reconnectHelp => '请检查主机的电源、电量和家里的网络。休息屋保存的测量会在重新连接后传来';

  @override
  String get shelter_whichBirds => '哪些鸟在用';

  @override
  String get shelter_zeroAgain => '重新归零';

  @override
  String get shelter_alerts => '休息屋通知';

  @override
  String get shelter_alertsBody => '需要确认是哪只鸟或电量不足时通知';

  @override
  String get shelter_unlink => '解除连接';

  @override
  String get shelter_unlinkTitle => '要解除休息屋的连接吗？';

  @override
  String get shelter_unlinkBody => '目前为止的体重记录会保留。';

  @override
  String shelter_unlinkWaiting(int count) {
    return '尚未选择是哪只鸟的 $count 次测量不会计入记录。';
  }

  @override
  String get shelter_unlinkAction => '解除';

  @override
  String get shelter_unlinked => '已解除休息屋的连接';

  @override
  String get shelter_changeFailed => '未能更改，请检查网络后重试';

  @override
  String get shelter_carryTitle => '可以带出门吗？';

  @override
  String get shelter_carryBody => '可以。关上入口直接带走即可。移动时重量不稳定，可能不会记录。重新挂好后请归零。';

  @override
  String get shelter_info => '设备信息';

  @override
  String get shelter_infoSerial => '序列号';

  @override
  String get shelter_infoFirmware => '固件';

  @override
  String get shelter_infoUnknown => '暂时未知';

  @override
  String get shelter_virtualBattery => '更改电量并发送状态';

  @override
  String get shelter_virtualSent => '已发送状态';

  @override
  String get shelter_virtualNotSent => '未能发送状态';

  @override
  String get hospital_find => '查找鸟类医院';

  @override
  String get hospital_title => '鸟类诊疗医院';

  @override
  String get hospital_nearMe => '我附近';

  @override
  String get hospital_regionAll => '全国';

  @override
  String hospital_region(String region) {
    String _temp0 = intl.Intl.selectLogic(region, {
      'seoul': '首尔',
      'gyeonggi': '京畿',
      'incheon': '仁川',
      'gangwon': '江原',
      'chungbuk': '忠北',
      'chungnam': '忠南',
      'daejeon': '大田',
      'sejong': '世宗',
      'jeonbuk': '全北',
      'jeonnam': '全南',
      'gwangju': '光州',
      'gyeongbuk': '庆北',
      'gyeongnam': '庆南',
      'daegu': '大邱',
      'ulsan': '蔚山',
      'busan': '釜山',
      'jeju': '济州',
      'beijing': '北京',
      'tianjin': '天津',
      'shenyang': '沈阳',
      'zhengzhou': '郑州',
      'nanjing': '南京',
      'suzhou': '苏州',
      'shanghai': '上海',
      'hangzhou': '杭州',
      'wuhan': '武汉',
      'chengdu': '成都',
      'guangzhou': '广州',
      'dongguan': '东莞',
      'hongkong': '香港',
      'taipei': '台北',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String hospital_regionChip(String region) {
    return '地区：$region';
  }

  @override
  String get hospital_regionTitle => '在哪个地区查找？';

  @override
  String get hospital_regionPick => '选择地区';

  @override
  String hospital_regionCount(String region, String count) {
    return '$region $count';
  }

  @override
  String hospital_sortDistance(int count) {
    return '由近到远 · $count 家';
  }

  @override
  String hospital_sortName(int count) {
    return '按名称 · $count 家';
  }

  @override
  String get hospital_locationTitle => '先看离您近的医院？';

  @override
  String get hospital_locationReason =>
      '您的位置仅用于计算到医院的距离，并在地图上显示您所在的位置，不会保存，也不会发送到我们的服务器。打开地图时，屏幕上显示的区域会发送给 NAVER，因此 NAVER 可能会推测出您的大致位置。';

  @override
  String get hospital_locationShort => '优先显示离您近的医院';

  @override
  String get hospital_locationUse => '用我的位置查找';

  @override
  String get hospital_locating => '正在获取您的位置…';

  @override
  String get hospital_locationDenied => '不使用位置也可以按地区查找';

  @override
  String get hospital_locationBlocked => '位置权限已关闭。请选择地区，或在手机设置中开启';

  @override
  String get hospital_locationOff => '手机的定位功能已关闭。请选择地区，或打开定位';

  @override
  String get hospital_locationNotFound => '未能获取您的位置。请选择地区查找';

  @override
  String get hospital_openSettings => '打开设置';

  @override
  String get hospital_nearbyEmptyTitle => '50 公里内没有找到医院';

  @override
  String get hospital_nearbyEmptyBody => '请选择地区查找其他医院。';

  @override
  String get hospital_nearRegions => '附近地区的医院';

  @override
  String hospital_unlocated(int count) {
    return '其他地区还有 $count 家医院，请按地区查看。';
  }

  @override
  String get hospital_regionEmpty => '该地区没有收录鸟类诊疗医院';

  @override
  String get hospital_listEmpty => '没有收录医院';

  @override
  String get hospital_loadFailed => '无法加载医院列表';

  @override
  String get hospital_refreshFailed => '刷新失败，请稍后重试';

  @override
  String hospital_distanceMeters(String value) {
    return '$value 米';
  }

  @override
  String hospital_distanceKm(String value) {
    return '$value 公里';
  }

  @override
  String hospital_distanceAbout(String distance) {
    return '约 $distance';
  }

  @override
  String get hospital_distanceUnder => '1 公里以内';

  @override
  String get hospital_distanceNote => '距离为直线距离，实际路程可能更远。';

  @override
  String get hospital_open => '营业中';

  @override
  String get hospital_onBreak => '休息中';

  @override
  String get hospital_closed => '已结束营业';

  @override
  String get hospital_closedToday => '今日休诊';

  @override
  String hospital_opensAt(String time) {
    return '$time 开始';
  }

  @override
  String hospital_tomorrowAt(String time) {
    return '明天 $time';
  }

  @override
  String hospital_range(String start, String end) {
    return '$start – $end';
  }

  @override
  String hospital_nextDay(String time) {
    return '次日 $time';
  }

  @override
  String get hospital_midnight => '午夜';

  @override
  String get hospital_allDay => '24 小时';

  @override
  String hospital_breakRange(String range) {
    return '休息 $range';
  }

  @override
  String get hospital_holiday => '今天是韩国公休日';

  @override
  String hospital_confirmedOn(String date) {
    return '已于 $date 向医院确认';
  }

  @override
  String get hospital_callAhead => '前往前请致电询问能否接诊您的鸟，以及何时方便就诊。';

  @override
  String get hospital_nightNo => '夜间不诊疗鸟类';

  @override
  String get hospital_nightAsk => '夜间鸟类诊疗请致电询问';

  @override
  String get hospital_noPhoneBody => '请在地图上找到医院并查询电话号码。';

  @override
  String get hospital_call => '电话';

  @override
  String get hospital_callAction => '拨打电话';

  @override
  String get hospital_directions => '路线';

  @override
  String hospital_callFailed(String phone) {
    return '无法打开电话应用。号码是 $phone';
  }

  @override
  String get hospital_detailTitle => '医院信息';

  @override
  String get hospital_detailMissing => '该医院目前无法查看';

  @override
  String get hospital_todayHours => '今日营业时间（韩国时间）';

  @override
  String get hospital_hoursUnknownBody => '前往前请先了解营业时间。';

  @override
  String get hospital_hoursHospitalOnly => '这是医院整体的营业时间，鸟类诊疗时间可能不同。';

  @override
  String get hospital_hoursBird => '以上按鸟类诊疗时间显示';

  @override
  String get hospital_address => '地址';

  @override
  String get hospital_addressPartial => '请在地图上按医院名称查找';

  @override
  String get hospital_copy => '复制';

  @override
  String get hospital_copied => '已复制韩文名称和地址';

  @override
  String get hospital_phone => '电话';

  @override
  String get hospital_showDriver => '向司机出示韩文地址';

  @override
  String get hospital_showDriverBody => '这是医院的韩文名称和地址，请向出租车司机出示此画面。';

  @override
  String get hospital_visitSummary => '出示就诊摘要';

  @override
  String get hospital_mapTitle => '用哪个地图打开路线？';

  @override
  String get hospital_mapKakao => '用 KakaoMap 打开';

  @override
  String get hospital_mapNaver => '用 Naver Map 打开';

  @override
  String get hospital_mapKakaoWeb => '打开 KakaoMap 网页版';

  @override
  String get hospital_mapNaverWeb => '打开 Naver Map 网页版';

  @override
  String get hospital_mapSearchNote => '将按名称和地址搜索，请核对是否为该医院。';

  @override
  String get hospital_mapFailed => '无法打开地图';

  @override
  String get hospital_linkFailed => '无法打开链接';

  @override
  String get hospital_report => '反馈错误信息';

  @override
  String get hospital_reportTitle => '哪里有误？';

  @override
  String get hospital_reportPhone => '电话号码';

  @override
  String get hospital_reportHours => '营业时间';

  @override
  String get hospital_reportAddress => '地址';

  @override
  String get hospital_reportNoBirds => '不诊疗鸟类';

  @override
  String get hospital_reportClosed => '已停业或搬迁';

  @override
  String get hospital_reportOther => '其他';

  @override
  String get hospital_reportDetail => '请填写您了解的情况（选填）';

  @override
  String get hospital_reportDetailRequired => '请说明哪里有误';

  @override
  String get hospital_reportNote => '我们会向医院核实后再修改。请勿填写姓名、联系方式等个人信息。';

  @override
  String get hospital_reportSend => '发送';

  @override
  String get hospital_reportSent => '感谢反馈，我们会核实后更新';

  @override
  String get hospital_reportLimit => '今天的反馈次数已用完，请明天再试';

  @override
  String get hospital_reportFailed => '发送失败，请稍后重试';

  @override
  String get hospital_sources => '医院信息来源';

  @override
  String get hospital_sourceList => '医院列表';

  @override
  String get hospital_sourceCoordinates => '位置';

  @override
  String get hospital_sourcePhone => '电话号码';

  @override
  String get hospital_sourceModified => '内容经修改';

  @override
  String get birdProfile_more => '管理菜单';

  @override
  String get birdProfile_noBird => '找不到这只鸟';

  @override
  String get birdProfile_loadFailed => '无法加载鸟的信息';

  @override
  String get birdProfile_genderUnknown => '性别未知';

  @override
  String birdProfile_stage(String stage) {
    String _temp0 = intl.Intl.selectLogic(stage, {
      'adult': '成年期',
      'post_growth': '后续成长期',
      'rapid_growth': '快速成长期',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get birdProfile_records => '记录 · 健康';

  @override
  String birdProfile_weekChange(String change) {
    return '最近7天 ${change}g';
  }

  @override
  String get birdProfile_weekSame => '最近7天没有变化';

  @override
  String get birdProfile_openRecords => '在记录中查看详情';

  @override
  String birdProfile_monthDays(int days) {
    return '本月记录 $days 天';
  }

  @override
  String get birdProfile_photo => '照片查看';

  @override
  String get birdProfile_photoNone => '还没有用照片查看过';

  @override
  String get birdProfile_photoAll => '查看全部照片结果';

  @override
  String birdProfile_ask(String name) {
    return '向鹦鹉博士询问$name';
  }

  @override
  String get birdProfile_foods => '食物';

  @override
  String get birdProfile_foodsShared => '已登记的食物由所有鸟共用';

  @override
  String birdProfile_perGram(String nutrient, String amount) {
    return '每1g$nutrient $amount';
  }

  @override
  String birdProfile_nutrientLine(
    String nutrient,
    String label,
    String amount,
  ) {
    return '$nutrient $label · 每1g $amount';
  }

  @override
  String get birdProfile_noNutrients => '没有记录成分';

  @override
  String get birdProfile_info => '基本信息';

  @override
  String get birdProfile_species => '品种';

  @override
  String get birdProfile_gender => '性别';

  @override
  String get birdProfile_edit => '修改信息';

  @override
  String get birdProfile_delete => '删除鸟';

  @override
  String foodDelete_title(String name) {
    return '删除$name吗？';
  }

  @override
  String get foodDelete_message => '删除此食物后，过去的记录仍会保留。';

  @override
  String get foodDelete_done => '已删除食物';

  @override
  String get foodDelete_failed => '未能删除食物，请重试';

  @override
  String get birdPhotos_title => '过去的照片结果';

  @override
  String get birdPhotos_retention => '照片自查看之日起保存30天。之后照片会被删除，只保留结果。';

  @override
  String get birdPhotos_expired => '照片已过保存期，只保留结果';

  @override
  String get birdPhotos_notStored => '没有保存的照片';

  @override
  String get birdPhotos_imageFailed => '无法加载照片';

  @override
  String get birdPhotos_oldResult => '这是用旧方式查看的结果，只显示日期和部位';

  @override
  String get birdPhotos_listFailed => '无法加载过去的结果';

  @override
  String get birdPhotos_ask => '询问鹦鹉博士';

  @override
  String get birdPhotos_deleteTitle => '删除此结果吗？';

  @override
  String get birdPhotos_deleteMessage =>
      '照片和查看结果将被删除，且无法恢复。\n\n与鹦鹉博士以前的对话中，关于这张照片的内容会保留。可以在“以前的对话”中另行删除。';

  @override
  String get birdPhotos_deleted => '已删除结果';

  @override
  String get birdPhotos_deleteFailed => '未能删除结果，请重试';

  @override
  String get birdEdit_name => '名字';

  @override
  String get birdEdit_unknown => '未知';

  @override
  String get birdEdit_stageNote => '成长阶段会根据生日自动计算';

  @override
  String birdDelete_title(String name) {
    return '删除$name吗？';
  }

  @override
  String get birdDelete_message =>
      '体重、食物记录、备注和精神、照片及查看结果都会被删除，且无法恢复。已分享的就诊摘要链接也将无法打开。';

  @override
  String get birdDelete_streak => '只记录了这只鸟的日子仍会计入连续记录。';

  @override
  String get birdDelete_kept =>
      '已登记的食物会保留。与鹦鹉博士以前的对话中，也会保留这只鸟的名字和相关内容。可以在“以前的对话”中另行删除。';

  @override
  String birdDelete_done(String name) {
    return '已删除$name';
  }

  @override
  String get birdDelete_failed => '未能删除。请检查网络连接后重试';

  @override
  String get a11y_openBirdProfile => '查看鸟的资料';

  @override
  String get friend_section => '好友';

  @override
  String friend_count(int count) {
    return '$count 位好友';
  }

  @override
  String get friend_noName => '未设置名字的用户';

  @override
  String get friend_loadFailed => '好友加载失败';

  @override
  String get friend_emptyTitle => '邀请朋友一起记录吧';

  @override
  String get friend_emptyBody => '互相为连续记录加油，每天坚持记录';

  @override
  String get friend_invite => '邀请朋友';

  @override
  String friend_inviteText(String code) {
    return '来 Perch Care 和我一起记录吧！在应用的“我的”页面点击“添加好友”，输入我的好友码 $code。';
  }

  @override
  String get friend_find => '用好友码查找';

  @override
  String get friend_add => '添加好友';

  @override
  String friend_myCode(String code) {
    return '好友码 $code';
  }

  @override
  String friend_myCodeBar(String code) {
    return '我的好友码 · $code';
  }

  @override
  String get friend_copy => '复制';

  @override
  String get friend_copyCode => '复制好友码';

  @override
  String get friend_codeCopied => '已复制好友码';

  @override
  String get friend_codeLoadFailed => '好友码加载失败';

  @override
  String get friend_changeCode => '更换我的好友码';

  @override
  String get friend_changeCodeTitle => '要更换好友码吗？';

  @override
  String get friend_changeCodeBody => '别人将无法再用现在的好友码找到您。已有的好友不受影响。';

  @override
  String get friend_changeCodeConfirm => '更换';

  @override
  String get friend_codeChanged => '好友码已更换';

  @override
  String get friend_changeCodeLimit => '今天无法再更换，请明天再试';

  @override
  String get friend_codeLabel => '好友码';

  @override
  String get friend_codeHint => '请输入 PERCH- 后的 4 位字母或数字';

  @override
  String get friend_clear => '清除';

  @override
  String get friend_searchResult => '查找结果';

  @override
  String get friend_notFound => '用这个好友码找不到人，请再确认一下';

  @override
  String get friend_searchLimit => '查找次数过多，请稍后再试';

  @override
  String get friend_searchFailed => '查找失败。请检查网络后重试';

  @override
  String get friend_searchSelf => '这是您自己的好友码';

  @override
  String get friend_searchAlready => '您已经是好友了';

  @override
  String get friend_requested => '已发送申请';

  @override
  String friend_requestSent(String name) {
    return '已向 $name 发送好友申请';
  }

  @override
  String friend_requestReceived(String name) {
    return '$name 想加您为好友';
  }

  @override
  String get friend_requests => '收到的好友申请';

  @override
  String get friend_accept => '接受';

  @override
  String get friend_decline => '拒绝';

  @override
  String friend_accepted(String name) {
    return '您和 $name 成为好友了';
  }

  @override
  String get friend_declined => '已拒绝申请';

  @override
  String get friend_requestGone => '该申请已处理或已不存在';

  @override
  String get friend_limit => '其中一方的好友已满';

  @override
  String get friend_actionFailed => '操作未成功，请重试';

  @override
  String get friend_block => '拉黑';

  @override
  String friend_blockTitle(String name) {
    return '要拉黑 $name 吗？';
  }

  @override
  String get friend_blockBody => '将拒绝该申请，今后双方都无法查找或添加对方。不会通知对方。';

  @override
  String get friend_blocked => '已拉黑';

  @override
  String friend_blockedCount(int count) {
    return '已拉黑 $count 人';
  }

  @override
  String get friend_blockedTitle => '已拉黑的人';

  @override
  String get friend_unblock => '取消拉黑';

  @override
  String get friend_streak => '连续记录';

  @override
  String friend_days(int count) {
    return '$count 天';
  }

  @override
  String get friend_state => '状态';

  @override
  String get friend_stateStable => '稳定';

  @override
  String get friend_stateChanged => '有变化';

  @override
  String get friend_stateUnknown => '暂时无法判断';

  @override
  String get friend_shareNotice => '好友只能看到连续记录、今天是否已记录和大致状态。后两项可以在设置中关闭';

  @override
  String get friend_acceptNotice => '接受后，您可以看到彼此的连续记录、今天是否已记录和大致状态。后两项可以在设置中关闭';

  @override
  String get friend_gone => '该用户不在您的好友列表中';

  @override
  String get faq_friendQ => '好友能看到什么？';

  @override
  String get faq_friendA =>
      '只能看到您的名字、连续记录天数、今天是否已记录和大致状态（稳定或有变化）。看不到鸟的名字、体重数值、照片、备注和咨询内容。今天是否已记录和状态可以在设置的“好友可见内容”中关闭。';

  @override
  String deleteAccount_friends(int count) {
    return '与 $count 位好友的联系';
  }

  @override
  String get deleteAccount_friendsDetail => '包括好友码';

  @override
  String friend_countTogether(int count, int together) {
    return '$count 位好友 · 一起记录 $together 位';
  }

  @override
  String get friend_togetherStart => '开始一起连续记录';

  @override
  String get friend_togetherRule => '只有两人都记录的日子才会累计';

  @override
  String friend_togetherAsked(String name) {
    return '已邀请 $name 一起连续记录';
  }

  @override
  String get friend_togetherWaiting => '已发送邀请 · 等待接受';

  @override
  String friend_togetherReceived(String name) {
    return '$name 想和您一起连续记录';
  }

  @override
  String get friend_togetherReceivedShort => '想和您一起连续记录';

  @override
  String friend_togetherStarted(String name) {
    return '您和 $name 开始一起连续记录了';
  }

  @override
  String get friend_togetherOn => '正在一起连续记录';

  @override
  String friend_togetherDay(int count) {
    return '一起第 $count 天';
  }

  @override
  String friend_togetherDays(int count) {
    return '一起 $count 天';
  }

  @override
  String get friend_poke => '戳一戳';

  @override
  String get friend_cheer => '加油';

  @override
  String friend_poked(String name) {
    return '您戳了 $name 一下';
  }

  @override
  String get friend_cheered => '已发送加油';

  @override
  String get friend_oncePerDay => '戳一戳和加油每天各可以发送一次';

  @override
  String friend_recordedToday(String name) {
    return '$name 今天已经记录了';
  }

  @override
  String friend_todayNotShared(String name) {
    return '$name 未分享今天是否已记录。您看到的是截至昨天的连续记录，也不能戳一戳';
  }

  @override
  String get friendSharing_title => '好友可见内容';

  @override
  String get friendSharing_state => '状态';

  @override
  String get friendSharing_stateHint => '显示为“稳定”或“有变化”。关闭后显示为“暂时无法判断”。';

  @override
  String get friendSharing_today => '今天是否已记录';

  @override
  String get friendSharing_todayHint => '关闭后，好友不能戳您。今天的记录从第二天起才会计入好友看到的天数和状态。';

  @override
  String get friendSharing_notice => '名字和连续记录始终可见。更改后不会通知好友。';

  @override
  String get friendSharing_loadFailed => '无法加载设置';

  @override
  String get friend_greeting => '发送问候';

  @override
  String get friend_greetingText => '最近怎么样？想问问您和小鸟过得好不好。';

  @override
  String get friend_more => '更多';

  @override
  String get friend_unfriend => '删除好友';

  @override
  String friend_unfriendTitle(String name) {
    return '要删除好友 $name 吗？';
  }

  @override
  String get friend_unfriendBody => '您将不再看到彼此的连续记录。';

  @override
  String get friend_unfriendBodyTogether => '您将不再看到彼此的连续记录，一起连续记录也会结束。';

  @override
  String get friend_unfriendConfirm => '删除';

  @override
  String get friend_unfriended => '已删除好友';

  @override
  String get friend_blockFriendBody => '将删除好友，今后双方都无法查找或添加对方。不会通知对方。';

  @override
  String streak_togetherFriends(int count) {
    return '一起记录的好友 $count 位';
  }

  @override
  String get deleteAccount_friendsTogether => '包括一起连续记录';

  @override
  String get emergency_button => '紧急';

  @override
  String get emergency_title => '情况紧急吗？';

  @override
  String get emergency_body => '如果您的鸟看起来情况紧急，请不要等待这里的回答，立即致电鸟类医院。';

  @override
  String get emergency_callBefore => '即使医院在营业，也可能不接诊鸟类。出发前请先致电，确认现在能否接诊您的鸟。';

  @override
  String get emergency_signsTitle => '出现这些症状，请现在就打电话';

  @override
  String get emergency_signs =>
      '呼吸困难\n流血不止\n抽搐、倒下或没有反应\n站不稳或歪头\n趴在笼底或站不上栖木\n完全不吃东西\n无法吞咽\n吸入烟雾或有毒物质，或吃了有害的东西\n被猫或狗咬伤、抓伤，即使看不到伤口\n摔落或撞到东西\n烧伤或烫伤\n伤口很深或疑似骨折\n眼睛受伤\n腿或翅膀动不了\n用力却下不出蛋\n泄殖腔（排泄口）有东西脱出\n粪便发红或发黑\n没有排便或明显减少\n过热：喘气并张开翅膀\n人工喂养的雏鸟嗉囊不排空';

  @override
  String get emergency_notListed => '即使这里没有列出，只要担心就请打电话。';

  @override
  String get emergency_onTheWayTitle => '去医院的路上';

  @override
  String get emergency_onTheWay =>
      '请把它放进安静、光线暗的外出笼，用毛巾遮住三面。\n不要压到胸部，尽量少碰它。\n不要强行喂食或灌水。\n不要喂没有处方的药。\n不要在伤口上涂油性药膏。\n不要为了让蛋出来而喂油或涂油。';

  @override
  String get hospital_emergency => '急诊';

  @override
  String hospital_emergencyCount(int count) {
    return '夜间诊疗鸟类 · $count家';
  }

  @override
  String get hospital_emergencyNoneBody =>
      '有些医院夜间不接诊鸟类，名称中有“24”的也一样。出发前请务必致电询问现在能否接诊您的鸟。';

  @override
  String get hospital_emergencyNoPhones => '请从全部医院中选择，并在地图上查找电话。';

  @override
  String hospital_emergencySeeConfirmed(int count) {
    return '查看其他地区的 $count 家';
  }

  @override
  String hospital_callFirstTitle(int count) {
    return '建议先致电的医院 · $count家';
  }

  @override
  String get hospital_callFirstElsewhere => '以下是其他地区的医院，按距离由近到远排列。';

  @override
  String get hospital_showAll => '查看全部医院';

  @override
  String get hospital_todayVisit => '今天就诊';

  @override
  String get hospital_phoneConsult => '电话咨询';

  @override
  String hospital_todayVisitCount(int count) {
    return '今天可就诊 · $count家';
  }

  @override
  String hospital_phoneConsultCount(int count) {
    return '可电话咨询 · $count家';
  }

  @override
  String get hospital_todayVisitAsk => '出发前请先致电，确认是否诊疗鸟类、今天能否就诊。';

  @override
  String get hospital_phoneConsultAsk => '电话咨询不能代替诊疗。如果鸟儿情况紧急，请在“急诊”中查找医院。';

  @override
  String hospital_askByPhoneTitle(int count) {
    return '请先致电询问 · $count家';
  }

  @override
  String get hospital_visitWalkIn => '无需预约即可就诊';

  @override
  String get hospital_visitSameDayCall => '当天致电后可就诊';

  @override
  String get hospital_visitReservation => '需要预约';

  @override
  String get hospital_consultYes => '可以电话咨询';

  @override
  String get hospital_consultNo => '不提供电话咨询';

  @override
  String get hospital_hospitalOpenOnly => '医院营业中 · 鸟类诊疗请致电询问';

  @override
  String get hospital_nightConfirmed => '夜间诊疗鸟类';

  @override
  String hospital_nightConfirmedOn(String date) {
    return '夜间诊疗鸟类 · $date已向医院确认';
  }

  @override
  String hospital_nightOutdated(String date) {
    return '夜间鸟类诊疗请致电询问（截至$date）';
  }

  @override
  String hospital_listFrom(String time) {
    return '列表获取于$time';
  }

  @override
  String hospital_listRefreshing(String time) {
    return '列表获取于$time · 正在更新';
  }

  @override
  String hospital_listOutdated(String time) {
    return '列表获取于$time。未能更新，电话或时间可能已变更。';
  }

  @override
  String hospital_outdated(String date) {
    return '截至$date的信息 · 前往前请致电';
  }

  @override
  String get hospital_outdatedBody => '信息可能已变更。前往前请致电询问是否接诊鸟类及诊疗时间。';

  @override
  String get hospital_hoursOutdated => '这是之前向医院了解的时间，前往前请致电。';

  @override
  String get hospital_viewMap => '地图';

  @override
  String get hospital_viewList => '列表';

  @override
  String hospital_mapCount(int count) {
    return '$count 家鸟类诊疗医院';
  }

  @override
  String get hospital_mapFromNaver => '地图由 NAVER 提供。使用地图时，屏幕上显示的区域会发送给 NAVER。';

  @override
  String get hospital_mapUnavailable => '暂时无法显示地图，先为您显示列表';

  @override
  String get hospital_mapSlow => '地图尚未完全加载。您可以在列表中查看相同的医院。';

  @override
  String hospital_mapUnlocated(int count) {
    return '另有 $count 家医院可在列表中查看。';
  }

  @override
  String get hospital_mapShowList => '以列表显示';

  @override
  String get hospital_mapReader => '医院地图。使用屏幕朗读时，可在列表中查看相同的医院。';

  @override
  String get hospital_mapPinClinic => '鸟类诊疗医院';

  @override
  String get hospital_mapPinCall => '请先致电的医院';

  @override
  String get graph_periodLabel => '图表时段';

  @override
  String get graph_week => '周';

  @override
  String get graph_month => '月';

  @override
  String get graph_all => '全部';

  @override
  String graph_dates(String start, String end) {
    return '$start~$end';
  }

  @override
  String graph_datesSpoken(String start, String end) {
    return '$start至$end';
  }

  @override
  String graph_recorded(int total, int days) {
    return '$total天中记录了$days天';
  }

  @override
  String graph_dayCount(int count) {
    return '$count天';
  }

  @override
  String graph_weightTotal(String name, String days) {
    return '$name的体重共记录了$days';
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
    return '体重图表，$dates，$recorded。最初 ${first}g，最后 ${last}g，最低 ${low}g，最高 ${high}g';
  }

  @override
  String get graph_weightEmpty => '这段时间没有体重记录';

  @override
  String graph_foodAverage(int days, String grams) {
    return '记录了$days天 · 日均 ${grams}g';
  }

  @override
  String graph_foodUnknown(int days) {
    return '不含未知的$days天';
  }

  @override
  String get graph_foodOnlyUnknown => '这段时间只记录了喂食量，无法得知进食量';

  @override
  String get graph_foodEmpty => '这段时间没有食物记录';

  @override
  String get graph_foodLoading => '正在加载食物记录';

  @override
  String get graph_foodFailed => '未能加载全部食物记录';

  @override
  String graph_foodSpoken(
    String dates,
    String summary,
    String low,
    String high,
  ) {
    return '食物图表，$dates。$summary。最少的一天 ${low}g，最多的一天 ${high}g';
  }

  @override
  String graph_foodSpokenShort(String dates, String summary) {
    return '食物图表，$dates。$summary';
  }

  @override
  String graph_needForTrend(int count) {
    return '再记录 $count 次，就能看到体重走势';
  }

  @override
  String graph_left(int count) {
    return '还差 $count 次 · 一天称多次也算 1 次';
  }

  @override
  String graph_reference(String range) {
    return '成鸟参考体重 $range';
  }

  @override
  String graph_referenceTitle(String breed) {
    return '什么是$breed的参考体重？';
  }

  @override
  String get graph_thisBreed => '该品种';

  @override
  String graph_referenceBody(String range) {
    return '这是同品种成鸟较合适的体重范围（$range）。数值来自 Perch Care 的品种体重表，仅供参考。合适的体重会因性别和天生体格而不同，请结合兽医的建议参考。';
  }

  @override
  String get graph_referenceGrowing => '成长期的鸟不与成鸟参考体重比较';

  @override
  String get graph_referenceNone => '品种未知或不在品种体重表中，因此不显示参考体重';

  @override
  String get graph_referenceReview => '该品种不提供参考体重';

  @override
  String get graph_referenceAge => '登记生日或大致年龄后，可显示成鸟的参考体重';

  @override
  String get accuracy_title => '分析准确度';

  @override
  String get accuracy_low => '低';

  @override
  String get accuracy_medium => '中';

  @override
  String get accuracy_high => '高';

  @override
  String get accuracy_veryHigh => '很高';

  @override
  String get accuracy_lowHint => '再记录几天体重就会提高';

  @override
  String get accuracy_mediumHint => '继续记录体重会进一步提高';

  @override
  String get accuracy_highHint => '最近的体重记录积累得不错';

  @override
  String get accuracy_veryHighHint => '基于充足的体重记录';

  @override
  String get accuracy_meaning => '表示记录是否充足，不代表健康程度';

  @override
  String get accuracy_waiting => '最新记录传到服务器后会计算并显示';

  @override
  String get graph_weekly => '曲线为周平均';

  @override
  String get hospital_areaKorea => '韩国';

  @override
  String get hospital_areaChinese => '中文地区';

  @override
  String get hospital_cityAll => '全部城市';

  @override
  String get hospital_cityNote => '点城市查看医院，圆圈里的数字是医院数量。这是城市示意图，位置和距离不代表实际。';

  @override
  String get hospital_openMap => '打开地图';

  @override
  String get hospital_copyAddress => '复制地址';

  @override
  String get hospital_copiedLocal => '已复制医院名称和地址';

  @override
  String get hospital_mapOpenTitle => '用哪个地图打开？';

  @override
  String get hospital_mapSearchCity => '将按医院名称和城市搜索。请核对地址，确认是否正确。';

  @override
  String get hospital_mapAmap => '用高德地图打开';

  @override
  String get hospital_mapAmapWeb => '打开高德地图网页版';

  @override
  String get hospital_mapBaidu => '用百度地图打开';

  @override
  String get hospital_mapBaiduWeb => '打开百度地图网页版';

  @override
  String get hospital_mapApple => '用 Apple 地图打开';

  @override
  String get hospital_todayHoursLocal => '今日营业时间（当地时间）';

  @override
  String get hospital_holidayLocal => '今天是当地公休日';
}
