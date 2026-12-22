// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get common_save => 'Save';

  @override
  String get common_cancel => 'Cancel';

  @override
  String get common_confirm => 'OK';

  @override
  String get common_close => 'Close';

  @override
  String get common_delete => 'Delete';

  @override
  String get common_edit => 'Edit';

  @override
  String get common_later => 'Later';

  @override
  String get common_view => 'View';

  @override
  String get common_noData => 'No data available';

  @override
  String get common_loading => 'Loading...';

  @override
  String get common_saveSuccess => 'Saved successfully.';

  @override
  String common_saveError(String error) {
    return 'Error while saving: $error';
  }

  @override
  String get common_collapse => 'Collapse';

  @override
  String common_showAll(int count) {
    return 'Show all ($count)';
  }

  @override
  String get onboarding_title => 'Nice to meet you!';

  @override
  String get onboarding_description =>
      'Beyond simple records, understand your parrot\'s\ncondition more deeply with AI analysis.';

  @override
  String get btn_start => 'Get Started';

  @override
  String get intro_skip => 'Skip';

  @override
  String get intro_next => 'Next';

  @override
  String get intro_weightTitle => 'Just log weight once a day';

  @override
  String get intro_weightBody => 'See small changes as a trend';

  @override
  String get intro_askTitle => 'Something looks off? Just ask';

  @override
  String get intro_askBody => 'Get answers based on your records and photos';

  @override
  String get intro_friendTitle => 'It\'s easier to keep going with friends';

  @override
  String get intro_friendBody => 'Cheer on each other\'s streaks';

  @override
  String get intro_sampleStreak => 'Day 7';

  @override
  String get intro_sampleToday => '· 1 of 2 birds logged today';

  @override
  String get intro_sampleFriend => 'Minji';

  @override
  String get intro_sampleTogether => '5 days together';

  @override
  String get intro_sampleFriendStreak => '21 days';

  @override
  String intro_page(int page, int total) {
    return 'Intro page $page of $total';
  }

  @override
  String get login_headline => 'Start your bird\'s\nhealth record today';

  @override
  String get login_continueEmail => 'Continue with email';

  @override
  String get email_continue => 'Continue';

  @override
  String get email_welcomeBack => 'Welcome back';

  @override
  String get email_forgotPassword => 'I forgot my password';

  @override
  String get email_createPassword => 'Create a password';

  @override
  String get email_passwordAgain => 'Enter it again';

  @override
  String get email_passwordRule =>
      'At least 8 characters with letters and numbers';

  @override
  String get reset_title => 'Reset your password';

  @override
  String reset_codeSent(String email) {
    return 'We sent a 6-digit code to $email';
  }

  @override
  String get reset_codeLabel => '6-digit code';

  @override
  String get reset_codeRequired => 'Enter all 6 digits';

  @override
  String get reset_submit => 'Change password';

  @override
  String get reset_resend => 'Resend code';

  @override
  String get reset_tooMany =>
      'Too many attempts. Wait a moment, then request a new code';

  @override
  String get account_existsGoogle => 'This email is registered with Google';

  @override
  String get account_existsApple => 'This email is registered with Apple';

  @override
  String get account_existsEmail => 'This email is registered with a password';

  @override
  String get account_exists => 'There\'s already an account with this email';

  @override
  String get account_existsBody => 'Sign in to the same account?';

  @override
  String get account_noMethodBody =>
      'You can\'t use your original sign-in method on this device. Create a password to sign in with your email.';

  @override
  String get account_continueGoogle => 'Continue with Google';

  @override
  String get account_continueApple => 'Continue with Apple';

  @override
  String get account_createPassword => 'Create a password';

  @override
  String get account_otherMethods => 'See other options';

  @override
  String get login_title => 'Login';

  @override
  String get login_google => 'Sign in with Google';

  @override
  String get login_apple => 'Sign in with Apple';

  @override
  String get login_email => 'Sign in with Email';

  @override
  String get login_button => 'Login';

  @override
  String get login_notMember => 'Not a member yet?';

  @override
  String get login_signup => 'Sign Up';

  @override
  String get login_saveId => 'Remember ID';

  @override
  String get login_findIdPassword => 'Find ID/Password';

  @override
  String get input_email => 'Email';

  @override
  String get input_email_hint => 'Enter your email';

  @override
  String get input_password => 'Password';

  @override
  String get input_password_hint => 'Enter your password';

  @override
  String get input_name => 'Name';

  @override
  String get input_name_hint => 'Enter your name';

  @override
  String get dialog_goSignup => 'Go to Sign Up';

  @override
  String get signup_title => 'Sign Up';

  @override
  String get signup_confirmEmail => 'Confirm your email';

  @override
  String get signup_button => 'Sign Up';

  @override
  String get signup_alreadyMember => 'Already have an account?';

  @override
  String get signup_completeTitle => 'Sign Up Complete';

  @override
  String get signup_completeMessage =>
      'Registration is complete!\nPlease log in to use the service.';

  @override
  String get terms_agreeAll => 'Agree to All';

  @override
  String get terms_requiredTerms => '[Required] Terms of Service';

  @override
  String get terms_requiredPrivacy => '[Required] Privacy Policy';

  @override
  String get terms_optionalMarketing => '[Optional] News and offers';

  @override
  String get terms_termsOfService => 'Terms of Service';

  @override
  String get terms_privacyPolicy => 'Privacy Policy';

  @override
  String get terms_marketing => 'Marketing Communications';

  @override
  String get terms_sectionTitle => 'Terms & Policies';

  @override
  String get forgot_title => 'Find Password';

  @override
  String get forgot_description =>
      'Enter the email you used to sign up.\nWe will send you a password reset code.';

  @override
  String get btn_sendCode => 'Send Code';

  @override
  String get forgot_codeTitle => 'Enter Code';

  @override
  String get forgot_codeDescription =>
      'A recovery code has been sent to you.\nPlease enter the code within 2 minutes.';

  @override
  String forgot_codeSentTo(String destination) {
    return 'Code sent to $destination.';
  }

  @override
  String forgot_timeRemaining(String time) {
    return '$time remaining to enter the code.';
  }

  @override
  String get btn_resendCode => 'Resend Code';

  @override
  String get forgot_newPasswordTitle => 'New Password';

  @override
  String get forgot_newPasswordDescription =>
      'Please enter a new password.\nYou cannot use a previously used password.';

  @override
  String get input_newPassword => 'New password';

  @override
  String get input_confirmPassword => 'Confirm Password';

  @override
  String get password_strength_weak => 'Weak';

  @override
  String get password_strength_medium => 'Medium';

  @override
  String get password_strength_strong => 'Strong';

  @override
  String get btn_resetComplete => 'Reset Complete';

  @override
  String get home_monthlyUnit => 'Monthly';

  @override
  String get home_weeklyUnit => 'Weekly';

  @override
  String get home_wciHealthStatus => 'WCI* Health Status';

  @override
  String home_updatedAgo(int minutes) {
    return 'Updated $minutes min ago';
  }

  @override
  String home_updatedHoursAgo(int hours) {
    return 'Updated ${hours}h ago';
  }

  @override
  String home_updatedOnDate(int month, int day) {
    return 'Updated on $month/$day';
  }

  @override
  String get home_noUpdateData => 'No data';

  @override
  String home_enterDataPrompt(String petName) {
    return 'Enter data for $petName';
  }

  @override
  String get home_checkStatus => 'to check the status.';

  @override
  String home_level(int level) {
    return 'Level $level';
  }

  @override
  String get home_weight => 'Weight';

  @override
  String get home_weightHint => 'Enter weight';

  @override
  String get home_food => 'Food';

  @override
  String get home_foodHint => 'Enter food intake';

  @override
  String get home_water => 'Water';

  @override
  String get home_waterHint => 'Enter water intake';

  @override
  String get home_recordsView => 'Past Records';

  @override
  String get home_recordsViewHint => 'Calendar and charts';

  @override
  String get home_todayHealthSignal => 'Today\'s';

  @override
  String get home_healthSignal => 'Health Signal';

  @override
  String home_monthFormat(int month) {
    return '$month';
  }

  @override
  String home_weekFormat(int week) {
    return 'Week $week';
  }

  @override
  String get wci_level1 =>
      'Your pet looks light and thin.\nCheck food intake and condition.';

  @override
  String get wci_level2 =>
      'Ribs aren\'t visible but easily felt.\nA tucked waist is visible from the side.';

  @override
  String get wci_level3 =>
      'Overall body shape is stable.\nMaintain current habits and observe lightly.';

  @override
  String get wci_level4 =>
      'Body looks overall round.\nCheck food and treat amounts.';

  @override
  String get wci_level5 =>
      'Overall heavy impression.\nAdjust diet and activity for health.';

  @override
  String get weight_title => 'Weight';

  @override
  String get weight_wciHealthStatus => 'WCI Health Status';

  @override
  String get weight_inputWeight => 'Enter Weight';

  @override
  String get weight_inputHint => 'e.g., 58.3';

  @override
  String get weight_formula => 'Formula';

  @override
  String get weight_formulaText =>
      'WCI(%) = (Current - Baseline) / Baseline x 100';

  @override
  String get weight_calculation => 'Calculation';

  @override
  String get weight_noData => 'No data available.';

  @override
  String get weight_level0Title => 'Level 0';

  @override
  String get weight_level0Desc => 'Please enter weight';

  @override
  String get weight_level1Title => 'Level 1 | Light';

  @override
  String get weight_level1Desc =>
      'Very light. Check food intake and condition.';

  @override
  String get weight_level2Title => 'Level 2 | Slightly Light';

  @override
  String get weight_level2Desc => 'Slim. Maintain current habits and observe.';

  @override
  String get weight_level3Title => 'Level 3 | Ideal';

  @override
  String get weight_level3Desc => 'Best weight balance range. Keep it up!';

  @override
  String get weight_level4Title => 'Level 4 | Slightly Heavy';

  @override
  String get weight_level4Desc => 'Looks a bit heavy. Check meal balance.';

  @override
  String get weight_level5Title => 'Level 5 | Heavy';

  @override
  String get weight_level5Desc =>
      'Significant weight gain. Diet and activity adjustment needed.';

  @override
  String get weight_unitGram => 'g';

  @override
  String get weight_breedRange => 'Breed Weight Range';

  @override
  String weight_breedRangeIdeal(double min, double max) {
    return 'Ideal: ${min}g - ${max}g';
  }

  @override
  String weight_breedRangeFull(double min, double max) {
    return 'Range: ${min}g - ${max}g';
  }

  @override
  String get weightDetail_title => 'Records';

  @override
  String get weightDetail_headerLine1 => 'Keep recording consistently';

  @override
  String weightDetail_headerLine2(String petName) {
    return '$petName\'s weight changes at a glance!';
  }

  @override
  String get weightDetail_subLine1 =>
      'Record now and manage your pet\'s health';

  @override
  String get weightDetail_subLine2 => 'conveniently.';

  @override
  String get weightDetail_toggleWeek => 'W';

  @override
  String get weightDetail_toggleMonth => 'M';

  @override
  String weightDetail_recordSummary(String petName, int days) {
    return '$petName\'s weight recorded for $days days';
  }

  @override
  String weightDetail_yearMonth(int year, int month) {
    return '$month $year';
  }

  @override
  String weightDetail_monthChartLabel(int month) {
    return 'M$month';
  }

  @override
  String schedule_dateDisplay(int month, int day, String weekday) {
    return '$month/$day ($weekday)';
  }

  @override
  String get weightDetail_noPet => 'No active pet. Please add a pet first.';

  @override
  String get weightDetail_noSchedule => 'No scheduled events';

  @override
  String get weightDetail_addScheduleHint =>
      'Tap the button below to add an event';

  @override
  String get weightDetail_monthSchedule => 'This Month\'s Schedule';

  @override
  String weightDetail_dateSchedule(int month, int day) {
    return 'Schedule for $month/$day';
  }

  @override
  String get weightDetail_noScheduleOnDate =>
      'No scheduled events for this date';

  @override
  String get weightDetail_noWeightRecord => 'No weight records this month';

  @override
  String weightDetail_monthWeightRecord(int month) {
    return '$month Weight Records';
  }

  @override
  String get btn_addRecord => 'Add Record';

  @override
  String get weightDetail_today => 'Today';

  @override
  String get profile_title => 'Profile';

  @override
  String get profile_myPets => 'My Pets';

  @override
  String get profile_addNewPet => 'Add New Pet';

  @override
  String get pet_delete => 'Delete Pet';

  @override
  String get pet_deleteConfirmTitle => 'Delete Pet';

  @override
  String get pet_deleteConfirmMessage =>
      'Are you sure you want to delete this pet? All associated data (weight, food, water records) will be permanently deleted.';

  @override
  String get pet_deleteConfirmButton => 'Delete';

  @override
  String get profile_socialAccounts => 'Linked Accounts';

  @override
  String get profile_link => 'Link';

  @override
  String get profile_linked => 'Connected';

  @override
  String get profile_notLinked => 'Not connected';

  @override
  String get profile_unlink => 'Unlink';

  @override
  String get profile_appSupport => 'App Support';

  @override
  String get profile_rateApp => 'Rate this app';

  @override
  String get profile_accountManagement => 'Account';

  @override
  String get profile_logout => 'Logout';

  @override
  String get profile_deleteAccount => 'Delete Account';

  @override
  String get profile_noSpecies => 'No species info';

  @override
  String get profile_noAge => 'No age info';

  @override
  String profile_ageFormat(int years, int months, int days) {
    return '${years}y ${months}m ${days}d';
  }

  @override
  String get dialog_unlinkTitle => 'Unlink Social Account';

  @override
  String dialog_unlinkContent(String provider) {
    return 'Unlink $provider account?';
  }

  @override
  String get dialog_logoutTitle => 'Logout';

  @override
  String get dialog_logoutContent => 'Are you sure you want to logout?';

  @override
  String get dialog_deleteAccountTitle => 'Delete Account';

  @override
  String get dialog_deleteAccountContent =>
      'All recorded data including weight, food, water, and health check records will be permanently deleted and cannot be recovered.';

  @override
  String get dialog_deleteAccountFinalTitle => 'Are you sure?';

  @override
  String get dialog_deleteAccountFinalContent =>
      'This action cannot be undone.';

  @override
  String get dialog_delete => 'Delete';

  @override
  String get pet_profile => 'Profile';

  @override
  String get pet_name_hint => 'Enter name';

  @override
  String get pet_gender_hint => 'Select gender';

  @override
  String get pet_weight_hint => 'Weight';

  @override
  String get pet_birthday_hint => 'Birthday';

  @override
  String get pet_adoptionDate_hint => 'Adoption Date';

  @override
  String get pet_species_hint => 'Species';

  @override
  String get pet_genderMale => 'Male';

  @override
  String get pet_genderFemale => 'Female';

  @override
  String get pet_genderUnknown => 'Unknown';

  @override
  String get error_googleLogin => 'Error during Google login.';

  @override
  String get error_appleLogin => 'Error during Apple login.';

  @override
  String get error_login => 'Error during login.';

  @override
  String get error_loginRetry => 'Login failed. Please try again.';

  @override
  String get error_sendCode => 'Error sending code.';

  @override
  String get error_invalidCode => 'The code is wrong or has expired';

  @override
  String get error_passwordChange => 'Error changing password.';

  @override
  String get error_unexpected => 'Unexpected error. Please try again.';

  @override
  String error_saveFailed(String error) {
    return 'Error saving: $error';
  }

  @override
  String get error_loadPet => 'Failed to load pet info.';

  @override
  String get error_deleteAccount =>
      'Failed to delete account. Please try again.';

  @override
  String get error_linkGoogle => 'Failed to link Google account.';

  @override
  String get error_linkApple => 'Failed to link Apple account.';

  @override
  String error_unlinkFailed(String provider) {
    return 'Failed to unlink $provider account.';
  }

  @override
  String get snackbar_codeResent => 'We sent the code again';

  @override
  String get snackbar_passwordChanged => 'Password changed';

  @override
  String get snackbar_saved => 'Saved.';

  @override
  String get snackbar_updated => 'Updated.';

  @override
  String get snackbar_registered => 'Registered.';

  @override
  String get snackbar_deleted => 'Deleted.';

  @override
  String get snackbar_googleLinked => 'Google account linked.';

  @override
  String get snackbar_appleLinked => 'Apple account linked.';

  @override
  String snackbar_unlinked(String provider) {
    return '$provider account unlinked.';
  }

  @override
  String get validation_enterEmail => 'Please enter your email.';

  @override
  String get validation_invalidEmail => 'Please enter a valid email.';

  @override
  String get validation_enterPassword => 'Please enter your password.';

  @override
  String get validation_passwordMin8 =>
      'Password must be at least 8 characters';

  @override
  String get validation_enterName => 'Please enter your name';

  @override
  String get validation_checkInput => 'Please check your input';

  @override
  String get validation_enterNewPassword => 'Please enter a new password.';

  @override
  String get validation_confirmPassword => 'Please confirm your password.';

  @override
  String get validation_passwordMismatch => 'Passwords do not match.';

  @override
  String get datetime_weekday_mon => 'Mon';

  @override
  String get datetime_weekday_tue => 'Tue';

  @override
  String get datetime_weekday_wed => 'Wed';

  @override
  String get datetime_weekday_thu => 'Thu';

  @override
  String get datetime_weekday_fri => 'Fri';

  @override
  String get datetime_weekday_sat => 'Sat';

  @override
  String get datetime_weekday_sun => 'Sun';

  @override
  String datetime_dateFormat(int year, int month, int day, String weekday) {
    return '$weekday, $month/$day/$year';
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
  String get profile_user => 'User';

  @override
  String get profile_userSuffix => '';

  @override
  String get profile_languageSettings => 'Language';

  @override
  String get profile_languageSelect => 'Select Language';

  @override
  String get profile_deviceDefault => 'Device Default';

  @override
  String get profile_deviceDefaultSubtitle => 'Follow system language';

  @override
  String get profile_zeroDay => '0d';

  @override
  String get bhi_title => 'Health Score';

  @override
  String get bhi_noDataTitle => 'No health data yet';

  @override
  String get bhi_noDataSubtitle => 'Please enter weight and food data';

  @override
  String get bhi_scoreComposition => 'Score Breakdown';

  @override
  String get bhi_healthScore => 'BHI Health Score';

  @override
  String get bhi_scoreMax => '/100';

  @override
  String get bhi_noData => 'No data';

  @override
  String get bhi_wciLevel => 'WCI Level';

  @override
  String get bhi_growthStage => 'Growth Stage';

  @override
  String bhi_stageNumber(int stage) {
    return 'Stage $stage';
  }

  @override
  String get bhi_accuracyHint =>
      'The longer you keep records, the more accurate your health score will be.';

  @override
  String bhi_baseDate(String date) {
    return 'Date: $date';
  }

  @override
  String get bhi_statusHealthy => 'Healthy';

  @override
  String get bhi_statusStable => 'Stable';

  @override
  String get bhi_statusCaution => 'Needs Attention';

  @override
  String get bhi_statusManagement => 'Needs Care';

  @override
  String get bhi_statusInsufficient => 'Insufficient Data';

  @override
  String get bhi_descHealthy =>
      'Weight, food, and water are all good.\nKeep up the current habits.';

  @override
  String get bhi_descStable => 'Overall okay, but\ncheck some items.';

  @override
  String get bhi_descCaution =>
      'Changes detected in some items.\nPlease check the data.';

  @override
  String get bhi_descManagement =>
      'Health indicators are on the low side.\nCheck food and water intake.';

  @override
  String get bhi_descInsufficient => 'Enter data to see the health score.';

  @override
  String get bhi_growthAdult => 'Adult';

  @override
  String get bhi_growthPostGrowth => 'Post Growth';

  @override
  String get bhi_growthRapidGrowth => 'Rapid Growth';

  @override
  String get food_title => 'Food';

  @override
  String get food_addTitle => 'Add Food';

  @override
  String get food_editTitle => 'Edit Food';

  @override
  String get food_nameLabel => 'Food Name';

  @override
  String get food_totalIntake => 'Total Intake (g)';

  @override
  String get food_targetAmount => 'Target Amount (g)';

  @override
  String get food_intakeCount => 'Intake Count';

  @override
  String get food_routine => 'Feeding Routine';

  @override
  String get food_addFood => 'Register food being eaten';

  @override
  String get food_dailyTarget => 'Daily Target';

  @override
  String food_recommendedRange(int min, int max) {
    return 'Recommended: $min~${max}g/day';
  }

  @override
  String get food_dailyCount => 'Daily Intake Count';

  @override
  String food_perMeal(int amount) {
    return 'Per meal: ${amount}g';
  }

  @override
  String food_timesCount(int count) {
    return '$count times';
  }

  @override
  String get pet_defaultName => 'Bird';

  @override
  String get wciIndex_title => 'What is WCI?';

  @override
  String get wciIndex_description =>
      'A health index that shows how changes in eating habits\naffect weight as a percentage.';

  @override
  String get wciIndex_calculationMethod => 'Calculation Method';

  @override
  String get wciIndex_levelCriteria => 'WCI 5-Level Criteria';

  @override
  String get chatbot_title => 'Chatbot';

  @override
  String get chatbot_clearHistory => 'Clear Chat History';

  @override
  String get chatbot_clearHistoryConfirm =>
      'All chat history will be deleted. Continue?';

  @override
  String get chatbot_historyCleared => 'Chat history has been cleared.';

  @override
  String get chatbot_welcomeTitle => 'Hello! I\'m Dr. Parrot!';

  @override
  String get chatbot_welcomeDescription =>
      'If you have any questions about parrots,\nfeel free to ask!';

  @override
  String get chatbot_preparingAnswer => 'Preparing an answer...';

  @override
  String get chatbot_aiError => 'AI response failed. Please try again later.';

  @override
  String get chatbot_inputHint => 'Enter your question';

  @override
  String get chatbot_suggestion1 => 'Initial vitamin intake';

  @override
  String get chatbot_suggestion2 => 'Molting care tips';

  @override
  String get chatbot_suggestion3 => 'Health checkup frequency';

  @override
  String get chatbot_suggestion4 => 'Weight recording tips';

  @override
  String chatbot_aiCallFailed(String error) {
    return 'AI call failed: $error';
  }

  @override
  String get water_title => 'Water';

  @override
  String get water_inputTitle => 'Water Intake';

  @override
  String get water_totalIntake => 'Total Intake (ml)';

  @override
  String get water_intakeCount => 'Intake Count';

  @override
  String get water_routine => 'Water Intake Routine';

  @override
  String get water_water => 'Water';

  @override
  String get water_dailyTarget => 'Daily Water Goal';

  @override
  String water_recommendedRange(String amount) {
    return 'Recommended: ${amount}ml/day';
  }

  @override
  String get water_dailyCount => 'Daily Intake Count';

  @override
  String water_perDrink(String amount) {
    return 'Per drink: ${amount}ml';
  }

  @override
  String water_timesCount(int count) {
    return '$count times';
  }

  @override
  String get water_tapToInput => 'Tap to enter';

  @override
  String get water_tapToEdit => 'Tap to edit';

  @override
  String get weight_bodyWeight => 'Body Weight*';

  @override
  String get weight_addStickerHint => 'Tap here to add a sticker.';

  @override
  String get weight_inputLabel => 'Enter Weight (g)';

  @override
  String get weight_recordSuccess => 'Today\'s weight has been recorded!';

  @override
  String get weight_bcs1 =>
      'Bones are easily felt and appears very thin from the side.\nPlease provide more nutrition.';

  @override
  String get weight_bcs2 =>
      'Ribs are easily felt with a thin silhouette.\nWeight is on the low side, consider increasing food.';

  @override
  String get weight_bcs3 =>
      'Ribs aren\'t visible but can be felt with slight touch.\nA tucked waist is visible from the side.';

  @override
  String get weight_bcs4 =>
      'Ribs can be felt but with a slight fat layer.\nSide profile looks rounder, weight has increased slightly.';

  @override
  String get weight_bcs5 =>
      'Ribs are hard to feel and side profile appears round.\nReduce food and increase activity.';

  @override
  String get validation_enterWeight => 'Please enter weight.';

  @override
  String get validation_enterValidNumber => 'Please enter a valid number.';

  @override
  String get validation_weightGreaterThanZero =>
      'Weight must be greater than 0.';

  @override
  String get error_noPetFound => 'No active pet found.';

  @override
  String datetime_lunar(int month, int day) {
    return 'Lunar $month/$day';
  }

  @override
  String get datetime_weekdayFull_sun => 'Sunday';

  @override
  String get datetime_weekdayFull_mon => 'Monday';

  @override
  String get datetime_weekdayFull_tue => 'Tuesday';

  @override
  String get datetime_weekdayFull_wed => 'Wednesday';

  @override
  String get datetime_weekdayFull_thu => 'Thursday';

  @override
  String get datetime_weekdayFull_fri => 'Friday';

  @override
  String get datetime_weekdayFull_sat => 'Saturday';

  @override
  String datetime_minutes(int minutes) {
    return '$minutes min';
  }

  @override
  String datetime_seconds(int seconds) {
    return '$seconds sec';
  }

  @override
  String get notification_title => 'Notifications';

  @override
  String get notification_markAllRead => 'Mark All Read';

  @override
  String get notification_empty => 'No notifications yet';

  @override
  String get notification_deleteError => 'Couldn\'t delete the notification';

  @override
  String get notification_emptyHint => 'You\'ll see new updates here';

  @override
  String get notification_loadFailed => 'Couldn\'t load notifications';

  @override
  String get notification_markReadFailed => 'Couldn\'t mark as read';

  @override
  String get notification_actionFailed =>
      'That didn\'t go through. Please try again';

  @override
  String get notification_today => 'Today';

  @override
  String get notification_yesterday => 'Yesterday';

  @override
  String get notification_earlier => 'Earlier';

  @override
  String notification_yesterdayAt(String time) {
    return 'Yesterday, $time';
  }

  @override
  String get notification_unread => 'Unread';

  @override
  String get notification_openUnread => 'Notifications, unread';

  @override
  String get notification_justNow => 'Just now';

  @override
  String notification_minutesAgo(int minutes) {
    return '${minutes}m ago';
  }

  @override
  String notification_hoursAgo(int hours) {
    return '${hours}h ago';
  }

  @override
  String get schedule_saveError => 'Error saving schedule.';

  @override
  String get schedule_deleted => 'Schedule deleted.';

  @override
  String get schedule_deleteError => 'Failed to delete schedule.';

  @override
  String schedule_reminderMinutes(int minutes) {
    return '$minutes min before';
  }

  @override
  String get btn_save => 'Save';

  @override
  String get btn_saveRecord => 'Save Record';

  @override
  String get error_network => 'Please check your network connection.';

  @override
  String get error_server =>
      'A temporary server issue occurred. Please try again later.';

  @override
  String get error_authRequired => 'Login is required.';

  @override
  String get error_conflict => 'This information is already registered.';

  @override
  String get error_invalidData => 'Please check your input again.';

  @override
  String get error_notFound => 'The requested information could not be found.';

  @override
  String get error_savePetFailed =>
      'Failed to save pet info. Please try again.';

  @override
  String get error_saveWeightFailed =>
      'Failed to save weight record. Please try again.';

  @override
  String get error_loginInvalidCredentials =>
      'Incorrect email or password. If you signed up with Apple or Google, sign in that way.';

  @override
  String get error_loginUserNotFound => 'No account found with this email.';

  @override
  String get error_signupEmailExists =>
      'This email is already registered. Please log in.';

  @override
  String get error_signupInvalidData =>
      'Please check your input. (Password must be 8+ characters)';

  @override
  String get error_forgotPasswordUserNotFound =>
      'No account found with this email.';

  @override
  String get error_tooManyRequests =>
      'Too many requests. Please try again later.';

  @override
  String get error_socialAccountConflict =>
      'This social account is already linked to another account.';

  @override
  String get snackbar_savedOffline =>
      'Saved offline. Will sync when connected.';

  @override
  String get coach_wciCard_title => 'Health Status';

  @override
  String get coach_wciCard_body =>
      'Check WCI health status here.\nIt gets more accurate with more data!';

  @override
  String get coach_weightCard_title => 'Weight Record';

  @override
  String get coach_weightCard_body =>
      'Record weight here!\nDaily tracking helps monitor health changes.';

  @override
  String get coach_foodCard_title => 'Food Record';

  @override
  String get coach_foodCard_body =>
      'Record food intake here.\nIt helps with accurate health analysis.';

  @override
  String get coach_healthSignalCard_title => 'Today\'s Health Signal';

  @override
  String get coach_healthSignalCard_body =>
      'Check AI-analyzed health signals here.';

  @override
  String get coach_waterCard_title => 'Water Record';

  @override
  String get coach_waterCard_body =>
      'Record water intake here.\nHydration is key to health management.';

  @override
  String get coach_recordsView_title => 'Past Records';

  @override
  String get coach_recordsView_body =>
      'View weight changes and daily records\nat a glance here.';

  @override
  String get coach_chatbotTab_title => 'Dr. Parrot';

  @override
  String get coach_chatbotTab_body =>
      'Have questions about parrots?\nAsk our AI Dr. Parrot!';

  @override
  String get coach_aiHealthCheck_title => 'AI Health Check';

  @override
  String get coach_aiHealthCheck_body =>
      'AI analyzes your bird\'s health from just one photo.\nTap to get started!';

  @override
  String get coach_insights_title => 'Weekly Insights';

  @override
  String get coach_insights_body =>
      'View AI-analyzed health insights here.\nThey get more accurate with more data.';

  @override
  String get coach_recordToggle_title => 'Period Toggle';

  @override
  String get coach_recordToggle_body =>
      'Tap Weekly/Monthly to view weight changes by period.';

  @override
  String get coach_recordChart_title => 'Weight Chart';

  @override
  String get coach_recordChart_body =>
      'See your weight trends at a glance in the chart.';

  @override
  String get coach_recordCalendar_title => 'Calendar';

  @override
  String get coach_recordCalendar_body =>
      'Select a date to view records for that day.';

  @override
  String get coach_recordAddBtn_title => 'Add Record';

  @override
  String get coach_recordAddBtn_body =>
      'Tap this button to add a daily record.';

  @override
  String get coach_recordSchedule_title => 'Schedule';

  @override
  String get coach_recordSchedule_body =>
      'View and manage schedules for the selected date.\nTrack vet visits, medications, and more.';

  @override
  String get coach_recordDailyRecord_title => 'Daily Record';

  @override
  String get coach_recordDailyRecord_body =>
      'Record daily status and notes.\nHelps identify health patterns over time.';

  @override
  String get coach_chatSuggestion_title => 'Suggestions';

  @override
  String get coach_chatSuggestion_body =>
      'Tap a topic to instantly ask the AI.';

  @override
  String get coach_chatInput_title => 'Ask a Question';

  @override
  String get coach_chatInput_body =>
      'Type your own question to ask the AI doctor.';

  @override
  String get coach_next => 'Next';

  @override
  String get coach_gotIt => 'Got it!';

  @override
  String get coach_skip => 'Skip';

  @override
  String get coach_foodToggle_title => 'Diet Type';

  @override
  String get coach_foodToggle_body =>
      'Switch between Serving and Eating to track both provided and consumed food.';

  @override
  String get coach_foodAdd_title => 'Add Food Entry';

  @override
  String get coach_foodAdd_body =>
      'Tap here to add a new food record with name, amount, and time.';

  @override
  String get coach_foodSave_title => 'Save Changes';

  @override
  String get coach_foodSave_body =>
      'Don\'t forget to save! Your records sync automatically when online.';

  @override
  String get coach_waterIcon_title => 'Track Water Intake';

  @override
  String get coach_waterIcon_body =>
      'Tap the water icon to increase intake. Long press to manually enter the amount.';

  @override
  String get coach_waterTarget_title => 'Daily Goal';

  @override
  String get coach_waterTarget_body =>
      'Your recommended daily water intake is shown here. Keep your bird hydrated!';

  @override
  String get coach_weightGauge_title => 'Weight Condition Index';

  @override
  String get coach_weightGauge_body =>
      'This gauge shows if your bird\'s weight is within the healthy range for their breed.';

  @override
  String get coach_weightInput_title => 'Enter Weight';

  @override
  String get coach_weightInput_body =>
      'Enter weight in grams. Tip: Weigh in the morning for consistency!';

  @override
  String get coach_weightTime_title => 'Record Time';

  @override
  String get coach_weightTime_body =>
      'Select when the weight was measured. You can record multiple entries per day.';

  @override
  String get coach_weightSave_title => 'Save Record';

  @override
  String get coach_weightSave_body =>
      'Tap to save. Your data helps track growth and detect health changes early.';

  @override
  String get coach_hcHistory_title => 'View History';

  @override
  String get coach_hcHistory_body =>
      'Access all your past health checks here. Track patterns over time.';

  @override
  String get coach_hcModes_title => 'Choose Check Type';

  @override
  String get coach_hcModes_body =>
      'Select Full Body for overall health, Part-Specific for targeted areas, or Droppings/Food for diet analysis.';

  @override
  String get coach_hcHistoryVet_title => 'Vet Summary';

  @override
  String get coach_hcHistoryVet_body =>
      'Get a comprehensive report formatted for veterinarians.';

  @override
  String get coach_hcHistoryShare_title => 'Share Report';

  @override
  String get coach_hcHistoryShare_body =>
      'Share your bird\'s health report via email or messaging apps.';

  @override
  String get coach_hcHistorySwipe_title => 'Swipe to Delete';

  @override
  String get coach_hcHistorySwipe_body =>
      'Swipe left on any history card to delete it. Be careful, this cannot be undone!';

  @override
  String get coach_hcResultConfidence_title => 'Confidence Score';

  @override
  String get coach_hcResultConfidence_body =>
      'This shows AI confidence in the analysis. Higher is better, but always consult a vet for concerns.';

  @override
  String get coach_hcResultFindings_title => 'Analysis Findings';

  @override
  String get coach_hcResultFindings_body =>
      'Detailed observations from the AI health check. Tap each card for more info.';

  @override
  String get coach_hcResultRecheck_title => 'Recheck Anytime';

  @override
  String get coach_hcResultRecheck_body =>
      'Not satisfied? You can take another photo and recheck immediately.';

  @override
  String get coach_bhiRing_title => 'Bird Health Index';

  @override
  String get coach_bhiRing_body =>
      'Your overall health score out of 100, calculated from weight, food, and water data.';

  @override
  String get coach_bhiBreakdown_title => 'Score Breakdown';

  @override
  String get coach_bhiBreakdown_body =>
      'See how weight (60pts), food (25pts), and water (15pts) contribute to the total score.';

  @override
  String get coach_profileAddPet_title => 'Add Another Pet';

  @override
  String get coach_profileAddPet_body =>
      'Managing multiple birds? Add them here and switch between profiles easily.';

  @override
  String get coach_profilePetCard_title => 'Select Active Pet';

  @override
  String get coach_profilePetCard_body =>
      'Tap any pet card to switch. The active pet\'s data will be shown throughout the app.';

  @override
  String get coach_petDetailImage_title => 'Add Pet Photo';

  @override
  String get coach_petDetailImage_body =>
      'Tap to upload a photo of your bird. It helps identify them at a glance!';

  @override
  String get coach_petDetailInfo_title => 'Basic Info';

  @override
  String get coach_petDetailInfo_body =>
      'Fill in gender, birthdate, and breed for more accurate health recommendations.';

  @override
  String get coach_petDetailSave_title => 'Save Profile';

  @override
  String get coach_petDetailSave_body =>
      'Don\'t forget to save your changes! They sync across all your devices.';

  @override
  String get weight_selectTime => 'Measurement Time';

  @override
  String get weight_timeNotRecorded => 'Time not recorded';

  @override
  String get weight_dailyAverage => 'Daily Avg';

  @override
  String weight_multipleRecords(int count) {
    return '$count measurements';
  }

  @override
  String get weight_addAnother => 'Add Another';

  @override
  String get weight_deleteRecord => 'Delete this record?';

  @override
  String get weight_deleteConfirm => 'Delete';

  @override
  String get weight_amPeriod => 'AM';

  @override
  String get weight_pmPeriod => 'PM';

  @override
  String get diet_serving => 'Served';

  @override
  String get diet_eating => 'Eaten';

  @override
  String get diet_addServing => 'Add Serving Record';

  @override
  String get diet_addEating => 'Add Eating Record';

  @override
  String get diet_addRecord => 'Add Record';

  @override
  String get diet_editRecord => 'Edit Record';

  @override
  String get diet_recentFoods => 'Recent foods';

  @override
  String get diet_totalServed => 'Total Served';

  @override
  String get diet_totalEaten => 'Total Eaten';

  @override
  String get diet_eatingRate => 'Eating Rate';

  @override
  String diet_eatingRateValue(int rate) {
    return '$rate%';
  }

  @override
  String get diet_selectTime => 'Serving/Eating Time';

  @override
  String diet_servingSummary(int count, String grams) {
    return 'Served ${count}x · ${grams}g';
  }

  @override
  String diet_eatingSummary(int count, String grams) {
    return 'Eaten ${count}x · ${grams}g';
  }

  @override
  String get diet_selectType => 'Record Type';

  @override
  String get diet_foodName => 'Food Name';

  @override
  String get diet_amount => 'Amount (g)';

  @override
  String get diet_memo => 'Memo (optional)';

  @override
  String get diet_noServingExists =>
      'No serving records found. Please add a serving record first.';

  @override
  String diet_eatingExceedsServing(String remaining) {
    return 'Eating amount cannot exceed served amount. (Remaining: ${remaining}g)';
  }

  @override
  String get faq_title => 'FAQ';

  @override
  String get faq_categoryGeneral => 'General';

  @override
  String get faq_categoryUsage => 'How to Use';

  @override
  String get faq_categoryAccount => 'Account';

  @override
  String get faq_categoryPet => 'Pet Management';

  @override
  String get faq_q1 => 'Is this app free?';

  @override
  String get faq_a1 =>
      'Yes — Perch Care is free to use. Questions to Dr. Parrot and photo checks are free too, with a monthly limit that resets on the 1st. You can see how many questions are left this month in the Dr. Parrot tab.';

  @override
  String get faq_q2 => 'How accurate is the AI health analysis?';

  @override
  String get faq_a2 =>
      'AI analysis is for reference only and does not replace professional diagnosis. If your pet has health concerns, please consult a veterinarian.';

  @override
  String get faq_q3 => 'Is my data stored safely?';

  @override
  String get faq_a3 =>
      'All data is encrypted and securely stored on our servers. Your data is restored when you log in on a new device.';

  @override
  String get faq_q4 => 'How do I record weight?';

  @override
  String get faq_a4 =>
      'In the Records tab, tap the weight card, select a date, and enter the weight in grams.';

  @override
  String get faq_q5 => 'How do I record food?';

  @override
  String get faq_a5 =>
      'Tap the food card in the Records tab to go to the recording page. Add items and save.';

  @override
  String get faq_q6 => 'What is BHI (Health Index)?';

  @override
  String get faq_a6 =>
      'BHI (Bird Health Index) is a score that combines weight, food, and water records to show your bird\'s overall health status.';

  @override
  String get faq_q7 => 'Can I edit or delete records?';

  @override
  String get faq_a7 =>
      'Yes, tap a food record to edit it. Swipe left on an item to delete it.';

  @override
  String get faq_q8 => 'How do I change the language?';

  @override
  String get faq_a8 =>
      'Go to Profile > Language Settings and choose between Korean, English, or Chinese.';

  @override
  String get faq_q9 => 'How do I link or unlink social accounts?';

  @override
  String get faq_a9 =>
      'Go to Profile > Social Account Linking to manage Google and Apple account connections.';

  @override
  String get faq_q10 => 'What happens to my data if I delete my account?';

  @override
  String get faq_a10 =>
      'All personal information and pet records are permanently deleted and cannot be recovered.';

  @override
  String get faq_q11 => 'How do I add or delete a pet?';

  @override
  String get faq_a11 =>
      'Go to Profile > My Pets. Use the (+) button to add and the (X) button to delete.';

  @override
  String get faq_q12 => 'Which species are supported?';

  @override
  String get faq_a12 =>
      'Currently parrots (budgies, cockatiels, etc.) are supported. Other bird species will be added in the future.';

  @override
  String get faq_q13 => 'Is Android or HarmonyOS supported?';

  @override
  String get faq_a13 =>
      'Currently only iOS is supported. Android and HarmonyOS versions are in development and will be released in the future.';

  @override
  String get faq_q17 => 'How do I use AI Vision Health Check?';

  @override
  String get faq_a17 =>
      'Tap the \'AI Health Check\' button in the Records tab, select an analysis type (full body/body part/droppings/food), then take a photo or choose from your album.';

  @override
  String get faq_q18 => 'Which body parts can be analyzed?';

  @override
  String get faq_a18 =>
      'You can analyze full body, eyes, beak, feathers, and feet individually. Droppings analysis and food safety checks are also available.';

  @override
  String get faq_q19 => 'Where can I view health check records?';

  @override
  String get faq_a19 =>
      'Tap the \'History\' button at the top of the AI Health Check screen to view your health check results.';

  @override
  String get faq_q20 => 'How do I use the AI Encyclopedia (chatbot)?';

  @override
  String get faq_a20 =>
      'Ask questions about your bird in the Dr. Parrot tab. It\'s the first screen you see when you open the app.';

  @override
  String get faq_q21 => 'Are chat records saved?';

  @override
  String get faq_a21 =>
      'Yes, chat records are securely stored on the server. You can view previous conversations even after logging out and back in.';

  @override
  String get faq_q22 => 'Where can I check breed-specific standard weight?';

  @override
  String get faq_a22 =>
      'Standard weight ranges for your breed are displayed on the weight chart. Set your pet\'s breed in the pet profile.';

  @override
  String get hc_title => 'AI Health Check';

  @override
  String get hc_photoSubtitle => 'Check health status with just one photo';

  @override
  String get hc_selectTarget => 'Please select an analysis target';

  @override
  String get hc_analyze => 'Analyze';

  @override
  String get hc_modeFullBody => 'Full Body';

  @override
  String get hc_modeFullBodyDesc =>
      'Analyze appearance by photographing the full body';

  @override
  String get hc_modePartSpecific => 'Part-Specific';

  @override
  String get hc_modePartSpecificDesc =>
      'Analyze specific parts such as eyes, beak, feathers, feet';

  @override
  String get hc_modeDroppings => 'Droppings Analysis';

  @override
  String get hc_modeDroppingsDesc =>
      'Check health status through droppings photos';

  @override
  String get hc_modeFood => 'Food Safety';

  @override
  String get hc_modeFoodDesc => 'Check if food is safe to feed through photos';

  @override
  String get hc_partEye => 'Eye';

  @override
  String get hc_partBeak => 'Beak';

  @override
  String get hc_partFeather => 'Feather';

  @override
  String get hc_partFoot => 'Foot';

  @override
  String get hc_imageSizeExceeded => 'Image size exceeds 10MB';

  @override
  String hc_imagePickError(String error) {
    return 'Error while selecting image: $error';
  }

  @override
  String get hc_takePhoto => 'Take Photo';

  @override
  String get hc_selectFromAlbum => 'Select from Album';

  @override
  String get hc_photoHint => 'Take a photo or\nselect from album';

  @override
  String get hc_registerPetFirst => 'Please register your pet first';

  @override
  String get hc_analysisError =>
      'An error occurred during analysis.\nPlease try again.';

  @override
  String get hc_cancelAnalysis => 'Cancel Analysis';

  @override
  String get hc_cancelAnalysisConfirm => 'Cancel the analysis?';

  @override
  String get hc_continueAnalysis => 'Continue';

  @override
  String get hc_analyzing => 'Analyzing...';

  @override
  String get hc_aiAnalyzing => 'AI is analyzing the image';

  @override
  String get hc_analysisErrorTitle => 'An error occurred during analysis';

  @override
  String get hc_retry => 'Retry';

  @override
  String get hc_goBack => 'Go Back';

  @override
  String get hc_resultTitle => 'Analysis Results';

  @override
  String get hc_analysisItems => 'Analysis Items';

  @override
  String get hc_recommendations => 'Recommendations';

  @override
  String get hc_overallStatus => 'Overall Status';

  @override
  String get hc_confidence => 'Confidence';

  @override
  String get hc_vetVisitRecommended => 'Veterinary visit recommended';

  @override
  String get hc_possibleCauses => 'Possible Causes';

  @override
  String get hc_possibleCausesPrefix => 'Possible causes: ';

  @override
  String get hc_nutritionBalance => 'Nutrition Balance';

  @override
  String get hc_goHome => 'Go Home';

  @override
  String get hc_recheckButton => 'Check Again';

  @override
  String hc_colorTexture(String color, String texture) {
    return 'Color: $color, Texture: $texture';
  }

  @override
  String get hc_severityNormal => 'Normal';

  @override
  String get hc_severityCaution => 'Caution';

  @override
  String get hc_severityWarning => 'Warning';

  @override
  String get hc_severityCritical => 'Critical';

  @override
  String get hc_severityUnknown => 'Check Required';

  @override
  String get hc_areaFeather => 'Feather Condition';

  @override
  String get hc_areaPosture => 'Posture/Balance';

  @override
  String get hc_areaEye => 'Eye Condition';

  @override
  String get hc_areaBeak => 'Beak Condition';

  @override
  String get hc_areaFoot => 'Feet/Claws';

  @override
  String get hc_areaBodyShape => 'Body Shape';

  @override
  String get hc_areaFeces => 'Feces';

  @override
  String get hc_areaUrates => 'Urates';

  @override
  String get hc_areaUrine => 'Urine';

  @override
  String get hc_areaInjuryDetected => 'Injury Detected';

  @override
  String get hc_aspectPlantarSurface => 'Plantar Surface';

  @override
  String get hc_aspectNailLength => 'Nail Length';

  @override
  String get hc_aspectSwelling => 'Swelling';

  @override
  String get hc_aspectSkinTexture => 'Skin Texture';

  @override
  String get hc_aspectGripStrength => 'Grip Strength';

  @override
  String get hc_aspectToeAlignment => 'Toe Alignment';

  @override
  String get hc_aspectBurns => 'Burns';

  @override
  String get hc_aspectLacerations => 'Lacerations';

  @override
  String get hc_aspectFractures => 'Fractures';

  @override
  String get hc_aspectBiteWounds => 'Bite Wounds';

  @override
  String get hc_aspectBandInjuries => 'Band Injuries';

  @override
  String get hc_aspectDischarge => 'Discharge';

  @override
  String get hc_aspectPupilResponse => 'Pupil Response';

  @override
  String get hc_aspectCornealClarity => 'Corneal Clarity';

  @override
  String get hc_aspectPeriorbitalArea => 'Periorbital Area';

  @override
  String get hc_aspectSymmetry => 'Symmetry';

  @override
  String get hc_aspectCornealScratches => 'Corneal Scratches';

  @override
  String get hc_aspectForeignBody => 'Foreign Body';

  @override
  String get hc_aspectColor => 'Color';

  @override
  String get hc_aspectTexture => 'Texture';

  @override
  String get hc_aspectOvergrowth => 'Overgrowth';

  @override
  String get hc_aspectCracks => 'Cracks';

  @override
  String get hc_aspectPeeling => 'Peeling';

  @override
  String get hc_aspectCereCondition => 'Cere Condition';

  @override
  String get hc_aspectAlignment => 'Alignment';

  @override
  String get hc_aspectDensity => 'Density';

  @override
  String get hc_aspectLuster => 'Luster';

  @override
  String get hc_aspectDiscoloration => 'Discoloration';

  @override
  String get hc_aspectDamagePatterns => 'Damage Patterns';

  @override
  String get hc_aspectPluckingSigns => 'Plucking Signs';

  @override
  String get hc_aspectPinFeathers => 'Pin Feathers';

  @override
  String get hc_aspectStressBars => 'Stress Bars';

  @override
  String get hc_aspectMoltingStatus => 'Molting Status';

  @override
  String get hc_firstAidTitle => 'Emergency First Aid';

  @override
  String get hc_notesHint => 'Describe any injuries or incidents (optional)';

  @override
  String get hc_notesHintFullBody =>
      'Describe overall health condition or any concerns (optional)';

  @override
  String get hc_notesHintDroppings =>
      'Describe color, shape, frequency of droppings, etc. (optional)';

  @override
  String get hc_notesHintFood =>
      'Describe food type, amount eaten, appetite changes, etc. (optional)';

  @override
  String get ai_petInfoPrefix => 'Name';

  @override
  String get ai_breedPrefix => 'Breed';

  @override
  String get ai_agePrefix => 'Age';

  @override
  String get ai_birthdayPrefix => 'Birthday';

  @override
  String get ai_genderMale => 'Male';

  @override
  String get ai_genderFemale => 'Female';

  @override
  String get ai_genderUnknown => 'Gender unknown';

  @override
  String get ai_petContextInstruction =>
      'Refer to the parrot information selected from multiple profiles.';

  @override
  String get ai_petContextAdvice =>
      'Provide customized advice based on the above parrot conditions, especially breed.';

  @override
  String ai_ageYears(int years) {
    return '$years years old';
  }

  @override
  String ai_ageMonths(int months) {
    return '$months months';
  }

  @override
  String get ai_ageLessThanMonth => 'Less than 1 month';

  @override
  String get hc_history => 'History';

  @override
  String get hc_historyTitle => 'Health Check History';

  @override
  String get hc_historyEmpty => 'No health check records yet';

  @override
  String get hc_historyEmptyDesc =>
      'Check your bird\'s health with AI Health Check';

  @override
  String get hc_savedSuccessfully => 'Results saved';

  @override
  String get hc_deleteConfirm => 'Delete this record?';

  @override
  String get hc_deleteSuccess => 'Record deleted';

  @override
  String get hc_dateToday => 'Today';

  @override
  String get hc_dateYesterday => 'Yesterday';

  @override
  String get hc_dateLast7Days => 'Last 7 days';

  @override
  String get hc_dateEarlier => 'Earlier';

  @override
  String get report_shareFailed => 'Failed to create share link.';

  @override
  String get report_shareHealth => 'Share Health Report';

  @override
  String get report_vetSummary => 'Vet Visit Summary';

  @override
  String get report_vetShareButton => 'Share Summary Link';

  @override
  String get home_healthSummaryTitle => 'Health Change Summary';

  @override
  String get home_healthSummaryWeightChange => 'Weight Change';

  @override
  String get home_healthSummaryAbnormal => 'Abnormal Findings (30d)';

  @override
  String get home_healthSummaryFoodConsistency => 'Feeding Consistency';

  @override
  String get home_healthSummaryWaterConsistency => 'Water Consistency';

  @override
  String get home_insightsTitle => 'Weekly Insights';

  @override
  String get home_insightsEmpty => 'No insights yet';

  @override
  String get home_insightsRecommendations => 'Recommendations';

  @override
  String get dailyRecord_title => 'Daily Record';

  @override
  String get dailyRecord_mood => 'Mood';

  @override
  String get dailyRecord_activity => 'Activity';

  @override
  String get dailyRecord_notes => 'Notes';

  @override
  String get dailyRecord_notesHint =>
      'Record anything notable about your bird today';

  @override
  String get dailyRecord_moodGreat => 'Great';

  @override
  String get dailyRecord_moodGood => 'Good';

  @override
  String get dailyRecord_moodNormal => 'Normal';

  @override
  String get dailyRecord_moodBad => 'Bad';

  @override
  String get dailyRecord_moodSick => 'Sick';

  @override
  String get dailyRecord_saved => 'Daily record saved';

  @override
  String get dailyRecord_deleted => 'Daily record deleted';

  @override
  String get dailyRecord_saveError => 'Failed to save daily record';

  @override
  String get dailyRecord_deleteError => 'Failed to delete daily record';

  @override
  String get weightDetail_monthDailyRecord => 'Daily Records This Month';

  @override
  String weightDetail_dateDailyRecord(int month, int day) {
    return 'Daily Record for $month/$day';
  }

  @override
  String get weightDetail_noDailyRecord => 'No daily records yet';

  @override
  String get weightDetail_noDailyRecordOnDate =>
      'No daily records for this date';

  @override
  String get weightDetail_addDailyRecordHint =>
      'Tap the button below to add a record';

  @override
  String get btn_addSchedule => 'Add Schedule';

  @override
  String get btn_addDailyRecord => 'Add Daily Record';

  @override
  String get profileSetup_title => 'Profile Setup';

  @override
  String get profileSetup_emailNone => 'No email registered';

  @override
  String get profileSetup_complete => 'Complete';

  @override
  String get profileSetup_saveError => 'Error saving profile.';

  @override
  String get timePicker_title => 'Select Time';

  @override
  String get timePicker_confirm => 'Confirm';

  @override
  String get datetime_am => 'AM';

  @override
  String get datetime_pm => 'PM';

  @override
  String datetime_yearMonth(int year, int month) {
    return '$month/$year';
  }

  @override
  String get schedule_noPetInfo => 'Pet information is not available.';

  @override
  String get schedule_noTitle => 'Untitled';

  @override
  String get schedule_endTimeAfterStart => 'End time must be after start time.';

  @override
  String get schedule_titleHint => 'Title';

  @override
  String get bottomNav_angbaksa => 'Dr. Parrot';

  @override
  String get bottomNav_records => 'Records';

  @override
  String get bottomNav_profile => 'Profile';

  @override
  String get hc_analysisTimeout =>
      'The analysis is taking too long. Please check your connection and try again.';

  @override
  String get quota_limitReachedTitle => 'Limit Reached';

  @override
  String get quota_limitReachedMessage =>
      'You\'ve reached this month\'s usage limit. It resets next month.';

  @override
  String get common_defaultPetName => 'Buddy';

  @override
  String profile_ageYears(int years) {
    return '${years}y';
  }

  @override
  String profile_ageMonths(int months) {
    return '${months}m';
  }

  @override
  String profile_ageDays(int days) {
    return '${days}d';
  }

  @override
  String get a11y_goBack => 'Go back';

  @override
  String get a11y_close => 'Close';

  @override
  String get a11y_dismissKeyboard => 'Dismiss keyboard';

  @override
  String get a11y_previousMonth => 'Previous month';

  @override
  String get a11y_nextMonth => 'Next month';

  @override
  String get a11y_selectDate => 'Select date';

  @override
  String get a11y_selectColor => 'Select color';

  @override
  String get a11y_sendMessage => 'Send message';

  @override
  String get a11y_editFoodRecord => 'Edit food record';

  @override
  String get a11y_deleteFoodRecord => 'Delete food record';

  @override
  String get a11y_editDailyRecord => 'Edit daily record';

  @override
  String get a11y_editProfilePhoto => 'Edit profile photo';

  @override
  String get a11y_editPetProfilePhoto => 'Edit pet profile photo';

  @override
  String get a11y_toggleInputSheet => 'Expand or collapse input sheet';

  @override
  String get a11y_selectPet => 'Select pet';

  @override
  String get a11y_wciHealthStatus => 'WCI health status';

  @override
  String get a11y_selectLanguage => 'Select language';

  @override
  String get a11y_editProfile => 'Edit profile';

  @override
  String get a11y_editPetProfile => 'Edit pet profile';

  @override
  String get a11y_removeSelectedImage => 'Remove selected image';

  @override
  String get a11y_addBird => 'Add a bird';

  @override
  String get a11y_recordedToday => 'Recorded today';

  @override
  String get notificationSettings_title => 'Notifications';

  @override
  String get notificationSettings_recordReminder => 'Record reminder';

  @override
  String get notificationSettings_recordReminderHint =>
      'A daily nudge so you don\'t forget';

  @override
  String get notificationSettings_reminderTime => 'Reminder time';

  @override
  String notificationSettings_everyDayAt(String time) {
    return 'Every day at $time';
  }

  @override
  String get notificationSettings_friendNews => 'Friend updates';

  @override
  String get notificationSettings_friendNewsHint =>
      'Pokes, cheers and friend requests';

  @override
  String get notificationSettings_togetherStreak => 'Shared streaks';

  @override
  String get notificationSettings_answerArrived => 'Answers from Parrot Doctor';

  @override
  String get notificationSettings_weeklySummary => 'Weekly summary';

  @override
  String get notificationSettings_weeklySummaryHint =>
      'A recap of the week\'s records';

  @override
  String get notificationSettings_marketing => 'News and offers';

  @override
  String get notificationSettings_loadFailed =>
      'Couldn\'t load your notification settings';

  @override
  String get notificationSettings_saveFailed =>
      'Couldn\'t save the change. Please try again';

  @override
  String get notificationPermission_deniedTitle =>
      'Notifications are off on this phone';

  @override
  String get notificationPermission_deniedBody =>
      'Turn them on in your phone\'s settings to receive them';

  @override
  String get notificationPermission_openSettings => 'Open phone settings';

  @override
  String get notificationPermission_notAskedTitle =>
      'Notifications aren\'t on yet';

  @override
  String get notificationPermission_notAskedBody =>
      'Allow notifications and we\'ll remind you on time';

  @override
  String get notificationPermission_allow => 'Turn on notifications';

  @override
  String get reminderSheet_title => 'When should we remind you?';

  @override
  String get reminderSheet_message =>
      'Record for just a minute at the same time each day';

  @override
  String get reminderSheet_morning => '9 AM';

  @override
  String get reminderSheet_evening => '8 PM';

  @override
  String get reminderSheet_custom => 'Pick a time';

  @override
  String reminderSheet_saved(String time) {
    return 'We\'ll remind you every day at $time';
  }

  @override
  String get birdRegister_add => 'Add a bird';

  @override
  String get birdRegister_first => 'Register your first bird';

  @override
  String birdRegister_progress(int step) {
    return 'Step $step of 4';
  }

  @override
  String get birdRegister_nameTitle => 'What\'s your bird\'s name?';

  @override
  String get birdRegister_nameLabel => 'Name';

  @override
  String birdRegister_speciesTitle(String name) {
    return 'What kind of parrot is $name?';
  }

  @override
  String get birdRegister_speciesSearch => 'Search by species';

  @override
  String get birdRegister_speciesUnknown => 'I\'m not sure';

  @override
  String birdRegister_speciesCustom(String name) {
    return 'Use “$name”';
  }

  @override
  String birdRegister_speciesExhibition(String name) {
    return '$name (exhibition)';
  }

  @override
  String get birdRegister_speciesLoadError => 'Couldn\'t load the species list';

  @override
  String birdRegister_birthTitle(String name) {
    return 'When was $name born?';
  }

  @override
  String get birdRegister_birthLabel => 'Birthday';

  @override
  String get birdRegister_birthHint => 'Choose the month';

  @override
  String get birdRegister_birthHelp => 'It\'s okay if you don\'t know the day';

  @override
  String get birdRegister_birthUnsure => 'I don\'t know exactly';

  @override
  String get birdRegister_birthEnter => 'Enter a birthday instead';

  @override
  String get birdRegister_dayUnknown => 'Unknown';

  @override
  String get birdRegister_adoptionLabel =>
      'Day they joined your family (optional)';

  @override
  String get birdRegister_adoptionTitle => 'Day they joined your family';

  @override
  String get birdRegister_adoptionNone => 'Not set';

  @override
  String birdRegister_adoptionConflict(String date) {
    return 'The day they joined your family ($date) is before they were born. Please change one of them.';
  }

  @override
  String get birdRegister_roughTitle => 'About how old is your bird?';

  @override
  String get birdRegister_roughUnderOne => 'Under 1 year';

  @override
  String get birdRegister_roughOneToThree => '1–3 years';

  @override
  String get birdRegister_roughThreeOrMore => '3 years or older';

  @override
  String birdRegister_genderTitle(String name) {
    return 'Do you know $name\'s sex?';
  }

  @override
  String get birdRegister_next => 'Next';

  @override
  String get birdRegister_skip => 'Skip';

  @override
  String birdRegister_doneTitle(String name) {
    return '$name is registered';
  }

  @override
  String birdRegister_doneMessage(String name) {
    return 'Record the first weight to see $name appear';
  }

  @override
  String get birdRegister_firstWeight => 'Record first weight';

  @override
  String get birdRegister_later => 'Later';

  @override
  String get records_title => 'Records';

  @override
  String get records_recordWeight => 'Record weight';

  @override
  String get records_recordFood => 'Record food';

  @override
  String get records_writeMemo => 'Leave a note';

  @override
  String records_recordNextBird(String name) {
    return 'Record $name too';
  }

  @override
  String records_doneToday(String name) {
    return '$name is done for today';
  }

  @override
  String records_weightToday(String weight) {
    return 'Today $weight g';
  }

  @override
  String records_weightLast(String weight, String date) {
    return 'Last record $weight g · $date';
  }

  @override
  String get records_weightNone => 'No weight recorded yet';

  @override
  String get records_sameAsYesterday => 'Same as yesterday';

  @override
  String records_lessThanYesterday(String diff) {
    return '$diff g less than yesterday';
  }

  @override
  String records_moreThanYesterday(String diff) {
    return '$diff g more than yesterday';
  }

  @override
  String get records_sameAsLast => 'Same as the last record';

  @override
  String records_lessThanLast(String diff) {
    return '$diff g less than the last record';
  }

  @override
  String records_moreThanLast(String diff) {
    return '$diff g more than the last record';
  }

  @override
  String get records_noBird => 'Add a bird to start recording';

  @override
  String get health_stable => 'Similar to usual';

  @override
  String get health_changed => 'Different from usual';

  @override
  String get health_reweigh => 'Weigh once more?';

  @override
  String get health_notDiagnosis =>
      'Based on your records. This is not a diagnosis.';

  @override
  String get health_trackingOnly =>
      'Still growing, so only the weight trend is shown';

  @override
  String health_needRecords(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more records',
      one: '1 more record',
    );
    return '$_temp0 to compare with usual';
  }

  @override
  String bodyShape_step(int number, String name) {
    return 'Body shape $number of 5 · $name';
  }

  @override
  String bodyShape_row(int number, String name) {
    return '$number · $name';
  }

  @override
  String get bodyShape_thin => 'Thin';

  @override
  String get bodyShape_slightlyLight => 'A little light';

  @override
  String get bodyShape_justRight => 'Just right';

  @override
  String get bodyShape_slightlyPlump => 'A little plump';

  @override
  String get bodyShape_overweight => 'Overweight';

  @override
  String bodyShape_below(String grams) {
    return 'Under $grams g';
  }

  @override
  String bodyShape_range(String low, String high) {
    return '$low–$high g';
  }

  @override
  String bodyShape_above(String grams) {
    return 'Over $grams g';
  }

  @override
  String get bodyShape_trend => 'Weight trend';

  @override
  String get bodyShape_howTo => 'See the steps and how it works';

  @override
  String bodyShape_similar(String weight) {
    return 'Recent weight of $weight g is close to the just-right range';
  }

  @override
  String bodyShape_lighter(String weight, int percent) {
    return 'Recent weight of $weight g is $percent% below the just-right range';
  }

  @override
  String bodyShape_heavier(String weight, int percent) {
    return 'Recent weight of $weight g is $percent% above the just-right range';
  }

  @override
  String bodyShape_edge(String weight) {
    return 'Recent weight of $weight g is near the edge of the just-right range';
  }

  @override
  String get bodyShape_method =>
      'How it works: we compare recent weight with the reference range for adults of the same breed. Sex and natural build are not taken into account.';

  @override
  String bodyShape_median(int count) {
    return 'Recent weight is the middle value of the last $count days you weighed. One heavy or mistyped weight rarely moves the step, and near a boundary it only changes once the weight is clearly past it.';
  }

  @override
  String bodyShape_fewWeights(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'This is based on $count days of weighing',
      one: 'This is based on 1 day of weighing',
    );
    return '$_temp0, so it may change as you add more.';
  }

  @override
  String get bodyShape_growing =>
      'Still growing, so we show the weight trend instead of a body shape step';

  @override
  String get bodyShape_noReference =>
      'There is no reference weight for this breed, so we only show the weight trend';

  @override
  String get bodyShape_underReview =>
      'We\'re checking the weight standard for this breed. For now we only show the weight trend';

  @override
  String get bodyShape_ageUnknown =>
      'Add a birthday or rough age to see body shape too';

  @override
  String get bodyShape_noRecentWeight =>
      'No recent weight. Weigh again to see body shape';

  @override
  String get bodyShape_firstWeight =>
      'Record the first weight to see body shape';

  @override
  String get angbaksa_pastChats => 'Past chats';

  @override
  String get angbaksa_photo => 'Check with a photo';

  @override
  String get angbaksa_detach => 'Remove attachment';

  @override
  String angbaksa_aboutDay(String date) {
    return 'About $date';
  }

  @override
  String get angbaksa_photoDeleted => 'This photo result was deleted';

  @override
  String get angbaksa_photoCannotAttach =>
      'This result can\'t be attached. Describe what you want to know instead';

  @override
  String get angbaksa_photoGone =>
      'The attached photo result is gone, so your question wasn\'t sent. You can send it without the photo';

  @override
  String angbaksa_recordsDay(String date) {
    return 'Also looked at $date';
  }

  @override
  String angbaksa_recordsDayNone(String date) {
    return 'No records on $date';
  }

  @override
  String angbaksa_judgmentOwner(String lines) {
    return 'What you told us: $lines';
  }

  @override
  String angbaksa_judgmentPhoto(String lines) {
    return 'Seen in the photo: $lines';
  }

  @override
  String angbaksa_judgmentRecords(String lines) {
    return 'Seen in the records: $lines';
  }

  @override
  String get angbaksa_nearbyHospital => 'Bird vets nearby';

  @override
  String get angbaksa_photoWhich => 'Which bird is in the photo?';

  @override
  String get angbaksa_twoBirdsMax =>
      'You can ask about up to two birds at once';

  @override
  String angbaksa_notWeighed(String name) {
    return '$name: no weight recorded today yet. Shall we record it together?';
  }

  @override
  String angbaksa_firstWeight(String name) {
    return '$name: no weight records yet. Shall we take the first one?';
  }

  @override
  String angbaksa_lastWeightDiffers(String name) {
    return '$name: the latest weight is different from usual. Shall we weigh today too?';
  }

  @override
  String angbaksa_lastRecordsDiffer(String name) {
    return '$name: recent records are different from usual. Shall we weigh today too?';
  }

  @override
  String angbaksa_noEnergyWeigh(String name) {
    return '$name: you recently recorded low energy. Shall we weigh today too?';
  }

  @override
  String angbaksa_noEnergyAsk(String name) {
    return '$name: you recently recorded low energy. Shall we take a look together?';
  }

  @override
  String angbaksa_reweigh(String name, String weight) {
    return '$name: today\'s weight, $weight g, is different from usual. Weigh once more?';
  }

  @override
  String angbaksa_weightLess(String name, int days, String grams) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$name: weight is different from usual, down $grams g in $_temp0. Shall we take a look together?';
  }

  @override
  String angbaksa_weightMore(String name, int days, String grams) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$name: weight is different from usual, up $grams g in $_temp0. Shall we take a look together?';
  }

  @override
  String angbaksa_weightDiffers(String name) {
    return '$name: weight is different from usual. Shall we take a look together?';
  }

  @override
  String angbaksa_recordsDiffer(String name) {
    return '$name: recent records are different from usual. Shall we take a look together?';
  }

  @override
  String angbaksa_weighedToday(String name, String weight) {
    return '$name: $weight g today.';
  }

  @override
  String angbaksa_bothWeighed(String names) {
    return '$names: both weighed today.';
  }

  @override
  String angbaksa_shelterWeighed(String time, String name, String weight) {
    return 'Lopi Shelter weighed $name at $time: $weight g. Shall we record food too?';
  }

  @override
  String get angbaksa_continueRecord => 'Continue recording';

  @override
  String get angbaksa_goRecord => 'Go to record';

  @override
  String get angbaksa_weighAgain => 'Weigh again';

  @override
  String get angbaksa_viewRecords => 'See records';

  @override
  String get angbaksa_lookTogether => 'Look together';

  @override
  String get angbaksa_lookQuestion =>
      'Please look at how recent records differ from usual';

  @override
  String get angbaksa_quickTitle => 'Common questions';

  @override
  String get angbaksa_quickPlucking => 'Plucking feathers';

  @override
  String get angbaksa_quickDroppings => 'Droppings look odd';

  @override
  String get angbaksa_quickNoEnergy => 'Low energy';

  @override
  String get angbaksa_quickWeightNormal => 'Is this weight normal?';

  @override
  String get angbaksa_quickWeightLess => 'Weight went down';

  @override
  String get angbaksa_quickWeightMore => 'Weight went up';

  @override
  String get angbaksa_quickRecordsDiffer =>
      'Recent records are different from usual';

  @override
  String get angbaksa_quickGrowing => 'How does weight change at this age?';

  @override
  String get angbaksa_quickHowToWeigh => 'When and how should I weigh?';

  @override
  String angbaksa_remaining(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count questions',
      one: '1 question',
    );
    return '$_temp0 left this month';
  }

  @override
  String angbaksa_limitTitle(int count) {
    return 'You have used all $count questions this month';
  }

  @override
  String get angbaksa_findHospital => 'Find a bird clinic nearby';

  @override
  String angbaksa_inputHint(String name) {
    return 'Ask anything about $name';
  }

  @override
  String get angbaksa_inputHintNoBird => 'Ask anything';

  @override
  String angbaksa_talkingAbout(String names) {
    return 'Talking about $names';
  }

  @override
  String get angbaksa_followUpHint => 'Add a symptom or ask a question';

  @override
  String get angbaksa_visitSummary => 'Summary for the vet';

  @override
  String get angbaksa_visitSummaryWhich => 'Which bird\'s summary?';

  @override
  String get angbaksa_birdDeleted => 'Deleted bird';

  @override
  String angbaksa_recordsTitle(String name, int days) {
    return '$name · last $days days';
  }

  @override
  String get angbaksa_recordsNone => 'No records to use';

  @override
  String angbaksa_recordsWeight(String grams) {
    return 'Weight ${grams}g';
  }

  @override
  String angbaksa_recordsMeals(int count) {
    return 'Food ${count}d';
  }

  @override
  String angbaksa_recordsNotes(int count) {
    return 'Energy and memos ${count}d';
  }

  @override
  String angbaksa_recordsPhotos(int count) {
    return 'Photo checks $count';
  }

  @override
  String get angbaksa_recordsFew => 'More records are needed to compare';

  @override
  String get angbaksa_recordsSame => 'Used the same records as before';

  @override
  String get angbaksa_fromRecords => 'What the records show';

  @override
  String get angbaksa_care => 'Care tips';

  @override
  String get angbaksa_seeVet => 'When to see a vet';

  @override
  String get angbaksa_more => 'Show more';

  @override
  String get angbaksa_answerNote =>
      'Answers use your records and general care information. They are not a diagnosis';

  @override
  String get angbaksa_notAnswered =>
      'No answer this time. This question was not counted';

  @override
  String get angbaksa_noResponse =>
      'The answer has not arrived. Open this chat again in a moment';

  @override
  String get angbaksa_lateTitle => 'This is taking longer than usual';

  @override
  String get angbaksa_lateBody =>
      'The answer will appear here. If you leave, it is still saved in this chat. If your connection dropped, try sending again.';

  @override
  String get angbaksa_offlineBody =>
      'Cannot check for the answer without a connection. Checking continues once you are back online.';

  @override
  String get angbaksa_failedTitle => 'No answer this time';

  @override
  String get angbaksa_failedBody =>
      'This question was not counted. Please try sending it again shortly.';

  @override
  String get angbaksa_resend => 'Send again';

  @override
  String get angbaksa_urgentTitle => 'Do not wait if it is urgent';

  @override
  String get angbaksa_urgentBody =>
      'Contact a vet who treats birds right away.';

  @override
  String get angbaksa_arrived => 'The answer has arrived';

  @override
  String get angbaksa_notFound => 'This chat was deleted or cannot be found';

  @override
  String get angbaksa_loadFailed => 'Could not load the chat';

  @override
  String get angbaksa_delete => 'Delete chat';

  @override
  String get angbaksa_deleteTitle => 'Delete this chat?';

  @override
  String get angbaksa_deleteBody =>
      'This cannot be undone. Your bird\'s records stay';

  @override
  String get angbaksa_deleteFailed =>
      'Could not delete the chat. Please try again';

  @override
  String get angbaksa_pastEmpty => 'No chats yet';

  @override
  String get angbaksa_pastEmptyHint =>
      'When you ask Dr. Parrot something, you can find it here again';

  @override
  String get angbaksa_pastAsk => 'Ask a question';

  @override
  String get angbaksa_pastLoadFailed => 'Could not load your past chats';

  @override
  String get angbaksa_pastLoadFailedHint =>
      'Check your internet connection and try again';

  @override
  String get angbaksa_untitled => 'Untitled chat';

  @override
  String get angbaksa_earlier => 'Show earlier messages';

  @override
  String get angbaksa_oldChat =>
      'This chat is from an earlier version of the app. Please use its answers as reference only. Asking more starts a new chat, and Dr. Parrot will not see this one';

  @override
  String get angbaksa_askInNewChat => 'Ask more';

  @override
  String get angbaksa_switchFailed =>
      'Couldn\'t switch birds. Please try again';

  @override
  String weightSheet_title(String name) {
    return '$name\'s weight';
  }

  @override
  String weightSheet_centerToday(String weight) {
    return 'Center = today $weight g';
  }

  @override
  String weightSheet_centerYesterday(String weight) {
    return 'Center = yesterday $weight g';
  }

  @override
  String weightSheet_centerLast(String weight) {
    return 'Center = last record $weight g';
  }

  @override
  String get weightSheet_first => 'This is the first record';

  @override
  String weightSheet_changeTime(String time) {
    return '$time · Change time';
  }

  @override
  String get weightSheet_chooseTime => 'Choose time';

  @override
  String get weightSheet_futureTime =>
      'You can\'t choose a time later than now';

  @override
  String get a11y_weightDial => 'Weight dial';

  @override
  String get a11y_typeWeight => 'Type the weight';

  @override
  String foodSheet_title(String name) {
    return '$name\'s food';
  }

  @override
  String get foodSheet_addFood => 'Add food';

  @override
  String get foodSheet_empty =>
      'Add the food your bird eats, then just pick the grams next time';

  @override
  String foodSheet_today(String grams, String food) {
    return 'Today $grams g · $food';
  }

  @override
  String foodSheet_yesterday(String grams, String food) {
    return 'Yesterday $grams g · $food';
  }

  @override
  String foodSheet_last(String date, String grams, String food) {
    return '$date $grams g · $food';
  }

  @override
  String foodSheet_first(String food) {
    return 'First record of $food';
  }

  @override
  String get memoSheet_title => 'Today\'s note';

  @override
  String get memoSheet_mood => 'Energy today';

  @override
  String get memoSheet_notes => 'Note';

  @override
  String get memoSheet_hint => 'Write down anything you noticed today';

  @override
  String get memoSheet_askAngbaksa =>
      'If low-energy days continue, ask Dr. Parrot';

  @override
  String get mood_great => 'Lively';

  @override
  String get mood_good => 'Good';

  @override
  String get mood_normal => 'Normal';

  @override
  String get mood_bad => 'Low';

  @override
  String get mood_sick => 'None';

  @override
  String mood_ofDay(String mood) {
    return 'Energy: $mood';
  }

  @override
  String get foodForm_manualTitle => 'Enter manually';

  @override
  String get foodForm_name => 'Food name';

  @override
  String get foodForm_nameHint => 'e.g. Small pellets';

  @override
  String get foodForm_nameRequired => 'Enter the food name';

  @override
  String get foodForm_kind => 'Food type';

  @override
  String get foodForm_kindPellet => 'Pellets';

  @override
  String get foodForm_kindSeed => 'Seeds';

  @override
  String get foodForm_kindFormula => 'Hand-feeding formula';

  @override
  String get foodForm_kindTreat => 'Treats';

  @override
  String get foodForm_nutrients => 'Guaranteed analysis';

  @override
  String get foodForm_nutrientsOptional =>
      'Leave blank anything you don\'t know';

  @override
  String get foodForm_columnNutrient => 'Nutrient';

  @override
  String get foodForm_columnLabel => 'On the label';

  @override
  String get foodForm_columnPerGram => 'Per 1 g';

  @override
  String get foodForm_protein => 'Crude protein';

  @override
  String get foodForm_fat => 'Crude fat';

  @override
  String get foodForm_fiber => 'Crude fiber';

  @override
  String get foodForm_ash => 'Crude ash';

  @override
  String get foodForm_calcium => 'Calcium';

  @override
  String get foodForm_phosphorus => 'Phosphorus';

  @override
  String get foodForm_moisture => 'Moisture';

  @override
  String get foodForm_energy => 'Energy';

  @override
  String foodForm_atLeast(String amount) {
    return '$amount min';
  }

  @override
  String foodForm_atMost(String amount) {
    return '$amount max';
  }

  @override
  String foodForm_example(String amount) {
    return 'e.g. $amount';
  }

  @override
  String foodForm_percentTooBig(String nutrient) {
    return '$nutrient: can\'t be more than 100%';
  }

  @override
  String get foodForm_energyTooBig =>
      'Energy is per 1 g. If the label says kcal/kg, divide by 1000';

  @override
  String get foodForm_saved => 'Food added';

  @override
  String get foodForm_saveFailed => 'Couldn\'t add the food. Please try again';

  @override
  String get foodForm_boundMin => 'min';

  @override
  String get foodForm_boundMax => 'max';

  @override
  String get foodForm_boundNone => 'none';

  @override
  String get foodForm_changeBound => 'Change min or max';

  @override
  String get foodLabel_heading =>
      'Take a photo of the label\non the back of the bag';

  @override
  String get foodLabel_exampleTitle => 'Guaranteed Analysis';

  @override
  String get foodLabel_exampleNote =>
      'The table titled \"Guaranteed Analysis\"';

  @override
  String get foodLabel_aiNote => 'AI reads it and saves the nutrition per 1 g';

  @override
  String foodLabel_remaining(int limit, int count) {
    return '$count of $limit left today';
  }

  @override
  String get foodLabel_take => 'Take a photo of the label';

  @override
  String get foodLabel_frameGuide => 'Fill the photo with the text';

  @override
  String get foodLabel_badge => 'Fit the label inside the frame';

  @override
  String get foodLabel_runningTitle => 'Reading the label';

  @override
  String get foodLabel_runningHeading => 'Reading the label';

  @override
  String get foodLabel_runningBody => 'Sorting out the nutrients';

  @override
  String get foodLabel_confirmTitle => 'Check the label';

  @override
  String get foodLabel_readValues => 'Values read from the label';

  @override
  String get foodLabel_someMissing =>
      'Nutrients that were unreadable or not printed are left blank';

  @override
  String get foodLabel_notRead => 'Not read';

  @override
  String get foodLabel_canEdit => 'Tap a value to correct it';

  @override
  String get foodLabel_compare =>
      'AI read these values. Please compare them with the bag';

  @override
  String get foodLabel_unreadableTitle => 'The label text is hard to see';

  @override
  String get foodLabel_unreadableBody =>
      'Take it in a bright place and fill the photo with the text';

  @override
  String foodLabel_limitTitle(int count) {
    return 'You have used all $count\nlabel readings today';
  }

  @override
  String get foodLabel_failuresTitle => 'No more label readings today';

  @override
  String get foodLabel_failuresBody =>
      'Too many photos could not be read. You can try again tomorrow.\nUntil then, you can enter the values manually';

  @override
  String get foodLabel_limitBody =>
      'You can take another photo tomorrow.\nUntil then, you can enter the values manually';

  @override
  String get foodLabel_errorTitle => 'Could not read the label';

  @override
  String get error_saveFoodFailed =>
      'Couldn\'t save the food record. Please try again';

  @override
  String get error_saveMemoFailed =>
      'Couldn\'t save the note. Please try again';

  @override
  String get a11y_foodWheel => 'Food amount';

  @override
  String get calendar_title => 'Calendar';

  @override
  String get calendar_locked => 'Locked';

  @override
  String calendar_lockedMessage(String name) {
    return 'Weigh $name today\nto open past records';
  }

  @override
  String get calendar_weigh => 'Weigh now';

  @override
  String calendar_dayEmpty(String date) {
    return '$date · No records';
  }

  @override
  String calendar_weight(String weight) {
    return 'Weight $weight g';
  }

  @override
  String get calendar_noWeight => 'No weight recorded';

  @override
  String get calendar_sameAsDayBefore => 'Same as the day before';

  @override
  String calendar_lessThanDayBefore(String diff) {
    return '$diff g less than the day before';
  }

  @override
  String calendar_moreThanDayBefore(String diff) {
    return '$diff g more than the day before';
  }

  @override
  String calendar_food(String grams) {
    return 'Food $grams g';
  }

  @override
  String get calendar_foodRecorded => 'Food recorded';

  @override
  String calendar_activity(String level) {
    return 'Activity $level/5';
  }

  @override
  String calendar_memo(String memo) {
    return 'Note: $memo';
  }

  @override
  String get calendar_loadFailed => 'Couldn\'t load food and notes';

  @override
  String get calendar_openDay => 'See this day in detail';

  @override
  String get dayDetail_addRecord => 'Add a record for this day';

  @override
  String get dayDetail_pastHint =>
      'Records added for past days don\'t count toward your streak';

  @override
  String get dayDetail_openToday => 'See or add today\'s records';

  @override
  String get dayDetail_weight => 'Weight';

  @override
  String get dayDetail_food => 'Food';

  @override
  String get dayDetail_memo => 'Energy and note';

  @override
  String get dayDetail_photos => 'Photo checks';

  @override
  String get dayDetail_addWeight => 'Add weight';

  @override
  String get dayDetail_addFood => 'Add meal';

  @override
  String get dayDetail_addPhoto => 'Add photo';

  @override
  String get dayDetail_noFood => 'No food recorded';

  @override
  String get dayDetail_noMemo => 'No note';

  @override
  String get dayDetail_unknownTime => 'Time unknown';

  @override
  String get dayDetail_shelter => 'From Lopi Shelter';

  @override
  String get dayDetail_representative => 'Used as this day\'s weight';

  @override
  String get dayDetail_served => 'Served';

  @override
  String get dayDetail_edited => 'Changes saved';

  @override
  String get dayDetail_deleted => 'Deleted';

  @override
  String get dayDetail_excluded => 'Reading left out';

  @override
  String get dayDetail_exclude => 'Leave out this reading';

  @override
  String get dayDetail_excludeConfirm => 'Leave out this reading?';

  @override
  String get dayDetail_excludeMessage =>
      'Shelter readings can\'t be edited, only left out. While the shelter is connected, you can add it back from \"Shelter readings\".';

  @override
  String get dayDetail_excludeAction => 'Leave out';

  @override
  String get dayDetail_deleteMessage => 'Deleted records can\'t be restored.';

  @override
  String get dayDetail_deleteAction => 'Delete';

  @override
  String get dayDetail_changeFailed =>
      'Couldn\'t change the record. Please try again';

  @override
  String get dayDetail_ask => 'Ask Dr. Parrot about this day';

  @override
  String get dayDetail_collapse => 'Back to the calendar';

  @override
  String dayDetail_added(String date) {
    return 'Added a record for $date';
  }

  @override
  String dayDetail_weightTitle(String date) {
    return 'Weight on $date';
  }

  @override
  String dayDetail_foodTitle(String date) {
    return 'Food on $date';
  }

  @override
  String dayDetail_memoTitle(String date) {
    return 'Note for $date';
  }

  @override
  String dayDetail_editWeightTitle(String date) {
    return 'Edit weight on $date';
  }

  @override
  String dayDetail_editFoodTitle(String date) {
    return 'Edit food on $date';
  }

  @override
  String dayDetail_deleteWeightConfirm(String date) {
    return 'Delete this weight from $date?';
  }

  @override
  String dayDetail_deleteFoodConfirm(String date) {
    return 'Delete this food record from $date?';
  }

  @override
  String dayDetail_deleteMemoConfirm(String date) {
    return 'Delete the energy and note from $date?';
  }

  @override
  String dayDetail_recordedAt(String time) {
    return 'Recorded at $time';
  }

  @override
  String dayDetail_foodTotal(String grams) {
    return '$grams g in total';
  }

  @override
  String dayDetail_photoOf(String target) {
    return 'Photo check: $target';
  }

  @override
  String dayDetail_more(String record) {
    return 'More options for $record';
  }

  @override
  String dayDetail_centerOriginal(String weight) {
    return 'Center = original $weight g';
  }

  @override
  String dayDetail_centerThatDay(String weight) {
    return 'Center = that day $weight g';
  }

  @override
  String dayDetail_centerDayBefore(String weight) {
    return 'Center = day before $weight g';
  }

  @override
  String dayDetail_centerLater(String weight) {
    return 'Center = next record $weight g';
  }

  @override
  String foodSheet_original(String grams, String food) {
    return 'Original $grams g · $food';
  }

  @override
  String get memoSheet_moodOnDay => 'Energy';

  @override
  String get memoSheet_hintOnDay => 'Write down anything you noticed';

  @override
  String get calendar_dayRecorded => 'Has records';

  @override
  String get photo_title => 'Photo check';

  @override
  String get photo_frameGuide =>
      'Fit the part you are wondering about in the photo';

  @override
  String get photo_noNeedToPick => 'No need to choose a body part';

  @override
  String get photo_shutter => 'Take a photo';

  @override
  String get photo_album => 'Choose from album';

  @override
  String get photo_accessDeniedTitle => 'Camera or photo access is off';

  @override
  String get photo_accessDeniedBody =>
      'Allow access in Settings, or choose a photo from your album';

  @override
  String get photo_openSettings => 'Open Settings';

  @override
  String get photo_pickFailed =>
      'Could not get the photo. Try again or choose one from your album';

  @override
  String get photo_runningTitle => 'Checking photo';

  @override
  String get photo_runningHeading => 'Looking at the photo';

  @override
  String get photo_runningBody => 'Finding what can be seen in the photo';

  @override
  String get photo_resultTitle => 'Photo check result';

  @override
  String get photo_retakeBlurryTitle => 'The photo is too unclear to check';

  @override
  String get photo_retakeBlurryBody =>
      'Take it a little closer in a bright place';

  @override
  String get photo_retakeNoSubjectTitle =>
      'No bird or droppings found in the photo';

  @override
  String get photo_retakeNoSubjectBody =>
      'Take it so the part you are wondering about looks large. If this is wrong, choose the part yourself';

  @override
  String get photo_retakeNotVisibleTitle => 'The part to check is hard to see';

  @override
  String get photo_retakeNotCounted => 'This photo was not counted';

  @override
  String get photo_retake => 'Take again';

  @override
  String get photo_pickTarget => 'Choose the part myself';

  @override
  String get photo_askInText => 'Ask Dr. Parrot in text';

  @override
  String get photo_askMore => 'Keep asking Dr. Parrot';

  @override
  String get photo_retry => 'Try again';

  @override
  String photo_limitTitle(int count) {
    return 'You have used all $count\nphoto checks this month';
  }

  @override
  String photo_limitBody(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.MMMMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return 'You can use it again from $dateString';
  }

  @override
  String get photo_errorTitle => 'Could not check the photo';

  @override
  String get photo_errorFailed =>
      'Check your internet connection and try again in a moment';

  @override
  String get photo_errorTooLarge =>
      'The photo is too large. Choose one smaller than 10MB';

  @override
  String get photo_errorUnreadable =>
      'This photo cannot be opened. Choose another one';

  @override
  String get photo_errorTooMany =>
      'Too many checks in a short time. Try again later';

  @override
  String photo_targetName(String target) {
    String _temp0 = intl.Intl.selectLogic(target, {
      'full_body': 'Whole body',
      'eye': 'Eye',
      'beak': 'Beak',
      'feather': 'Feathers',
      'foot': 'Foot',
      'droppings': 'Droppings',
      'other': 'Photo',
    });
    return '$_temp0';
  }

  @override
  String photo_checkedAs(String target) {
    String _temp0 = intl.Intl.selectLogic(target, {
      'full_body': 'whole body',
      'eye': 'eye',
      'beak': 'beak',
      'feather': 'feathers',
      'foot': 'foot',
      'droppings': 'droppings',
      'other': 'photo',
    });
    return 'Checked as $_temp0';
  }

  @override
  String get photo_change => 'Change';

  @override
  String get photo_changeTitle => 'Which part is it?';

  @override
  String get photo_changeNotice =>
      'Changing the part does not use another check';

  @override
  String get photo_changeNotVisible => 'That part is hard to see in this photo';

  @override
  String get photo_changeFailed => 'Could not change the part. Try again';

  @override
  String get photo_seen => 'What can be seen';

  @override
  String get photo_possibleCauses => 'Possible causes';

  @override
  String get photo_nextStep => 'What to do next';

  @override
  String get photo_noticeNotable =>
      'There was something to look at. Show the photo to a vet who treats birds and ask about it.';

  @override
  String get photo_noticeNothing =>
      'Nothing stood out. If something seems different from usual, ask a vet who treats birds.';

  @override
  String get photo_noticeUnclear =>
      'It was hard to tell from the photo. If you are worried, ask a vet who treats birds.';

  @override
  String get photo_statusNotable => 'Something to look at';

  @override
  String get photo_statusNothing => 'Nothing stood out';

  @override
  String get photo_statusUnclear => 'Hard to tell';

  @override
  String get photo_disclaimer =>
      'This is based on one photo only. It is not a diagnosis.';

  @override
  String streak_days(int count) {
    return 'Day $count';
  }

  @override
  String get streak_gained => '+1';

  @override
  String streak_birdsToday(int total, int done) {
    return '$done of $total birds recorded today';
  }

  @override
  String get streak_start => 'Record today to start a streak';

  @override
  String streak_best(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return 'Best streak: $_temp0';
  }

  @override
  String get streak_milestoneWeek => '7 days in a row! That’s a full week';

  @override
  String get streak_milestoneMonth => '30 days in a row! That’s a full month';

  @override
  String streak_milestone(int count) {
    return '$count days in a row!';
  }

  @override
  String get streak_rule =>
      'A day counts when you record a weight on that same day. Filling in a past date later keeps the record but doesn’t add to your streak.';

  @override
  String get streak_startedAfterUpdate =>
      'Records from before the update aren’t counted because we can’t tell when they were entered. The records themselves are still here.';

  @override
  String streak_dayCounted(String day) {
    return '$day, recorded';
  }

  @override
  String streak_dayNotCounted(String day) {
    return '$day, not counted';
  }

  @override
  String get shelter_name => 'Lopi Shelter';

  @override
  String shelter_nameWithCode(String code) {
    return 'Lopi Shelter · $code';
  }

  @override
  String get shelter_introTitle =>
      'Your bird rests inside,\nand its weight is recorded';

  @override
  String get shelter_introHandsFree =>
      'Weighs hands-free each time your bird goes in';

  @override
  String get shelter_introManyBirds =>
      'Tells several birds apart by weight, and asks you when unsure';

  @override
  String get shelter_introCarry => 'Close it and carry it along to the vet';

  @override
  String get shelter_introConnect => 'I have one · Connect';

  @override
  String shelter_progress(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get shelter_prepareTitle =>
      'Hold the hub\'s power button\nfor 3 seconds';

  @override
  String get shelter_prepareBody => 'It\'s ready when three green lights blink';

  @override
  String get shelter_prepareCharge =>
      'If the battery is empty, you can continue while charging over USB-C';

  @override
  String get shelter_prepareDone => 'The lights are blinking';

  @override
  String get shelter_searchTitle => 'Looking for\na Lopi Shelter nearby';

  @override
  String get shelter_searchGiveUp => 'It isn\'t showing up';

  @override
  String get shelter_notFoundTitle => 'We can\'t see\nyour Lopi Shelter';

  @override
  String get shelter_notFoundLights => 'Are the green lights blinking?';

  @override
  String get shelter_notFoundBluetooth => 'Is Bluetooth on?';

  @override
  String get shelter_notFoundNear => 'Are you within 1 m of the hub?';

  @override
  String get shelter_searchAgain => 'Search again';

  @override
  String get shelter_foundTitle => 'Found a shelter nearby';

  @override
  String get shelter_connect => 'Connect';

  @override
  String get shelter_errorTaken =>
      'This shelter is registered to another account. Disconnect it there, then try again';

  @override
  String get shelter_errorConnect =>
      'Couldn\'t connect the shelter. Check your internet and the shelter, then try again';

  @override
  String get shelter_wifiTitle => 'Connect it to your home Wi-Fi';

  @override
  String get shelter_wifiBody =>
      'Records are sent even when your phone isn\'t around';

  @override
  String get shelter_wifiUnsupported => 'Not supported';

  @override
  String get shelter_wifi5GHz => '5 GHz Wi-Fi isn\'t supported';

  @override
  String get shelter_wifiNone => 'The shelter couldn\'t find any Wi-Fi';

  @override
  String shelter_wifiPasswordTitle(String network) {
    return 'Password for $network';
  }

  @override
  String get shelter_wifiPasswordHint => 'Wi-Fi password';

  @override
  String get shelter_wifiPasswordPrivacy =>
      'The password goes only to your shelter. We don\'t store it in the app or on our servers';

  @override
  String get shelter_errorWifiPassword => 'Check the password';

  @override
  String get shelter_errorWifi =>
      'Couldn\'t connect to Wi-Fi. Please try again';

  @override
  String get shelter_installTitle => 'Hang it from the top of the cage';

  @override
  String get shelter_installScrew => 'The hub\'s screw is tight';

  @override
  String get shelter_installWire => 'The wires are the right length';

  @override
  String get shelter_installOpening =>
      'The opening is turned to the open side (0° on the band)';

  @override
  String get shelter_installDone => 'All done';

  @override
  String get shelter_zeroTitle => 'Leave the shelter empty\nand wait a moment';

  @override
  String get shelter_zeroBody => 'Setting the empty weight to zero';

  @override
  String get shelter_zeroNotEmptyTitle => 'There\'s something\nin the shelter';

  @override
  String get shelter_zeroNotEmptyBody =>
      'Take out your bird and any toys, then try again';

  @override
  String get shelter_zeroFailedTitle => 'Couldn\'t set it to zero';

  @override
  String get shelter_zeroFailedBody =>
      'Make sure the shelter is still and close to your phone';

  @override
  String get shelter_zeroRetry => 'Try again';

  @override
  String get shelter_zeroDoneTitle => 'It\'s set to zero';

  @override
  String get shelter_next => 'Next';

  @override
  String get shelter_birdsTitle => 'Which birds\nwill use this shelter?';

  @override
  String shelter_birdWeight(String weight) {
    return 'Last weight $weight g';
  }

  @override
  String get shelter_birdNoWeight => 'No weight recorded yet';

  @override
  String get shelter_birdsHint =>
      'We use recent weights to tell birds apart, and ask you when unsure';

  @override
  String get shelter_birdsDone => 'Done';

  @override
  String get shelter_errorBirds => 'Couldn\'t save. Please try again';

  @override
  String get shelter_doneTitle =>
      'From now on, resting inside\nrecords the weight';

  @override
  String get shelter_doneBody =>
      'For the first few days, compare with weights you take by hand';

  @override
  String get shelter_toRecords => 'Go to Records';

  @override
  String get shelter_hintIntro =>
      'Weight is recorded when your bird sits in the shelter';

  @override
  String shelter_hintMeasured(String time, String weight) {
    return '$time · Lopi Shelter measured $weight g';
  }

  @override
  String get shelter_hintNotYet => 'Hasn\'t been in the Lopi Shelter yet today';

  @override
  String get shelter_myDevices => 'My devices';

  @override
  String get shelter_addDevice => 'Connect a Lopi Shelter';

  @override
  String get shelter_setupUnfinished => 'Setup isn\'t finished';

  @override
  String get shelter_virtualTitle => 'Virtual shelter test';

  @override
  String get shelter_virtualBody =>
      'This isn\'t a real device. Weights you send stay in your bird\'s records';

  @override
  String get shelter_virtualSit => 'Pretend a bird went in';

  @override
  String get shelter_virtualSaved => 'The weight was recorded';

  @override
  String get shelter_virtualWaiting =>
      'Received, but we couldn\'t tell which bird it was';

  @override
  String get shelter_virtualIgnored =>
      'The value wasn\'t usable, so it wasn\'t saved';

  @override
  String get shelter_virtualQueued =>
      'Couldn\'t send it. It will be sent next time';

  @override
  String get shelter_notRegistered =>
      'This device is no longer connected. Connect it again';

  @override
  String get terms_consentTitle => 'Please agree to continue';

  @override
  String get terms_agreeAndContinue => 'Agree and continue';

  @override
  String get nickname_title => 'What name should\nfriends see?';

  @override
  String get nickname_note => 'You can change it later';

  @override
  String get shelterAsk_title => 'Do you have a Lopi shelter?';

  @override
  String get shelterAsk_body =>
      'Hang it in the cage and it records\nyour bird\'s weight on every visit';

  @override
  String get shelterAsk_yes => 'Yes, connect it now';

  @override
  String get shelterAsk_later => 'Not now';

  @override
  String get reminderPrompt_title => 'Want a reminder for tomorrow?';

  @override
  String get reminderPrompt_denied =>
      'Your time is saved. To get reminders, turn on notifications in your phone\'s settings';

  @override
  String profile_streak(int current, int best) {
    return '$current-day streak · best $best';
  }

  @override
  String get profile_birds => 'My birds';

  @override
  String get profile_addBird => 'Add a bird';

  @override
  String get profile_birdsLoadFailed => 'Couldn\'t load your birds';

  @override
  String get profile_accountLoadFailed => 'Couldn\'t load your account';

  @override
  String get profile_noNickname => 'Add your name';

  @override
  String birdAge_days(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days old',
      one: '1 day old',
    );
    return '$_temp0';
  }

  @override
  String get birdAge_underMonth => 'Under 1 month';

  @override
  String birdAge_months(int months) {
    String _temp0 = intl.Intl.pluralLogic(
      months,
      locale: localeName,
      other: '$months months',
      one: '1 month',
    );
    return '$_temp0';
  }

  @override
  String birdAge_years(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: '$years years',
      one: '1 year',
    );
    return '$_temp0';
  }

  @override
  String birdAge_yearsUpTo(int years) {
    String _temp0 = intl.Intl.pluralLogic(
      years,
      locale: localeName,
      other: '$years years',
      one: '1 year',
    );
    return 'Up to $_temp0';
  }

  @override
  String birdAge_yearsBetween(int from, int to) {
    return '$from–$to years';
  }

  @override
  String birdAge_yearsOrMore(int years) {
    return '$years+ years';
  }

  @override
  String get profileEdit_title => 'Edit profile';

  @override
  String get profileEdit_photo => 'Photo';

  @override
  String get profileEdit_changePhoto => 'Change photo';

  @override
  String get profileEdit_photoNote => 'The photo stays on this phone only';

  @override
  String get profileEdit_photoFailed => 'Couldn\'t save the photo';

  @override
  String get profileEdit_name => 'Name';

  @override
  String get profileEdit_saved => 'Saved';

  @override
  String get settings_title => 'Settings';

  @override
  String get settings_groupAccount => 'Account';

  @override
  String get settings_groupNotifications => 'Notifications';

  @override
  String get settings_groupRecords => 'Records';

  @override
  String get settings_groupApp => 'App';

  @override
  String get settings_groupHelp => 'Help';

  @override
  String get settings_groupLegal => 'Legal';

  @override
  String get settings_language => 'Language';

  @override
  String get settings_languageDevice => 'Use device language';

  @override
  String get settings_contact => 'Contact us';

  @override
  String settings_contactCopied(String email) {
    return 'Couldn\'t open a mail app, so the address was copied\n$email';
  }

  @override
  String get settings_version => 'Version';

  @override
  String get logout_title => 'Log out?';

  @override
  String get logout_message =>
      'Your records will be back when you log in again.';

  @override
  String logout_unsent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other:
          '$count records haven\'t been sent yet. They stay on this phone and are sent when you log in to this account again. If you delete the app before that, they will be lost.',
      one:
          '1 record hasn\'t been sent yet. It stays on this phone and is sent when you log in to this account again. If you delete the app before that, it will be lost.',
    );
    return '$_temp0';
  }

  @override
  String get logout_noWayBack =>
      'If you log out now, there is no way to log in to this account again in this app. Link Apple or Google in ‘Linked accounts’ first.';

  @override
  String get linkedAccounts_title => 'Linked accounts';

  @override
  String get linkedAccounts_email => 'Email';

  @override
  String get linkedAccounts_linked => 'Linked';

  @override
  String get linkedAccounts_link => 'Link';

  @override
  String get linkedAccounts_unlink => 'Unlink';

  @override
  String get linkedAccounts_lastMethod =>
      'You can\'t unlink your only way to log in';

  @override
  String get linkedAccounts_none =>
      'You currently have no way to log in to this app again. Please link Apple or Google.';

  @override
  String linkedAccounts_linkDone(String provider) {
    return '$provider account linked';
  }

  @override
  String linkedAccounts_unlinkTitle(String provider) {
    return 'Unlink $provider?';
  }

  @override
  String linkedAccounts_unlinkMessage(String provider) {
    return 'You won\'t be able to log in with this $provider account anymore. Your records stay.';
  }

  @override
  String linkedAccounts_unlinkDone(String provider) {
    return '$provider unlinked';
  }

  @override
  String linkedAccounts_otherUser(String provider) {
    return 'This $provider account is already linked to another user';
  }

  @override
  String get faq_weightQ => 'Where do I record weight?';

  @override
  String get faq_weightA =>
      'Tap the weight button in the Records tab to enter it right away. You can switch birds at the top.';

  @override
  String get faq_photoLimitQ => 'How many photo checks can I use a month?';

  @override
  String get faq_photoLimitA =>
      'You can use up to 10 photo checks a month. The count resets on the 1st of each month.';

  @override
  String get faq_answerQ => 'How accurate are Dr. Parrot\'s answers?';

  @override
  String get faq_answerA =>
      'Dr. Parrot\'s answers are for reference and don\'t replace a diagnosis. If you\'re worried about your bird\'s health, please see a vet.';

  @override
  String get faq_editQ => 'How do I edit or delete a record?';

  @override
  String get faq_editA =>
      'In the Records tab, open Calendar, tap a day and pull the sheet up. Then tap ··· next to a weight, food or note to edit or delete it. The calendar opens once you weigh that bird today. Deleted records can\'t be restored.';

  @override
  String get faq_exportQ => 'Can I get my records as a file?';

  @override
  String get faq_exportA =>
      'Yes. Go to Settings and tap Export records to get an Excel or CSV file. For a 30-day summary to show a vet, open Calendar in the Records tab and share a link from Vet Visit Summary.';

  @override
  String get faq_deleteBirdQ => 'What happens to records when I delete a bird?';

  @override
  String get faq_deleteBirdA =>
      'All of that bird\'s weight, food and photo records are deleted with it, and this can\'t be undone.';

  @override
  String get faq_deleteAccountQ =>
      'What happens to my records when I delete my account?';

  @override
  String get faq_deleteAccountA =>
      'Your information and all your birds\' records are deleted from the server and this phone, and this can\'t be undone. You can do it at the bottom of Settings.';

  @override
  String get deleteAccount_heading => 'What will be deleted';

  @override
  String deleteAccount_records(int birds) {
    String _temp0 = intl.Intl.pluralLogic(
      birds,
      locale: localeName,
      other: '$birds birds and all records',
      one: '1 bird and all records',
      zero: 'All records',
    );
    return '$_temp0';
  }

  @override
  String get deleteAccount_recordsDetail => 'Weight · food · notes · photos';

  @override
  String get deleteAccount_chats => 'Chats with Dr. Parrot';

  @override
  String get deleteAccount_chatsDetail => 'All saved chats';

  @override
  String get deleteAccount_streak => 'Streak';

  @override
  String deleteAccount_streakDetail(int best) {
    String _temp0 = intl.Intl.pluralLogic(
      best,
      locale: localeName,
      other: '$best days',
      one: '1 day',
    );
    return 'Best $_temp0';
  }

  @override
  String get deleteAccount_account => 'My information and settings';

  @override
  String get deleteAccount_accountDetail => 'Login · consents · notifications';

  @override
  String get deleteAccount_shelter => 'Shelter connection';

  @override
  String deleteAccount_shelterDetail(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count devices',
      one: '1 device',
    );
    return '$_temp0';
  }

  @override
  String get deleteAccount_note =>
      'Everything is deleted from the server and this phone. Records that haven\'t been sent yet are lost too, and links you shared with a vet stop working.';

  @override
  String get deleteAccount_confirm =>
      'I understand everything is deleted and can\'t be restored';

  @override
  String get deleteAccount_action => 'Delete account';

  @override
  String get deleteAccount_done => 'Your account was deleted';

  @override
  String get deleteAccount_failed =>
      'Couldn\'t delete your account. Check your connection and try again';

  @override
  String visitSummary_period(String date) {
    return 'Last 30 days · as of $date';
  }

  @override
  String get visitSummary_weightTitle => 'Weight over 30 days';

  @override
  String visitSummary_weightRange(String low, String high) {
    return 'Lowest $low g · highest $high g';
  }

  @override
  String visitSummary_weightChange(String date, String diff) {
    return '$diff g since $date';
  }

  @override
  String visitSummary_weightDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Recorded on $count days',
      one: 'Recorded on 1 day',
    );
    return '$_temp0';
  }

  @override
  String get visitSummary_dailyRule =>
      'On days with several weights, this is the last one you measured. The link shows every value.';

  @override
  String get visitSummary_weightNone =>
      'No weight recorded in the last 30 days';

  @override
  String get visitSummary_photosTitle => 'What the photos show';

  @override
  String get visitSummary_photosNote =>
      'Photos are not part of the link. Show them in the app at the visit.';

  @override
  String get visitSummary_photosNone => 'No photos checked in the last 30 days';

  @override
  String get visitSummary_memosTitle => 'Recent notes';

  @override
  String visitSummary_memosCount(int count) {
    return '$count total';
  }

  @override
  String get visitSummary_memosNone => 'No notes in the last 30 days';

  @override
  String visitSummary_mood(String mood) {
    return 'Energy: $mood';
  }

  @override
  String visitSummary_unsent(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records have not been sent yet.',
      one: '1 record has not been sent yet.',
    );
    return '$_temp0 The link will include everything once you are online.';
  }

  @override
  String get visitSummary_loadFailed => 'Couldn\'t load the visit summary';

  @override
  String get visitSummary_shareNotice =>
      'Anyone with the link can see your bird\'s name, species, age and sex, daily weights, photo results and notes for 7 days. Notes appear exactly as written, and nothing about you is added. A link cannot be taken back once sent.';

  @override
  String visitSummary_shareText(String name) {
    return '$name · vet visit summary (open for 7 days)';
  }

  @override
  String get export_title => 'Export records';

  @override
  String get export_birds => 'Birds (choose one or more)';

  @override
  String get export_period => 'Period';

  @override
  String get export_periodAll => 'All';

  @override
  String get export_period30 => 'Last 30 days';

  @override
  String get export_periodCustom => 'Choose dates';

  @override
  String get export_start => 'First day';

  @override
  String get export_end => 'Last day';

  @override
  String get export_items => 'Include';

  @override
  String get export_photo => 'Photo checks';

  @override
  String get export_format => 'File type';

  @override
  String get export_xlsx => 'Excel (.xlsx)';

  @override
  String get export_rowNote =>
      'Each row is one day for one bird. On days with several weights, it has the last one you measured.';

  @override
  String get export_create => 'Create file';

  @override
  String get export_creating => 'Creating your file';

  @override
  String export_created(String format) {
    String _temp0 = intl.Intl.selectLogic(format, {
      'xlsx': 'Excel',
      'other': 'CSV',
    });
    return '$_temp0 file created · Opening the share sheet';
  }

  @override
  String get export_none =>
      'No records match your choices. Try another period or other items.';

  @override
  String get export_tooMany =>
      'There are too many records for one file. Choose fewer birds or a shorter period.';

  @override
  String get export_unsentTitle => 'Some records haven\'t been sent yet';

  @override
  String export_unsentMessage(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count records won\'t',
      one: '1 record won\'t',
    );
    return '$_temp0 be reflected in the file. They are sent automatically once you\'re online.';
  }

  @override
  String get export_unsentConfirm => 'Create anyway';

  @override
  String shelter_hintAsk(String what) {
    return 'Who was in the shelter? · $what';
  }

  @override
  String shelter_hintBattery(int percent) {
    return 'Lopi Shelter battery at $percent% · Please charge it';
  }

  @override
  String get shelter_hintDisconnected => 'Lopi Shelter is disconnected';

  @override
  String get shelter_today => 'Today';

  @override
  String get shelter_askTitle => 'Who was in the shelter?';

  @override
  String shelter_askCount(String date, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count readings',
      one: '1 reading',
    );
    return '$date · $_temp0';
  }

  @override
  String get shelter_askPick =>
      'If more than one bird is mixed in, pick one bird\'s readings at a time';

  @override
  String shelter_usualWeight(String weight) {
    return 'Usually $weight g';
  }

  @override
  String get shelter_noRecentWeight => 'No recent weight';

  @override
  String get shelter_askNone => 'None of these';

  @override
  String get shelter_askNoneBody => 'We\'ll leave it out';

  @override
  String shelter_answered(String name) {
    return 'Added to $name\'s records';
  }

  @override
  String shelter_moved(String name) {
    return 'Moved to $name\'s records';
  }

  @override
  String get shelter_restored => 'Reading added back';

  @override
  String get shelter_restoredAsk => 'Added back. Now pick which bird it was';

  @override
  String get shelter_alreadyChanged =>
      'This reading was already changed elsewhere';

  @override
  String get shelter_move => 'Move to another bird';

  @override
  String get shelter_moveTitle => 'Whose reading was it?';

  @override
  String get shelter_restore => 'Add back';

  @override
  String shelter_todayTitle(String name) {
    return 'Today\'s shelter readings · $name';
  }

  @override
  String shelter_mainShelter(String time) {
    return 'Today\'s weight · first stable reading at $time';
  }

  @override
  String get shelter_mainManual => 'Today\'s weight · weighed by hand';

  @override
  String get shelter_todayWeight => 'Today\'s weight';

  @override
  String get shelter_excludedLabel => 'Left out';

  @override
  String get shelter_noneOfBirds => 'Not one of your birds';

  @override
  String get shelter_weighAgain => 'Weigh by hand';

  @override
  String get shelter_openDay => 'See all records for this day';

  @override
  String get shelter_readings => 'Shelter readings';

  @override
  String shelter_readingsWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count questions',
      one: '1 question',
    );
    return '$_temp0';
  }

  @override
  String get shelter_readingsEmpty => 'No readings in the last 30 days';

  @override
  String get shelter_readingsFailed => 'Couldn\'t load the shelter readings';

  @override
  String get shelter_connected => 'Connected';

  @override
  String get shelter_disconnected => 'Disconnected';

  @override
  String shelter_battery(int percent) {
    return 'Battery $percent%';
  }

  @override
  String shelter_todayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count readings',
      one: '1 reading',
    );
    return '$_temp0 today';
  }

  @override
  String shelter_lastSeen(String time) {
    return 'Last seen $time';
  }

  @override
  String get shelter_chargeSoon => 'The battery is low. Charge it over USB-C';

  @override
  String get shelter_reconnectHelp =>
      'Check the hub\'s power and battery, and your home internet. Readings kept in the shelter arrive once it reconnects';

  @override
  String get shelter_whichBirds => 'Which birds use it';

  @override
  String get shelter_zeroAgain => 'Set to zero again';

  @override
  String get shelter_alerts => 'Shelter notifications';

  @override
  String get shelter_alertsBody =>
      'When we need to ask which bird it was, and when the battery is low';

  @override
  String get shelter_unlink => 'Disconnect';

  @override
  String get shelter_unlinkTitle => 'Disconnect the shelter?';

  @override
  String get shelter_unlinkBody =>
      'Weights recorded so far stay in your bird\'s records.';

  @override
  String shelter_unlinkWaiting(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count readings',
      one: '1 reading',
    );
    return '$_temp0 without a bird won\'t be added to any records.';
  }

  @override
  String get shelter_unlinkAction => 'Disconnect';

  @override
  String get shelter_unlinked => 'Shelter disconnected';

  @override
  String get shelter_changeFailed =>
      'Couldn\'t make the change. Check your internet and try again';

  @override
  String get shelter_carryTitle => 'Can I carry it outside?';

  @override
  String get shelter_carryBody =>
      'Yes. Close the opening and carry it as it is. Weights may not be recorded while it\'s moving. Set it to zero again after you hang it back up.';

  @override
  String get shelter_info => 'Device info';

  @override
  String get shelter_infoSerial => 'Serial number';

  @override
  String get shelter_infoFirmware => 'Firmware';

  @override
  String get shelter_infoUnknown => 'Not known yet';

  @override
  String get shelter_virtualBattery => 'Change the battery and send status';

  @override
  String get shelter_virtualSent => 'Status sent';

  @override
  String get shelter_virtualNotSent => 'Couldn\'t send the status';

  @override
  String get hospital_title => 'Bird clinics';

  @override
  String get hospital_nearMe => 'Near me';

  @override
  String get hospital_regionAll => 'All regions';

  @override
  String hospital_region(String region) {
    String _temp0 = intl.Intl.selectLogic(region, {
      'seoul': 'Seoul',
      'gyeonggi': 'Gyeonggi',
      'incheon': 'Incheon',
      'gangwon': 'Gangwon',
      'chungbuk': 'Chungbuk',
      'chungnam': 'Chungnam',
      'daejeon': 'Daejeon',
      'sejong': 'Sejong',
      'jeonbuk': 'Jeonbuk',
      'jeonnam': 'Jeonnam',
      'gwangju': 'Gwangju',
      'gyeongbuk': 'Gyeongbuk',
      'gyeongnam': 'Gyeongnam',
      'daegu': 'Daegu',
      'ulsan': 'Ulsan',
      'busan': 'Busan',
      'jeju': 'Jeju',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String hospital_regionChip(String region) {
    return 'Region: $region';
  }

  @override
  String get hospital_regionTitle => 'Which region?';

  @override
  String hospital_regionCount(String region, String count) {
    return '$region $count';
  }

  @override
  String hospital_sortDistance(int count) {
    return 'Nearest first · $count';
  }

  @override
  String hospital_sortName(int count) {
    return 'By name · $count';
  }

  @override
  String get hospital_locationTitle => 'See the closest clinics first?';

  @override
  String get hospital_locationReason =>
      'Your location is only used to work out the distance to each clinic. It is not saved or sent to our server.';

  @override
  String get hospital_locationUse => 'Use my location';

  @override
  String get hospital_locating => 'Finding your location…';

  @override
  String get hospital_locationDenied => 'You can still search by region';

  @override
  String get hospital_locationBlocked =>
      'Location access is off. Choose a region, or turn it on in your phone\'s settings';

  @override
  String get hospital_locationOff =>
      'Your phone\'s location is turned off. Choose a region, or turn it on';

  @override
  String get hospital_locationNotFound =>
      'We couldn\'t find your location. Choose a region instead';

  @override
  String get hospital_openSettings => 'Open settings';

  @override
  String get hospital_nearbyEmptyTitle => 'No clinics found within 50 km';

  @override
  String get hospital_nearbyEmptyBody =>
      'None of the clinics with a known location are close to you.';

  @override
  String get hospital_nearRegions =>
      'In a nearby region, exact location unknown';

  @override
  String hospital_unlocated(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more clinics',
      one: '1 more clinic',
    );
    return '$_temp0 in other regions have no exact location yet. Check by region.';
  }

  @override
  String get hospital_regionEmpty =>
      'We don\'t know of any bird clinics in this region';

  @override
  String get hospital_listEmpty => 'No clinics have been added yet';

  @override
  String get hospital_loadFailed => 'Couldn\'t load the clinics';

  @override
  String get hospital_refreshFailed =>
      'Couldn\'t refresh. Please try again in a moment';

  @override
  String hospital_distanceMeters(String value) {
    return '$value m';
  }

  @override
  String hospital_distanceKm(String value) {
    return '$value km';
  }

  @override
  String hospital_distanceAbout(String distance) {
    return 'About $distance';
  }

  @override
  String get hospital_distanceUnder => 'Under 1 km';

  @override
  String get hospital_distanceUnknown => 'Distance unknown';

  @override
  String get hospital_distanceNote =>
      'Distances are in a straight line. The actual route may be longer.';

  @override
  String get hospital_open => 'Open now';

  @override
  String get hospital_onBreak => 'On a break';

  @override
  String get hospital_closed => 'Closed now';

  @override
  String get hospital_closedToday => 'Closed today';

  @override
  String get hospital_hoursUnknown => 'Hours not confirmed';

  @override
  String hospital_opensAt(String time) {
    return 'opens $time';
  }

  @override
  String hospital_tomorrowAt(String time) {
    return 'tomorrow $time';
  }

  @override
  String hospital_range(String start, String end) {
    return '$start – $end';
  }

  @override
  String hospital_nextDay(String time) {
    return '$time the next day';
  }

  @override
  String get hospital_midnight => 'midnight';

  @override
  String get hospital_allDay => '24 hours';

  @override
  String hospital_breakRange(String range) {
    return 'Break $range';
  }

  @override
  String get hospital_holiday => 'Today is a public holiday in Korea';

  @override
  String get hospital_pending => 'Not confirmed yet · call before you go';

  @override
  String get hospital_pendingBody =>
      'This comes from public listings and may be out of date. Call to check that they treat birds before you go.';

  @override
  String hospital_confirmedOn(String date) {
    return 'Confirmed with the clinic on $date';
  }

  @override
  String get hospital_nightUnknown => 'Night bird care not confirmed';

  @override
  String get hospital_nightNo => 'Does not treat birds at night';

  @override
  String get hospital_noPhone => 'No phone number yet';

  @override
  String get hospital_noPhoneBody =>
      'We don\'t have a phone number yet. Look the clinic up on the map and call before you go.';

  @override
  String get hospital_phoneUnconfirmed => 'Phone number not confirmed';

  @override
  String get hospital_phoneUnconfirmedBody =>
      'From public records, so it may have changed';

  @override
  String get hospital_call => 'Call';

  @override
  String get hospital_callAction => 'Call';

  @override
  String get hospital_directions => 'Directions';

  @override
  String hospital_callFailed(String phone) {
    return 'Couldn\'t open the phone app. The number is $phone';
  }

  @override
  String get hospital_detailTitle => 'Clinic details';

  @override
  String get hospital_detailMissing => 'This clinic is no longer listed';

  @override
  String get hospital_todayHours => 'Today\'s hours (Korea time)';

  @override
  String get hospital_hoursUnknownBody =>
      'We don\'t know the hours yet. Please call before you go.';

  @override
  String get hospital_hoursHospitalOnly =>
      'These are the clinic\'s general hours. Hours for birds may differ.';

  @override
  String get hospital_hoursBird => 'These are the hours for birds';

  @override
  String get hospital_address => 'Address';

  @override
  String get hospital_addressUnknown => 'We don\'t have the address yet';

  @override
  String get hospital_addressPartial => 'We don\'t have the full address yet';

  @override
  String get hospital_copy => 'Copy';

  @override
  String get hospital_copied => 'Korean name and address copied';

  @override
  String get hospital_phone => 'Phone';

  @override
  String get hospital_showDriver => 'Show the Korean address to a driver';

  @override
  String get hospital_showDriverBody =>
      'This is the clinic\'s name and address in Korean. Show this screen to your taxi driver.';

  @override
  String get hospital_visitSummary => 'Show the vet visit summary';

  @override
  String get hospital_mapTitle => 'Which map should we open?';

  @override
  String get hospital_mapKakao => 'Open in KakaoMap';

  @override
  String get hospital_mapNaver => 'Open in Naver Map';

  @override
  String get hospital_mapKakaoWeb => 'Open KakaoMap on the web';

  @override
  String get hospital_mapNaverWeb => 'Open Naver Map on the web';

  @override
  String get hospital_mapSearchNote =>
      'We don\'t have the exact location, so the map will search by name and address. Please check it\'s the right place.';

  @override
  String get hospital_mapFailed => 'Couldn\'t open the map';

  @override
  String get hospital_linkFailed => 'Couldn\'t open the link';

  @override
  String get hospital_report => 'Report wrong information';

  @override
  String get hospital_reportTitle => 'What\'s wrong?';

  @override
  String get hospital_reportPhone => 'Phone number';

  @override
  String get hospital_reportHours => 'Hours';

  @override
  String get hospital_reportAddress => 'Address';

  @override
  String get hospital_reportNoBirds => 'Doesn\'t treat birds';

  @override
  String get hospital_reportClosed => 'Closed or moved';

  @override
  String get hospital_reportOther => 'Something else';

  @override
  String get hospital_reportDetail => 'Tell us what you know (optional)';

  @override
  String get hospital_reportDetailRequired => 'Tell us what is wrong';

  @override
  String get hospital_reportNote =>
      'We check with the clinic before changing anything. Please don\'t include personal details such as names or phone numbers of people.';

  @override
  String get hospital_reportSend => 'Send';

  @override
  String get hospital_reportSent => 'Thank you. We\'ll check and update it';

  @override
  String get hospital_reportLimit =>
      'You\'ve reached today\'s limit. Please try again tomorrow';

  @override
  String get hospital_reportFailed =>
      'Couldn\'t send it. Please try again in a moment';

  @override
  String get hospital_sources => 'Where this information comes from';

  @override
  String get hospital_sourceList => 'Clinic list';

  @override
  String get hospital_sourceCoordinates => 'Locations';

  @override
  String get hospital_sourcePhone => 'Phone numbers';

  @override
  String get hospital_sourceModified => 'Modified';

  @override
  String get birdProfile_more => 'Bird options';

  @override
  String get birdProfile_noBird => 'This bird could not be found';

  @override
  String get birdProfile_loadFailed => 'Couldn\'t load your bird';

  @override
  String get birdProfile_genderUnknown => 'Sex unknown';

  @override
  String birdProfile_stage(String stage) {
    String _temp0 = intl.Intl.selectLogic(stage, {
      'adult': 'Adult',
      'post_growth': 'Post growth',
      'rapid_growth': 'Rapid growth',
      'other': '',
    });
    return '$_temp0';
  }

  @override
  String get birdProfile_records => 'Records · Health';

  @override
  String birdProfile_weekChange(String change) {
    return 'Last 7 days ${change}g';
  }

  @override
  String get birdProfile_weekSame => 'No change in 7 days';

  @override
  String get birdProfile_openRecords => 'See details in Records';

  @override
  String birdProfile_monthDays(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days recorded this month',
      one: '1 day recorded this month',
    );
    return '$_temp0';
  }

  @override
  String get birdProfile_photo => 'Photo check';

  @override
  String get birdProfile_photoNone => 'No photo checks yet';

  @override
  String get birdProfile_photoAll => 'See all past photo results';

  @override
  String birdProfile_ask(String name) {
    return 'Ask Dr. Parrot about $name';
  }

  @override
  String get birdProfile_foods => 'Food';

  @override
  String get birdProfile_foodsShared =>
      'Saved foods are shared by all your birds';

  @override
  String birdProfile_perGram(String nutrient, String amount) {
    return '$nutrient $amount per 1g';
  }

  @override
  String birdProfile_nutrientLine(
    String nutrient,
    String label,
    String amount,
  ) {
    return '$nutrient $label · $amount per 1g';
  }

  @override
  String get birdProfile_noNutrients => 'No nutrients saved';

  @override
  String get birdProfile_info => 'Basic info';

  @override
  String get birdProfile_species => 'Species';

  @override
  String get birdProfile_gender => 'Sex';

  @override
  String get birdProfile_edit => 'Edit info';

  @override
  String get birdProfile_delete => 'Delete bird';

  @override
  String foodDelete_title(String name) {
    return 'Delete $name?';
  }

  @override
  String get foodDelete_message =>
      'Past records stay even if you delete this food.';

  @override
  String get foodDelete_done => 'Food deleted';

  @override
  String get foodDelete_failed => 'Couldn\'t delete the food. Please try again';

  @override
  String get birdPhotos_title => 'Past photo results';

  @override
  String get birdPhotos_retention =>
      'Photos are kept for 30 days after the check. After that the photo is deleted and only the result stays.';

  @override
  String get birdPhotos_expired =>
      'The photo has expired. Only the result is left';

  @override
  String get birdPhotos_notStored => 'No photo was saved';

  @override
  String get birdPhotos_imageFailed => 'Couldn\'t load the photo';

  @override
  String get birdPhotos_oldResult =>
      'This check used an older method, so only the date and body part are shown';

  @override
  String get birdPhotos_listFailed => 'Couldn\'t load past results';

  @override
  String get birdPhotos_ask => 'Ask Dr. Parrot';

  @override
  String get birdPhotos_deleteTitle => 'Delete this result?';

  @override
  String get birdPhotos_deleteMessage =>
      'The photo and its result will be deleted. This can\'t be undone.';

  @override
  String get birdPhotos_deleted => 'Result deleted';

  @override
  String get birdPhotos_deleteFailed =>
      'Couldn\'t delete the result. Please try again';

  @override
  String get birdEdit_name => 'Name';

  @override
  String get birdEdit_unknown => 'Unknown';

  @override
  String get birdEdit_stageNote =>
      'Growth stage is worked out from the birthday';

  @override
  String birdDelete_title(String name) {
    return 'Delete $name?';
  }

  @override
  String get birdDelete_message =>
      'All weights, meals, notes, moods, photos and photo results will be deleted. This can\'t be undone. Vet summary links you shared will stop working.';

  @override
  String get birdDelete_streak =>
      'Days when you recorded only this bird will drop out of your streak.';

  @override
  String get birdDelete_kept =>
      'Saved foods and your chats with Dr. Parrot stay.';

  @override
  String birdDelete_done(String name) {
    return '$name deleted';
  }

  @override
  String get birdDelete_failed =>
      'Couldn\'t delete. Check your connection and try again';

  @override
  String get a11y_openBirdProfile => 'See bird profile';

  @override
  String get friend_section => 'Friends';

  @override
  String friend_count(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count friends',
      one: '1 friend',
    );
    return '$_temp0';
  }

  @override
  String get friend_noName => 'Someone without a name';

  @override
  String get friend_loadFailed => 'Couldn\'t load your friends';

  @override
  String get friend_emptyTitle => 'Invite a friend to record together';

  @override
  String get friend_emptyBody =>
      'Cheer on each other\'s streaks and keep recording every day';

  @override
  String get friend_invite => 'Invite a friend';

  @override
  String friend_inviteText(String code) {
    return 'Join me on Perch Care! In the app, open the Profile tab, tap \"Add friend\" and enter my friend code: $code';
  }

  @override
  String get friend_find => 'Find by friend code';

  @override
  String get friend_add => 'Add friend';

  @override
  String friend_myCode(String code) {
    return 'Friend code $code';
  }

  @override
  String friend_myCodeBar(String code) {
    return 'My friend code · $code';
  }

  @override
  String get friend_copy => 'Copy';

  @override
  String get friend_copyCode => 'Copy friend code';

  @override
  String get friend_codeCopied => 'Friend code copied';

  @override
  String get friend_codeLoadFailed => 'Couldn\'t load your friend code';

  @override
  String get friend_changeCode => 'Change my code';

  @override
  String get friend_changeCodeTitle => 'Change your friend code?';

  @override
  String get friend_changeCodeBody =>
      'People can no longer find you with the current code. Your friends stay as they are.';

  @override
  String get friend_changeCodeConfirm => 'Change';

  @override
  String get friend_codeChanged => 'Your friend code has changed';

  @override
  String get friend_changeCodeLimit =>
      'You can\'t change it again today. Please try tomorrow';

  @override
  String get friend_codeLabel => 'Friend code';

  @override
  String get friend_codeHint => 'Enter the 4 letters or numbers after PERCH-';

  @override
  String get friend_clear => 'Clear';

  @override
  String get friend_searchResult => 'Result';

  @override
  String get friend_notFound =>
      'No one was found with this code. Please check it again';

  @override
  String get friend_searchLimit => 'Too many searches. Please try again later';

  @override
  String get friend_searchFailed =>
      'Couldn\'t search. Check your connection and try again';

  @override
  String get friend_searchSelf => 'This is your own code';

  @override
  String get friend_searchAlready => 'You are already friends';

  @override
  String get friend_requested => 'Request sent';

  @override
  String friend_requestSent(String name) {
    return 'Friend request sent to $name';
  }

  @override
  String friend_requestReceived(String name) {
    return '$name sent you a friend request';
  }

  @override
  String get friend_requests => 'Friend requests';

  @override
  String get friend_accept => 'Accept';

  @override
  String get friend_decline => 'Decline';

  @override
  String friend_accepted(String name) {
    return 'You and $name are now friends';
  }

  @override
  String get friend_declined => 'Request declined';

  @override
  String get friend_requestGone =>
      'This request was already answered or is gone';

  @override
  String get friend_limit => 'One of you can\'t add more friends';

  @override
  String get friend_actionFailed => 'That didn\'t go through. Please try again';

  @override
  String get friend_block => 'Block';

  @override
  String friend_blockTitle(String name) {
    return 'Block $name?';
  }

  @override
  String get friend_blockBody =>
      'The request is declined, and neither of you can find or add the other. They won\'t be told.';

  @override
  String get friend_blocked => 'Blocked';

  @override
  String friend_blockedCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count blocked people',
      one: '1 blocked person',
    );
    return '$_temp0';
  }

  @override
  String get friend_blockedTitle => 'Blocked people';

  @override
  String get friend_unblock => 'Unblock';

  @override
  String get friend_streak => 'Streak';

  @override
  String friend_days(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get friend_state => 'Status';

  @override
  String get friend_stateStable => 'Stable';

  @override
  String get friend_stateChanged => 'Changed';

  @override
  String get friend_stateUnknown => 'Not known yet';

  @override
  String get friend_shareNotice =>
      'Friends only see your streak, whether you recorded today and your general status';

  @override
  String get friend_acceptNotice =>
      'If you accept, you will see each other\'s streak, whether you recorded today and general status';

  @override
  String get friend_gone => 'This person isn\'t in your friends list';

  @override
  String get faq_friendQ => 'What can my friends see?';

  @override
  String get faq_friendA =>
      'Only your name, your streak, whether you recorded today and a general status (stable or changed). They can\'t see your birds\' names, weights, photos, notes or chats.';

  @override
  String deleteAccount_friends(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count friends',
      one: '1 friend',
    );
    return 'Connection with $_temp0';
  }

  @override
  String get deleteAccount_friendsDetail => 'Friend code included';

  @override
  String friend_countTogether(int count, int together) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count friends',
      one: '1 friend',
    );
    return '$_temp0 · $together together';
  }

  @override
  String get friend_togetherStart => 'Start a streak together';

  @override
  String get friend_togetherRule => 'It grows only on days you both record';

  @override
  String friend_togetherAsked(String name) {
    return 'You asked $name to keep a streak together';
  }

  @override
  String get friend_togetherWaiting => 'Request sent · Waiting for an answer';

  @override
  String friend_togetherReceived(String name) {
    return '$name wants to keep a streak together';
  }

  @override
  String get friend_togetherReceivedShort => 'Wants to keep a streak together';

  @override
  String friend_togetherStarted(String name) {
    return 'You and $name started a streak together';
  }

  @override
  String get friend_togetherOn => 'Keeping a streak together';

  @override
  String friend_togetherDay(int count) {
    return 'Day $count together';
  }

  @override
  String friend_togetherDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0 together';
  }

  @override
  String get friend_poke => 'Poke';

  @override
  String get friend_cheer => 'Cheer';

  @override
  String friend_poked(String name) {
    return 'You poked $name';
  }

  @override
  String get friend_cheered => 'Cheer sent';

  @override
  String get friend_oncePerDay => 'You can poke and cheer once a day each';

  @override
  String friend_recordedToday(String name) {
    return '$name already recorded today';
  }

  @override
  String get friend_greeting => 'Say hello';

  @override
  String get friend_greetingText =>
      'How have you been? I was wondering how you and your bird are doing.';

  @override
  String get friend_more => 'More';

  @override
  String get friend_unfriend => 'Remove friend';

  @override
  String friend_unfriendTitle(String name) {
    return 'Remove $name from your friends?';
  }

  @override
  String get friend_unfriendBody =>
      'You will no longer see each other\'s streak.';

  @override
  String get friend_unfriendBodyTogether =>
      'You will no longer see each other\'s streak, and your streak together ends.';

  @override
  String get friend_unfriendConfirm => 'Remove';

  @override
  String get friend_unfriended => 'Friend removed';

  @override
  String get friend_blockFriendBody =>
      'They are removed from your friends, and neither of you can find or add the other. They won\'t be told.';

  @override
  String streak_togetherFriends(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count friends',
      one: '1 friend',
    );
    return '$_temp0 together';
  }

  @override
  String get deleteAccount_friendsTogether => 'Streaks together included';

  @override
  String get emergency_button => 'Emergency';

  @override
  String get emergency_title => 'Is this an emergency?';

  @override
  String get emergency_body =>
      'If your bird seems to be in trouble, don\'t wait for an answer here. Call a bird clinic right away.';

  @override
  String get emergency_callBefore =>
      'Even an open clinic may not see birds. Call before you go and ask if they can see your bird now.';

  @override
  String get hospital_emergency => 'Emergency';

  @override
  String hospital_emergencyCount(int count) {
    return 'Confirmed night bird care only · $count';
  }

  @override
  String get hospital_emergencyNoneTitle =>
      'No clinic is confirmed to treat birds at night yet';

  @override
  String get hospital_emergencyNoneHereTitle =>
      'No clinic here is confirmed to treat birds at night';

  @override
  String get hospital_emergencyNoneBody =>
      'Call the clinics below first and ask if they can see your bird now. Even a clinic with \"24\" in its name is not confirmed to treat birds at night.';

  @override
  String get hospital_emergencyNoPhones =>
      'We don\'t have any phone numbers yet either. See all clinics and look up their numbers on the map.';

  @override
  String hospital_emergencySeeConfirmed(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'See all $count confirmed clinics',
      one: 'See the 1 confirmed clinic',
    );
    return '$_temp0';
  }

  @override
  String hospital_callFirstTitle(int count) {
    return 'Clinics to call first · $count';
  }

  @override
  String get hospital_callFirstElsewhere =>
      'We don\'t have phone numbers for clinics in this area. These are in other regions, nearest first.';

  @override
  String get hospital_showAll => 'See all clinics';

  @override
  String get hospital_hospitalOpenOnly =>
      'Clinic is open · call to ask if they see birds';

  @override
  String hospital_nightConfirmedOn(String date) {
    return 'Night bird care confirmed · $date';
  }

  @override
  String hospital_nightOutdated(String date) {
    return 'Night bird care was last confirmed $date and needs checking again';
  }

  @override
  String hospital_listFrom(String time) {
    return 'List from $time';
  }

  @override
  String hospital_listRefreshing(String time) {
    return 'List from $time · updating';
  }

  @override
  String hospital_listOutdated(String time) {
    return 'List from $time. We couldn\'t update it, so numbers or hours may have changed.';
  }

  @override
  String hospital_outdated(String date) {
    return 'Confirmed a while ago · call to check (confirmed $date)';
  }

  @override
  String get hospital_outdatedBody =>
      'Bird care, the phone number or hours may have changed since then. Call to check that they treat birds before you go.';

  @override
  String get hospital_hoursOutdated =>
      'These hours were checked a while ago and may have changed';

  @override
  String get hospital_phoneOutdated =>
      'This number was checked a while ago and may have changed';

  @override
  String get graph_periodLabel => 'Graph period';

  @override
  String get graph_week => 'Week';

  @override
  String get graph_month => 'Month';

  @override
  String get graph_all => 'All';

  @override
  String graph_dates(String start, String end) {
    return '$start – $end';
  }

  @override
  String graph_datesSpoken(String start, String end) {
    return '$start to $end';
  }

  @override
  String graph_recorded(int total, int days) {
    return '$days of $total days recorded';
  }

  @override
  String graph_weightTotal(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days of weight records for $name',
      one: '1 day of weight records for $name',
    );
    return '$_temp0';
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
    return 'Weight graph, $dates, $recorded. First $first g, last $last g, lowest $low g, highest $high g';
  }

  @override
  String get graph_weightEmpty => 'No weight was recorded in this period';

  @override
  String graph_foodAverage(int days, String grams) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: 'Daily average ${grams}g over the $days days with an eaten amount',
      one: '${grams}g on the 1 day with an eaten amount',
    );
    return '$_temp0';
  }

  @override
  String graph_foodUnknown(int days) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days with an unknown eaten amount are left out',
      one: '1 day with an unknown eaten amount is left out',
    );
    return '$_temp0';
  }

  @override
  String get graph_foodOnlyUnknown =>
      'Only served amounts were recorded in this period, so the eaten amount is unknown';

  @override
  String get graph_foodEmpty => 'No food was recorded in this period';

  @override
  String get graph_foodLoading => 'Loading food records';

  @override
  String get graph_foodFailed => 'Couldn\'t load all food records';

  @override
  String graph_foodSpoken(
    String dates,
    String summary,
    String low,
    String high,
  ) {
    return 'Food graph, $dates. $summary. Lowest day $low g, highest day $high g';
  }

  @override
  String graph_foodSpokenShort(String dates, String summary) {
    return 'Food graph, $dates. $summary';
  }

  @override
  String graph_needForTrend(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more records',
      one: '1 more record',
    );
    return '$_temp0 to see the weight trend';
  }

  @override
  String graph_left(int count) {
    return '$count left · several weigh-ins in a day count as one';
  }

  @override
  String graph_reference(String range) {
    return 'Adult reference weight $range';
  }

  @override
  String graph_referenceTitle(String breed) {
    return 'About the $breed reference weight';
  }

  @override
  String get graph_thisBreed => 'breed';

  @override
  String graph_referenceBody(String range) {
    return 'This is the weight range considered suitable for adults of the same breed ($range). It comes from Perch Care\'s breed weight table and has not been reviewed by a vet yet. The right weight can differ with sex and natural build, so please use it together with your vet\'s advice.';
  }

  @override
  String get graph_referenceGrowing =>
      'Growing birds are not compared with the adult reference weight';

  @override
  String get graph_referenceNone =>
      'No reference weight is shown because the breed is unknown or not in our breed table';

  @override
  String get graph_referenceReview =>
      'The reference weight for this breed is being checked, so it is not shown yet';

  @override
  String get graph_referenceAge =>
      'Add a birthday or approximate age to see the reference weight for adult birds';

  @override
  String get accuracy_title => 'Analysis accuracy';

  @override
  String get accuracy_low => 'Low';

  @override
  String get accuracy_medium => 'Medium';

  @override
  String get accuracy_high => 'High';

  @override
  String get accuracy_veryHigh => 'Very high';

  @override
  String get accuracy_lowHint =>
      'Record weight for a few more days to raise it';

  @override
  String get accuracy_mediumHint => 'Keep recording weight to raise it further';

  @override
  String get accuracy_highHint => 'Recent weight records are building up well';

  @override
  String get accuracy_veryHighHint => 'Based on plenty of weight records';

  @override
  String get accuracy_meaning =>
      'How sufficient the records are, not how healthy your bird is';

  @override
  String get accuracy_waiting =>
      'Shown once your latest records reach the server';

  @override
  String get graph_weekly => 'The line shows weekly averages of recorded days';
}
