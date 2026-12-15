// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Hindi (`hi`).
class LHi extends L {
  LHi([String locale = 'hi']) : super(locale);

  @override
  String get appName => 'हाज़िरी';

  @override
  String get appNameNative => 'ਹਾਜ਼ਰੀ';

  @override
  String get tagline => 'वाहिगुरु के आगे अपनी हाज़री लगाएँ';

  @override
  String get actionContinue => 'आगे बढ़ें';

  @override
  String get actionNext => 'आगे';

  @override
  String get actionBack => 'पीछे';

  @override
  String get actionSkip => 'छोड़ें';

  @override
  String get actionSave => 'सहेजें';

  @override
  String get actionCancel => 'रद्द करें';

  @override
  String get actionDone => 'हो गया';

  @override
  String get actionChange => 'बदलें';

  @override
  String get actionClose => 'बंद करें';

  @override
  String get actionAllow => 'अनुमति दें';

  @override
  String get actionNotNow => 'अभी नहीं';

  @override
  String get actionDownload => 'डाउनलोड';

  @override
  String get actionRemove => 'हटाएँ';

  @override
  String get actionEdit => 'बदलें';

  @override
  String get actionDelete => 'मिटाएँ';

  @override
  String get actionPause => 'रोकें';

  @override
  String get actionResume => 'फिर चालू';

  @override
  String get actionShowMore => 'और देखें';

  @override
  String get actionRead => 'पढ़ें';

  @override
  String get actionListen => 'सुनें';

  @override
  String get actionShareCard => 'कार्ड शेयर करें';

  @override
  String get actionStart => 'शुरू करें';

  @override
  String get actionOpenReader => 'पाठ खोलें';

  @override
  String get actionGotIt => 'समझ गया';

  @override
  String get actionRetry => 'फिर कोशिश करें';

  @override
  String get on => 'चालू';

  @override
  String get off => 'बंद';

  @override
  String get today => 'आज';

  @override
  String get tomorrow => 'कल';

  @override
  String get yesterday => 'बीता कल';

  @override
  String minutes(int count) {
    return '$count मिनट';
  }

  @override
  String minutesLeft(int count) {
    return '$count मिनट बाकी';
  }

  @override
  String nOfM(int n, int m) {
    return '$m में से $n';
  }

  @override
  String get navToday => 'आज';

  @override
  String get navNitnem => 'नितनेम';

  @override
  String get navSimran => 'सिमरन';

  @override
  String get navDiary => 'डायरी';

  @override
  String get navSettings => 'सेटिंग्स';

  @override
  String get slotAmritVela => 'अमृत वेला';

  @override
  String get slotEvening => 'शाम';

  @override
  String get slotBedtime => 'सोने से पहले';

  @override
  String get slotMorning => 'सुबह';

  @override
  String get slotMoreBanis => 'और बाणियाँ';

  @override
  String get chipWorksOffline => 'बिना इंटरनेट चलती है';

  @override
  String get chipNoLogin => 'कोई लॉगिन नहीं';

  @override
  String get chipNoAdsOnGurbani => 'गुरबाणी पर कोई विज्ञापन नहीं';

  @override
  String get setupLanguageTitle => 'अपनी भाषा चुनें';

  @override
  String get setupLanguagePunjabi => 'ਪੰਜਾਬੀ';

  @override
  String get setupLanguagePunjabiSub => 'Punjabi';

  @override
  String get setupLanguageHindi => 'हिन्दी';

  @override
  String get setupLanguageHindiSub => 'Hindi';

  @override
  String get setupLanguageEnglish => 'English';

  @override
  String get setupLanguageEnglishSub => 'English';

  @override
  String get setupReadingTitle => 'आप गुरबाणी कैसे पढ़ना पसंद करते हैं?';

  @override
  String get scriptGurmukhi => 'गुरमुखी';

  @override
  String get scriptDevanagari => 'देवनागरी';

  @override
  String get scriptRoman => 'रोमन';

  @override
  String get textSize => 'अक्षरों का आकार';

  @override
  String get textSizeLarge => 'बड़ा';

  @override
  String get elderMode => 'बड़े अक्षर';

  @override
  String get elderModeSub => 'बहुत बड़े अक्षर और बड़े बटन';

  @override
  String get versionsNote =>
      'बाणियों के रूप एसजीपीसी रहित मर्यादा के अनुसार हैं';

  @override
  String get setupRemindersTitle => 'हम आपको कब याद दिलाएँ?';

  @override
  String get setupRemindersBody =>
      'अपने-आप वाला ढंग आपके शहर के सूर्योदय-सूर्यास्त के अनुसार चलता है। अपना समय चुनने या याद बंद करने के लिए किसी भी समय पर टैप करें।';

  @override
  String get reminderAuto => 'अपने-आप';

  @override
  String get reminderMyTime => 'मेरा समय';

  @override
  String get reminderOff => 'याद बंद';

  @override
  String get reminderAutoBeforeSunrise => 'अपने-आप · सूर्योदय से पहले';

  @override
  String get reminderAutoAtSunset => 'अपने-आप · सूर्यास्त पर';

  @override
  String get reminderAutoFollowsSunrise => 'अपने-आप · सूर्योदय के अनुसार';

  @override
  String get reminderEveningBefore => 'एक दिन पहले शाम को';

  @override
  String get reminderGurpurabDays => 'गुरपुरब के दिन';

  @override
  String get reminderDailySimran => 'रोज़ाना सिमरन';

  @override
  String get allowOnTimeTitle => 'समय पर याद की अनुमति दें';

  @override
  String get allowOnTimeBody =>
      'एंड्रॉइड एक बार पूछता है, ताकि अमृत वेला की याद ठीक मिनट पर आए।';

  @override
  String get allowOnTimeGranted => 'समय पर याद की अनुमति है';

  @override
  String get allowOnTimeDenied => 'अभी नहीं — याद कुछ मिनट देर से आ सकती है';

  @override
  String get notificationRationale =>
      'याद दिखाने के लिए अनुमति चाहिए। और कुछ कभी नहीं भेजा जाता।';

  @override
  String usingCityForSun(String city) {
    return 'सूर्योदय-सूर्यास्त के लिए $city का उपयोग हो रहा है';
  }

  @override
  String get beginMyNitnem => 'मेरा नितनेम शुरू करें';

  @override
  String get audioNotInBuild => 'इस बाणी की आवाज़ अभी इस बिल्ड में नहीं है';

  @override
  String get audioNotInBuildSub =>
      'जपु जी साहिब का पाठ मौजूद है। बाकी बाणियों की रिकॉर्डिंग तैयार होने पर आएँगी।';

  @override
  String reminderSheetTitle(String bani) {
    return '$bani की याद';
  }

  @override
  String get reminderSheetSameTime => 'हर रोज़ वही समय';

  @override
  String reminderSheetAtSunsetToday(String time) {
    return 'सूर्यास्त पर · आज $time';
  }

  @override
  String reminderSheetBeforeSunriseToday(String time) {
    return 'सूर्योदय से पहले · आज $time';
  }

  @override
  String get reminderSheetRepeat => 'दोहराएँ';

  @override
  String get reminderSheetShowInMyDay => 'मेरे दिन में दिखाएँ';

  @override
  String get reminderSheetTurnOff => 'यह याद बंद करें';

  @override
  String get dayMon => 'सो';

  @override
  String get dayTue => 'मं';

  @override
  String get dayWed => 'बु';

  @override
  String get dayThu => 'गु';

  @override
  String get dayFri => 'शु';

  @override
  String get daySat => 'श';

  @override
  String get daySun => 'र';

  @override
  String get greeting => 'सत श्री अकाल जी';

  @override
  String get ctaStartNitnem => 'नितनेम शुरू करें';

  @override
  String ctaContinueBani(String bani) {
    return '$bani जारी रखें';
  }

  @override
  String ctaStartBani(String bani) {
    return '$bani शुरू करें';
  }

  @override
  String get ctaAllDone => 'आज का नितनेम पूरा';

  @override
  String arcBaniInProgress(String bani) {
    return '$bani चल रहा है';
  }

  @override
  String get arcMorningComplete => 'सुबह का नितनेम पूरा';

  @override
  String arcBaniAt(String bani, String time) {
    return '$bani $time बजे';
  }

  @override
  String get arcNothingYet => 'आज अभी कुछ शुरू नहीं हुआ';

  @override
  String simranTileProgress(int done, int total) {
    return '$total में से $done मिनट';
  }

  @override
  String get simranTileDone => 'आज हो गया ✓';

  @override
  String get helpSheetTitle => 'हाज़िरी कैसे काम करती है';

  @override
  String get helpTip1Title => 'आपकी हाज़री';

  @override
  String get helpTip1Body =>
      'नितनेम की कोई भी बाणी पढ़ें या पाँच मिनट नाम सिमरन करें, और आज की हाज़री लग जाती है।';

  @override
  String get helpTip2Title => 'आपके लक्ष्य';

  @override
  String get helpTip2Body =>
      'लक्ष्य वाले पन्ने पर दिन के पाठ और हर एक का समय चुनें। हाज़री उसी समय याद दिलाती है।';

  @override
  String get helpTip3Title => 'पाठ का पन्ना';

  @override
  String get helpTip3Body =>
      'मेरा नितनेम शुरू करें वहीं से खुलता है जहाँ आपने छोड़ा था। ਅ / अ / A से लिपि बदलें; Aa से अक्षरों का आकार, अर्थ और विश्राम; पाठ चलाकर साथ-साथ पढ़ें।';

  @override
  String get helpTip4Title => 'नाम सिमरन';

  @override
  String get helpTip4Body =>
      'सिमरन टैब पर मिनट चुनें और बैठें। ग्लोब दिखाता है कि आज संगत कहाँ-कहाँ बैठी है।';

  @override
  String get helpTip5Title => 'डायरी';

  @override
  String get helpTip5Body =>
      'हर दिन जब आप हाज़री लगाते हैं, आपकी लड़ी सहित इसी फ़ोन में रखा जाता है।';

  @override
  String get helpTip6Title => 'संगत';

  @override
  String get helpTip6Body =>
      'किसी ग्रुप में जुड़कर एक लक्ष्य की ओर मिलकर पाठ करें। यह आपकी मर्ज़ी है; बाकी सब इसके बिना भी चलता है।';

  @override
  String get helpTip7Title => 'सीखें';

  @override
  String get helpTip7Body =>
      'आज वाले पन्ने पर एक साखी और गुरमत क्विज़ का विषय, और हर गुरपुरब के लिए सिख कैलेंडर।';

  @override
  String get helpAboutLink => 'बारे में और आभार';

  @override
  String get nitnemTitle => 'नितनेम';

  @override
  String get nitnemVersionLine => 'एसजीपीसी वाला रूप';

  @override
  String get nitnemAudioSavedOffline => 'आवाज़ फ़ोन में सहेजी है';

  @override
  String get nitnemAudioNotAvailable => 'इस बिल्ड में आवाज़ नहीं';

  @override
  String get nitnemPlayAll => 'सभी चलाएँ';

  @override
  String nitnemSectionSummary(int count, int minutes) {
    return '$count बाणियाँ · लगभग $minutes मिनट';
  }

  @override
  String nitnemYourTime(String time) {
    return 'आपका समय · $time';
  }

  @override
  String nitnemAtSunset(String time) {
    return 'सूर्यास्त पर · $time';
  }

  @override
  String nitnemResumeAt(String position) {
    return '$position तक';
  }

  @override
  String nitnemLineOf(int line, int total) {
    return 'पंक्ति $line / $total';
  }

  @override
  String get goalsSummaryCard => 'मेरे पाठ के संकल्प';

  @override
  String goalsSummaryLine(int done, int total) {
    return '$total में से $done आज पूरे';
  }

  @override
  String get goalsSetOne => 'पाठ का संकल्प रखें';

  @override
  String get baniNotInBuild => 'यह बाणी अभी इस बिल्ड में नहीं है';

  @override
  String get baniNotInBuildBody =>
      'हाज़िरी में पूरा जपु जी साहिब मौजूद है। बाकी बाणियाँ पाठ की जाँच के बाद आएँगी।';

  @override
  String get readerTextSettings => 'अक्षर सेटिंग';

  @override
  String get readerShowMeanings => 'अर्थ दिखाएँ';

  @override
  String get readerMeaningLanguage => 'अर्थों की भाषा';

  @override
  String get readerRomanUnder => 'गुरमुखी के नीचे रोमन';

  @override
  String get readerPauseMarks => 'विश्राम';

  @override
  String get readerPauseMarksSub => 'छोटे और बड़े विश्राम रंग में';

  @override
  String get readerLarivaar => 'लड़ीवार';

  @override
  String get readerLarivaarSub => 'शब्द जुड़े हुए, जैसे सरूप में';

  @override
  String get readerKeepScreenOn => 'पढ़ते समय स्क्रीन चालू रखें';

  @override
  String get readerFollowAudio => 'आवाज़ के साथ चलें';

  @override
  String get readerFollowAudioSub => 'पंक्ति रोशन करें और पाठ के साथ चलें';

  @override
  String get readerShortPause => 'छोटा विश्राम';

  @override
  String get readerLongPause => 'बड़ा विश्राम';

  @override
  String readerMeaningLabel(String language) {
    return 'अर्थ: $language';
  }

  @override
  String readerCommentaryExpand(String source) {
    return 'टीका ($source)';
  }

  @override
  String get readerCommentaryNote =>
      'फ़रीदकोट वाला टीका — ब्रज/साधुक्कड़ी हिन्दी का टीका, देवनागरी में बदला गया। यह पंक्ति का अनुवाद नहीं, व्याख्या है।';

  @override
  String readerCompleteTitle(String bani) {
    return '$bani पूरा हुआ';
  }

  @override
  String readerCompleteNext(String bani) {
    return 'आगे: $bani';
  }

  @override
  String get readerCompleteBackToNitnem => 'नितनेम पर वापस';

  @override
  String readerBackToPaath(int line) {
    return 'पाठ पर वापस · पंक्ति $line';
  }

  @override
  String get readerAutoScrollPaused => 'अपने-आप चलना रुका';

  @override
  String get readerFollowingAudio => 'आवाज़ के साथ चल रहा';

  @override
  String readerSourceCredit(String text, String meanings) {
    return 'पाठ: $text · अर्थ: $meanings';
  }

  @override
  String get langPunjabi => 'पंजाबी';

  @override
  String get langHindi => 'हिन्दी';

  @override
  String get langEnglish => 'अंग्रेज़ी';

  @override
  String get playerNowPlaying => 'अभी चल रहा';

  @override
  String get playerMorningNitnem => 'सुबह का नितनेम';

  @override
  String get playerUpNext => 'आगे';

  @override
  String get playerSpeed => 'रफ़्तार';

  @override
  String get playerSleepTimer => 'सोने का समय';

  @override
  String get diaryTitle => 'नितनेम डायरी';

  @override
  String diaryStreakDays(int count) {
    return 'लगातार $count दिन';
  }

  @override
  String get diaryStreakOne => 'लगातार 1 दिन';

  @override
  String get diaryStreakNone => 'जब मन करे शुरू करें';

  @override
  String get diaryGentleStreak => 'एक नरम लड़ी';

  @override
  String diaryGrace(int count) {
    return 'एक दिन छूट गया? रियायती दिन लड़ी बनाए रखते हैं। इस महीने $count बाकी हैं।';
  }

  @override
  String get diaryGraceLabel => 'रियायत';

  @override
  String get diaryFooter =>
      'इसी फ़ोन में रहता है। आपके गूगल खाते में बैकअप होता है।';

  @override
  String diaryTickTitle(String date) {
    return '$date';
  }

  @override
  String get diaryTickHint => 'इस दिन जो कुछ पूरा किया, उस पर निशान लगाएँ।';

  @override
  String get diaryTickTooOld => 'केवल आज और पिछले 7 दिन बदले जा सकते हैं।';

  @override
  String get diaryStatJapji => 'जपुजी';

  @override
  String get diaryStatSimran => 'सिमरन';

  @override
  String get simranTitle => 'रोज़ाना सिमरन';

  @override
  String get simranSubtitle => '5 शांत मिनट नाम सिमरन';

  @override
  String get simranWaheguru => 'वाहिगुरू';

  @override
  String simranLeftOf(String total) {
    return '$total में से बाकी';
  }

  @override
  String get simranEnd => 'समाप्त';

  @override
  String get simranBegin => 'शुरू करें';

  @override
  String simranRecent(int done, int total) {
    return 'पिछले $total दिनों में से $done दिन किया';
  }

  @override
  String get simranLoggedInDiary => 'डायरी में दर्ज';

  @override
  String get simranCompleteToast => 'सिमरन पूरा — डायरी में दर्ज हो गया';

  @override
  String get gurpurabTitle => 'गुरपुरब कैलेंडर';

  @override
  String get gurpurabTodayNanakshahi => 'आज · नानकशाही';

  @override
  String get gurpurabRemindersLine => 'हर दिन से एक शाम पहले और उस सुबह याद';

  @override
  String get gurpurabThisWeek => 'इस हफ़्ते';

  @override
  String get gurpurabComingUp => 'आने वाले';

  @override
  String get gurpurabFooter =>
      'तारीख़ें एसजीपीसी के कैलेंडर के अनुसार हैं। ये ऐप के साथ आती हैं और साल में एक बार बदलती हैं।';

  @override
  String get gurpurabNoData => 'इस तारीख़ के लिए कैलेंडर इस बिल्ड में नहीं है';

  @override
  String gurpurabNoDataBody(String from, String to) {
    return 'हाज़िरी में जंत्री का उतना हिस्सा है जितना मिला ($from से $to)। बाकी ऐप अपडेट में आएगा।';
  }

  @override
  String get gurpurabFilterAll => 'सभी दिन';

  @override
  String get gurpurabFilterGurpurabsOnly => 'केवल गुरपुरब';

  @override
  String get gurpurabNoneUpcoming => 'अगले 90 दिनों में कोई दिवस नहीं';

  @override
  String get goalsTitle => 'लक्ष्य';

  @override
  String goalsSubtitle(int done, int total) {
    return '$total में से $done आज पूरे';
  }

  @override
  String get goalsAdd => 'पाठ जोड़ें या बदलें';

  @override
  String get goalPlanTitle => 'आपका पाठ का दिन';

  @override
  String get goalPlanIntro =>
      'हर पाठ दिन में अपने समय पर है। लक्ष्य में जोड़ने के लिए छुएँ, निकालने के लिए फिर से छुएँ।';

  @override
  String get goalPlanAmritVela => 'अमृत वेला';

  @override
  String get goalPlanMorning => 'सुबह';

  @override
  String get goalPlanDaytime => 'दिन';

  @override
  String get goalPlanEvening => 'शाम';

  @override
  String get goalPlanChangeTime => 'याद दिलाने का समय बदलें';

  @override
  String get goalPlanReminderNote =>
      'याद दिलाना हमेशा चालू है। हर पाठ अपने सामान्य समय पर शुरू होता है; बदलने के लिए समय को छुएँ। पाठ हो जाने पर हाज़री चुप रहती है।';

  @override
  String goalPlanStart(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'लक्ष्य शुरू करें · दिन में $count पाठ',
      one: 'लक्ष्य शुरू करें · दिन में 1 पाठ',
    );
    return '$_temp0';
  }

  @override
  String goalPlanSave(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'लक्ष्य सहेजें · दिन में $count पाठ',
      one: 'लक्ष्य सहेजें · दिन में 1 पाठ',
    );
    return '$_temp0';
  }

  @override
  String get goalsFooter =>
      'संकल्प, गिनती और याद इसी फ़ोन में रहते हैं और आपकी डायरी में दिखते हैं।';

  @override
  String get goalsEmpty =>
      'अभी कोई संकल्प नहीं। संकल्प अतिरिक्त पाठ जारी रखने का एक शांत ढंग है।';

  @override
  String get goalRuleOnce => 'दिन में एक बार';

  @override
  String goalRuleTimes(int count) {
    return 'दिन में $count बार';
  }

  @override
  String goalRuleForDays(int days, int count) {
    return '$days दिनों के लिए · रोज़ $count अतिरिक्त पाठ';
  }

  @override
  String goalRuleUntil(String date) {
    return '$date तक';
  }

  @override
  String get goalStatusDone => 'आज हो गया';

  @override
  String goalStatusProgress(int done, int total) {
    return 'आज $total में से $done';
  }

  @override
  String goalStatusDay(int day, int total) {
    return 'दिन $day / $total · बाकी';
  }

  @override
  String get goalStatusComplete => 'संकल्प पूरा हुआ';

  @override
  String get goalFieldBani => 'बाणी';

  @override
  String get goalFieldTimes => 'दिन में कितनी बार';

  @override
  String goalFieldTimesHint(int minutes) {
    return 'हर बार लगभग $minutes मिनट';
  }

  @override
  String get goalFieldDuration => 'कितने समय के लिए';

  @override
  String get goalDurationEveryDay => 'हर दिन';

  @override
  String get goalDuration40Days => '40 दिन';

  @override
  String get goalDurationUntilDate => 'किसी तारीख़ तक';

  @override
  String get goalFieldReminder => 'याद';

  @override
  String get goalPause => 'संकल्प रोकें';

  @override
  String get goalDeleteConfirm =>
      'यह संकल्प मिटाएँ? इसकी गिनती डायरी में रहेगी।';

  @override
  String get settingsTitle => 'सेटिंग्स';

  @override
  String get settingsSectionLanguage => 'भाषा';

  @override
  String get settingsAppLanguage => 'ऐप की भाषा';

  @override
  String get settingsSectionReading => 'पढ़ना';

  @override
  String get settingsGurbaniScript => 'गुरबाणी की लिपि';

  @override
  String get settingsGurbaniScriptSub => 'पाठ में से भी कभी भी बदलें';

  @override
  String get settingsShowMeaningsSub => 'पंजाबी, हिन्दी या अंग्रेज़ी';

  @override
  String get settingsSectionAudio => 'आवाज़';

  @override
  String get settingsNitnemAudio => 'नितनेम की आवाज़';

  @override
  String get settingsSukhmaniAudio => 'सुखमनी साहिब की आवाज़';

  @override
  String get settingsSectionVersions => 'बाणियों के रूप';

  @override
  String get settingsSectionReminders => 'याद';

  @override
  String get settingsPaathGoals => 'पाठ के संकल्प';

  @override
  String get settingsPaathGoalsSub => 'हर संकल्प के लिए याद रखें';

  @override
  String settingsGoalsCount(int count) {
    return '$count संकल्प';
  }

  @override
  String get settingsOnTimeReminders => 'समय पर याद';

  @override
  String get settingsOnTimeAllowed => 'अनुमति है — याद ठीक मिनट पर आती है';

  @override
  String get settingsOnTimeNotAllowed =>
      'अनुमति नहीं — याद कुछ मिनट देर हो सकती है';

  @override
  String get settingsSunFor => 'सूर्योदय-सूर्यास्त इस शहर के लिए';

  @override
  String get settingsRemindersNotArriving => 'याद नहीं आ रही?';

  @override
  String get settingsSectionDisplay => 'दिखावट';

  @override
  String get settingsTheme => 'थीम';

  @override
  String get settingsThemeAuto => 'अपने-आप';

  @override
  String get settingsThemeLight => 'उजाला';

  @override
  String get settingsThemeDark => 'अँधेरा';

  @override
  String get settingsSectionDiary => 'डायरी';

  @override
  String get settingsBackup => 'गूगल खाते में बैकअप';

  @override
  String get settingsBackupSub => 'नए फ़ोन पर वापस आ जाता है';

  @override
  String get settingsSectionAbout => 'बारे में';

  @override
  String get settingsAboutCredits => 'बारे में और आभार';

  @override
  String get settingsAboutCreditsSub => 'पाठी, पाठ के स्रोत, अनुवाद';

  @override
  String get settingsPrivacy => 'निजता';

  @override
  String get settingsPrivacySub =>
      'गुरबाणी वाले पन्नों पर कोई विज्ञापन नहीं · कोई लॉगिन नहीं · बिना इंटरनेट चलती है';

  @override
  String get settingsCrashReports => 'क्रैश रिपोर्ट भेजें';

  @override
  String get settingsCrashReportsSub =>
      'जब कुछ गड़बड़ हो: ऐप में कहाँ, और फ़ोन का मॉडल व एंड्रॉइड वर्ज़न। आपका नाम, शहर या डायरी कभी नहीं।';

  @override
  String get settingsLicences => 'ओपन-सोर्स लाइसेंस';

  @override
  String settingsVersion(String version) {
    return 'हाज़िरी $version';
  }

  @override
  String get cityPickerTitle => 'अपना शहर चुनें';

  @override
  String get cityPickerSearch => 'शहर खोजें';

  @override
  String get cityPickerUseLocation => 'मेरी जगह का उपयोग करें';

  @override
  String get cityPickerNoResults => 'कोई शहर नहीं मिला।';

  @override
  String get cityPickerNote =>
      'केवल इसी फ़ोन पर, सूर्योदय-सूर्यास्त का हिसाब लगाने के लिए उपयोग होता है।';

  @override
  String get batteryHelpTitle => 'याद नहीं आ रही?';

  @override
  String get batteryHelpBody =>
      'कुछ फ़ोन बैटरी बचाने के लिए ऐप्स को पीछे चलने से रोक देते हैं। अगर याद देर से या गायब हो, तो हाज़िरी को पीछे चलने की अनुमति दें।';

  @override
  String get batteryHelpSamsung =>
      'सैमसंग: सेटिंग्स → बैटरी → Background usage limits → Sleeping apps में से हाज़िरी हटाएँ।';

  @override
  String get batteryHelpXiaomi =>
      'शाओमी/रेडमी: सेटिंग्स → Apps → हाज़िरी → Autostart चालू, और Battery saver → No restrictions।';

  @override
  String get batteryHelpVivo =>
      'वीवो/iQOO: सेटिंग्स → बैटरी → Background power consumption → हाज़िरी को अनुमति दें।';

  @override
  String get batteryHelpOppo =>
      'ओप्पो/रियलमी: सेटिंग्स → बैटरी → App battery usage → हाज़िरी → Allow background activity।';

  @override
  String get batteryHelpOnePlus =>
      'वनप्लस: सेटिंग्स → बैटरी → Battery optimisation → हाज़िरी → Don\'t optimise।';

  @override
  String get batteryHelpButton => 'बैटरी सेटिंग्स खोलें';

  @override
  String get aboutTitle => 'बारे में और आभार';

  @override
  String get aboutPurpose =>
      'हाज़िरी पंजाबी, हिन्दी और अंग्रेज़ी में एक मुफ़्त, बिना-इंटरनेट चलने वाली नितनेम ऐप है। गुरबाणी पर कोई विज्ञापन नहीं। कोई लॉगिन नहीं।';

  @override
  String get aboutCalendarSource => 'कैलेंडर';

  @override
  String get aboutCityData => 'शहरों का डेटा';

  @override
  String get aboutCalendarBody =>
      'SGPC नानकशाही कैलेंडर (जंत्री), नानकशाही 558, 2026–27। दिहाड़ों के नाम जंत्री के अनुसार अंग्रेज़ी में; जहाँ हैं, वहाँ पंजाबी में।';

  @override
  String get aboutCityDataBody =>
      'शहरों के नाम, निर्देशांक और समय-क्षेत्र ऐप में ही हैं और कभी कहीं नहीं भेजे जाते। दुनिया के शहर GeoNames (geonames.org) से हैं, CC BY 4.0।';

  @override
  String get aboutVicharBody =>
      'श्री गुरु ग्रंथ साहिब जी की पंक्तियाँ। पंजाबी अर्थ डेटासेट से; अंग्रेज़ी अर्थ पंजाबी का सरल रूप हैं।';

  @override
  String get aboutFonts => 'फ़ॉन्ट';

  @override
  String get aboutFontsBody =>
      'मुक्ता, बलू पाजी 2, प्लेअफ़ेअर डिस्प्ले, नोटो सेरिफ़ गुरमुखी और नोटो सेरिफ़ देवनागरी — SIL Open Font License।';

  @override
  String get aboutContact => 'संपर्क';

  @override
  String get aboutNoAudioYet =>
      'ऐप के साथ आई पाठ की रिकॉर्डिंग फ़ोन से ही चलती है, कभी स्ट्रीम नहीं होती।';

  @override
  String get privacyTitle => 'निजता';

  @override
  String get privacyBody =>
      'हाज़री में न कोई पासवर्ड है न साइन-इन। बाणी पढ़ना, सुनना, कैलेंडर देखना और डायरी लिखना — सब इसी फ़ोन पर होता है और बिना इंटरनेट चलता है।';

  @override
  String get notifChannelGoals => 'लक्ष्य के रिमाइंडर';

  @override
  String notifGurpurabTitle(String event) {
    return 'आज: $event';
  }

  @override
  String get notifActionStartNitnem => 'नितनेम शुरू करें';

  @override
  String get notifActionLater => 'बाद में';

  @override
  String get shareCardTitle => 'आज का विचार';

  @override
  String get shareCardFooter => 'हाज़िरी पर रोज़ाना पढ़ें';

  @override
  String get shareCardTruncated => '…हाज़िरी में पढ़ें';

  @override
  String get shareCardPreview => 'शेयर कार्ड की झलक';

  @override
  String get shareCardShare => 'शेयर करें';

  @override
  String get comingSoonShort => 'जल्द';

  @override
  String get audioIncluded => 'पाठ की आवाज़ शामिल है';

  @override
  String get audioIncludedSub =>
      'हर बाणी बिना इंटरनेट चलती है, पाठ साथ-साथ चलता है।';

  @override
  String get settingsAudioOnPhone => 'इसी फ़ोन में सहेजी है';

  @override
  String get aboutAudioHeading => 'पाठ की रिकॉर्डिंग';

  @override
  String get readerTapLineToSeek =>
      'पाठ वहीं से शुरू करने के लिए किसी भी पंक्ति पर टैप करें';

  @override
  String get readerLockControlsOff => 'लॉक-स्क्रीन नियंत्रण बंद हैं';

  @override
  String get readerLockControlsOffSub =>
      'सूचनाओं की अनुमति दें, फिर पाठ लॉक स्क्रीन से रोका जा सकेगा।';

  @override
  String get settingsLockScreenControls => 'लॉक-स्क्रीन नियंत्रण';

  @override
  String get settingsLockScreenAllowed =>
      'अनुमति है — फ़ोन लॉक होने पर चलाएँ और रोकें दिखते हैं';

  @override
  String get settingsLockScreenBlocked =>
      'अनुमति नहीं — हाज़री के लिए सूचनाएँ बंद हैं';

  @override
  String get actionStop => 'बंद करें';

  @override
  String get playerStillPlaying => 'अभी चल रहा है';

  @override
  String get vicharTitle => 'आज का विचार';

  @override
  String get vicharNative => 'ਅੱਜ ਦਾ ਵਿਚਾਰ';

  @override
  String get vicharSource => 'श्री गुरु ग्रंथ साहिब जी';

  @override
  String get vicharExplore => 'और देखें';

  @override
  String get vicharMeaningPa => 'पंजाबी में';

  @override
  String get vicharMeaningEn => 'अंग्रेज़ी में';

  @override
  String get vicharNone => 'इस बिल्ड में अभी विचार नहीं है';

  @override
  String vicharDayOf(int day, int total) {
    return '$total में से पंक्ति $day';
  }

  @override
  String get goalsEmptyTitle => 'रोज़ का लक्ष्य रखें';

  @override
  String get goalsEmptyBody =>
      'बाणी चुनें और बताएँ कि दिन में कितनी बार पढ़नी है। आपके लक्ष्य यहाँ उसी समय दिखेंगे जो आपने रखा है।';

  @override
  String get errorGeneric => 'कुछ गलत हो गया।';

  @override
  String get errorContentDb =>
      'ऐप के साथ आई सामग्री नहीं खुल सकी। हाज़िरी फिर इंस्टॉल करने से ठीक हो जाएगा।';

  @override
  String get calendarKindPrakash => 'प्रकाश';

  @override
  String get calendarKindGurgaddi => 'गुरगद्दी';

  @override
  String get calendarKindJotiJot => 'ज्योति जोत';

  @override
  String get calendarKindShaheedi => 'शहीदी';

  @override
  String get calendarKindJorMela => 'जोड़ मेला';

  @override
  String get calendarKindBirth => 'जन्म दिवस';

  @override
  String get calendarKindHistorical => 'ऐतिहासिक';

  @override
  String get calendarKindFestival => 'त्योहार';

  @override
  String get calendarKindSpecial => 'दिवस';

  @override
  String get calendarKindSangrand => 'संगरांद';

  @override
  String get calendarKindPuranmashi => 'पूरनमाशी';

  @override
  String get calendarKindMasya => 'मस्या';

  @override
  String get gurpurabSupplementary => 'क्रॉस-चेक, SGPC सूची में नहीं';

  @override
  String get sangatSheetTitle => 'संगत से जुड़ें';

  @override
  String get sangatSheetBody =>
      'हाज़री इसके बिना भी पूरी चलती है। यह संगत जोड़ता है।';

  @override
  String get sangatPerkSee => 'देखें कौन पाठ कर रहा है';

  @override
  String get sangatPerkSeeSub => 'आपका परिवार, आपकी संगत, सारा जगत';

  @override
  String get sangatPerkGoal => 'साझे संकल्प में जुड़ें';

  @override
  String get sangatPerkGoalSub => 'समूह का पाठ, एक साथ गिना जाता';

  @override
  String get sangatPerkDiary => 'अपनी डायरी सुरक्षित रखें';

  @override
  String get sangatPerkDiarySub => 'फ़ोन बदलने पर वापस आ जाती है';

  @override
  String get sangatSetUp => 'शुरू करें — कुछ सेकंड लगते हैं';

  @override
  String get sangatNotNow => 'अभी नहीं';

  @override
  String get sangatNoAds =>
      'कोई पासवर्ड नहीं · कोई विज्ञापन नहीं · आपका पाठ आपके फ़ोन में रहता है';

  @override
  String get sangatBannerTitle => 'संगत से जुड़ें';

  @override
  String get sangatBannerBody =>
      'देखें आपके साथ दुनिया भर में कौन पाठ कर रहा है';

  @override
  String get sangatBannerTime => 'कुछ सेकंड लगते हैं';

  @override
  String get sangatBannerCta => 'शुरू करें';

  @override
  String get sangatProfileTitle => 'संगत से जुड़ें';

  @override
  String get sangatProfileSub => 'ताकि आपका पाठ औरों के साथ गिना जाए';

  @override
  String get sangatFieldName => 'आपका नाम';

  @override
  String get sangatFieldEmail => 'ईमेल';

  @override
  String get sangatFieldEmailHint =>
      'फ़ोन बदलने पर आपकी संगत इसी से वापस आती है। ऐप में और कोई इसे नहीं देखता।';

  @override
  String get sangatFieldPhone => 'फ़ोन';

  @override
  String get sangatFieldPhoneHint => 'नंबर जोड़ें';

  @override
  String get sangatFieldCity => 'शहर';

  @override
  String get sangatFieldCityHint =>
      'सिमरन के गोले पर एक बिंदु के रूप में दिखता है, इससे अधिक कुछ नहीं।';

  @override
  String get sangatOptional => 'वैकल्पिक';

  @override
  String get sangatNoPasswordEver =>
      'कोई पासवर्ड बनाना या याद रखना नहीं, और कभी नहीं होगा। जारी रखें दबाते ही आप संगत में हैं।';

  @override
  String get sangatContinue => 'जारी रखें';

  @override
  String get sangatWhatWeStore => 'हम क्या रखते हैं और क्यों';

  @override
  String get sangatNeedName => 'कृपया अपना नाम लिखें';

  @override
  String get sangatNeedEmail => 'कृपया ईमेल पता लिखें';

  @override
  String get sangatBadEmail => 'यह ईमेल पते जैसा नहीं लगता';

  @override
  String get sangatNeedCity => 'कृपया अपना शहर लिखें';

  @override
  String get sangatUnavailable =>
      'संगत तक नहीं पहुँच सके। आपका पाठ इस फ़ोन में सुरक्षित है — सिग्नल आने पर फिर कोशिश करें।';

  @override
  String get sangatEmailInUse => 'इस ईमेल से पहले ही हाज़री खाता है';

  @override
  String get sangatJoined => 'आप संगत में हैं';

  @override
  String get sangatRefused =>
      'गड़बड़ हमारी तरफ़ है, आपकी तरफ़ नहीं। आपका पाठ इस फ़ोन में सुरक्षित है।';

  @override
  String get sangatBusy =>
      'बहुत बार कोशिश हो गई। कुछ मिनट रुककर नया लिंक माँगें — आपका सिग्नल ठीक है।';

  @override
  String sangatFailed(String code) {
    return 'हमारी तरफ़ कुछ गड़बड़ हो गई ($code)। आपका पाठ इस फ़ोन पर सुरक्षित है।';
  }

  @override
  String get accountTitle => 'आपका खाता';

  @override
  String get accountEmail => 'ईमेल';

  @override
  String accountOpenedWith(String route) {
    return 'खुला: $route';
  }

  @override
  String get accountPhone => 'फ़ोन';

  @override
  String get accountCity => 'शहर';

  @override
  String get accountNotAdded => 'नहीं जोड़ा';

  @override
  String get accountVerified => 'पुष्टि हो गई';

  @override
  String get accountNotVerified => 'पुष्टि बाकी';

  @override
  String get accountVerifyTitle => 'अपनी पुष्टि पूरी करें';

  @override
  String get accountVerifyBody =>
      'आपका खाता दोनों हालात में चलता है। ईमेल की पुष्टि ही इसे फ़ोन बदलने पर वापस लाती है।';

  @override
  String get accountVerifyCta => 'मेरी ईमेल की पुष्टि करें';

  @override
  String get accountSafeTitle => 'आपकी संगत सुरक्षित है';

  @override
  String get accountSafeBody =>
      'किसी भी फ़ोन पर इस ईमेल से दाखिल हों और आपके समूह, संकल्प और डायरी वापस आ जाएँगे।';

  @override
  String get accountSignOut => 'इस फ़ोन से बाहर आएँ';

  @override
  String get accountSignOutWarn =>
      'आपके खाते की अभी पुष्टि नहीं हुई, इसलिए बाहर आने पर यह खो जाएगा। पहले ईमेल की पुष्टि करें।';

  @override
  String get accountSignOutConfirm => 'फिर भी बाहर आएँ';

  @override
  String get accountSectionYou => 'आप';

  @override
  String get accountJoinedFirst =>
      'अपना खाता यहाँ देखने के लिए संगत से जुड़ें।';

  @override
  String get verifyTitle => 'ईमेल की पुष्टि करें';

  @override
  String get verifyCheckInbox => 'अपनी ईमेल देखें';

  @override
  String verifySentTo(String email) {
    return 'हमने $email पर एक लिंक भेजा है। उसे दबाएँ और इस फ़ोन की पुष्टि हो जाएगी।';
  }

  @override
  String get verifySend => 'लिंक भेजें';

  @override
  String get verifySendAgain => 'दोबारा भेजें';

  @override
  String get verifySent =>
      'भेज दिया। आने में एक मिनट लग सकता है — न मिले तो स्पैम फ़ोल्डर देखें।';

  @override
  String get verifyWrongAddress => 'ग़लत पता?';

  @override
  String get verifyChangeIt => 'इसे बदलें और हम नया लिंक भेजेंगे';

  @override
  String get verifyUntilThen =>
      'जब तक यह नहीं होता, आपके समूह और संकल्प सिर्फ़ इसी फ़ोन में रहते हैं, और फ़ोन बदलने पर वापस नहीं आ सकते।';

  @override
  String get verifyLater => 'यह बाद में करें';

  @override
  String get verifyDoneTitle => 'आपकी ईमेल पक्की हो गई';

  @override
  String get verifyDoneBody => 'नए फ़ोन पर यही पता आपका खाता वापस ला सकता है।';

  @override
  String get sangatTitle => 'संगत';

  @override
  String get sangatCreateOrJoin => 'बनाएँ या जुड़ें';

  @override
  String get sangatWorldwide => 'दुनिया भर की संगत';

  @override
  String get sangatYourGroups => 'आपके ग्रुप';

  @override
  String get sangatCanJoin => 'जिनसे आप जुड़ सकते हैं';

  @override
  String get sangatSeeAll => 'सभी देखें';

  @override
  String get sangatJoinGroup => 'जुड़ें';

  @override
  String get sangatHaveLink => 'लिंक है? ग्रुप से जुड़ें';

  @override
  String get sangatNoGroupsYet =>
      'आप संगत से जुड़े हैं, पर अभी किसी ग्रुप में नहीं। अपने परिवार का ग्रुप बनाएँ, या नीचे किसी से जुड़ें।';

  @override
  String get sangatNotJoinedTitle =>
      'संगत वह जगह है जहाँ पाठ मिलकर गिना जाता है';

  @override
  String get groupKindFamily => 'पारिवारिक ग्रुप';

  @override
  String get groupKindSangat => 'संगत';

  @override
  String get groupKindCircle => 'सिमरन मंडली';

  @override
  String groupMembers(int count) {
    return '$count लोग';
  }

  @override
  String get groupNoGoalYet => 'अभी कोई साझा संकल्प नहीं';

  @override
  String groupProgress(String done, String target, String unit) {
    return '$target में से $done $unit';
  }

  @override
  String get unitPaath => 'पाठ';

  @override
  String get unitMinutes => 'मिनट';

  @override
  String get groupGone => 'वह ग्रुप अब मौजूद नहीं है';

  @override
  String get groupCreateTitle => 'ग्रुप बनाएँ';

  @override
  String get groupWhatKind => 'किस तरह का';

  @override
  String get groupKindFamilySub => 'जिनके साथ आप रहते या बात करते हैं';

  @override
  String get groupKindSangatSub => 'गुरुद्वारा या कोई बड़ी संगत';

  @override
  String get groupKindCircleSub => 'पाठ नहीं, मिनट गिने जाते हैं';

  @override
  String get groupNameLabel => 'ग्रुप का नाम';

  @override
  String get groupNameHint =>
      'ग्रुप के लोग यह देखते हैं। जब चाहें बदल सकते हैं।';

  @override
  String get groupNeedName => 'ग्रुप का नाम लिखें';

  @override
  String get groupWhoCanFind => 'कौन ढूँढ सकता है';

  @override
  String get groupPrivate => 'निजी — सिर्फ़ जिन्हें आप लिंक भेजें';

  @override
  String get groupPrivateSub => 'तुरंत चालू';

  @override
  String get groupListed => 'संगत में दिखाया — कोई भी ढूँढ सकता है';

  @override
  String get groupListedSub => 'दिखाने से पहले जाँचा जाता है';

  @override
  String get groupListedNote =>
      'दिखाए गए ग्रुप का नाम वे लोग भी देखते हैं जो आपको नहीं जानते, इसलिए दिखाने से पहले हम उसे पढ़ते हैं — आमतौर पर उसी दिन। निजी ग्रुप तुरंत चालू हो जाते हैं।';

  @override
  String get groupCreateCta => 'ग्रुप बनाएँ';

  @override
  String get groupCreated => 'आपका ग्रुप तैयार है';

  @override
  String get groupSharedGoal => 'साझा संकल्प';

  @override
  String get groupYou => 'आप';

  @override
  String get groupTheGroup => 'ग्रुप';

  @override
  String get groupStartPaath => 'पाठ शुरू करें';

  @override
  String get groupLogPaath => 'पाठ दर्ज करें';

  @override
  String get groupMembersTitle => 'सदस्य';

  @override
  String get groupInvite => 'बुलाएँ';

  @override
  String get groupReport => 'इस ग्रुप की शिकायत करें';

  @override
  String get groupAnonMember => 'एक सदस्य';

  @override
  String get groupYouSuffix => 'आप';

  @override
  String get groupAdmin => 'प्रबंधक';

  @override
  String get groupLogTitle => 'पाठ दर्ज करें';

  @override
  String get groupLogAdd => 'ग्रुप में जोड़ें';

  @override
  String get groupLogged => 'ग्रुप में जुड़ गया';

  @override
  String get groupLeave => 'यह ग्रुप छोड़ें';

  @override
  String get groupLeft => 'आपने ग्रुप छोड़ दिया';

  @override
  String get groupSetGoalTitle => 'साझा संकल्प';

  @override
  String get groupGoalWhat => 'ग्रुप क्या करेगा';

  @override
  String get groupGoalHowMany => 'मिलकर कितने';

  @override
  String get groupGoalByWhen => 'कब तक';

  @override
  String get groupGoalNoEnd => 'या कोई आख़िरी तारीख़ नहीं';

  @override
  String get groupGoalPickDate => 'दूसरी तारीख़ चुनें';

  @override
  String get groupGoalWillSee => 'ग्रुप यह देखेगा';

  @override
  String get groupGoalSet => 'संकल्प तय करें';

  @override
  String get groupGoalSaved => 'ग्रुप का संकल्प तय हो गया';

  @override
  String get groupGoalNeedTarget => 'कितने, यह चुनें';

  @override
  String get groupInviteTitle => 'बुलाएँ';

  @override
  String get groupInviteShareLink => 'यह लिंक साझा करें';

  @override
  String get groupInviteShare => 'लिंक साझा करें';

  @override
  String get groupInviteCopied => 'लिंक कॉपी हो गया';

  @override
  String get groupInviteRemove => 'हटाएँ';

  @override
  String get groupInviteStarted => 'यह ग्रुप आपने शुरू किया';

  @override
  String get groupJoinByLinkTitle => 'ग्रुप से जुड़ें';

  @override
  String get groupJoinByLinkBody =>
      'जो लिंक किसी ने भेजा है वह डालें, या उसके अंत वाला कोड।';

  @override
  String get groupJoinByLinkLabel => 'लिंक या कोड';

  @override
  String get groupJoinByLinkCta => 'जुड़ें';

  @override
  String get groupJoinedOne => 'आप ग्रुप में हैं';

  @override
  String get groupSimranSlug => 'सिमरन के मिनट';

  @override
  String get navSangat => 'संगत';

  @override
  String simranOthersHere(int count) {
    return '$count और';
  }

  @override
  String get simranOthersSub => 'आज साथ बैठे हैं';

  @override
  String get simranGlobeFirst => 'आज सबसे पहले आप हैं';

  @override
  String get simranGlobeTurn => 'गोले को हाथ से घुमाएँ';

  @override
  String get hazriMarked => 'आज की हाज़िरी लग गई';

  @override
  String get hazriNotYet => 'आज की हाज़िरी अभी नहीं लगी';

  @override
  String hazriMarkedAtWith(String time, String what) {
    return '$time बजे, $what के साथ';
  }

  @override
  String hazriMarkedAt(String time) {
    return '$time बजे लगी';
  }

  @override
  String get hazriHow => 'एक पाठ, या एक बार का सिमरन — हाज़िरी लग जाती है';

  @override
  String get hazriSimran => 'नाम सिमरन';

  @override
  String get hazriGoalsAllDone => 'आज के सभी संकल्प पूरे हुए';

  @override
  String get hazriSeeDiary => 'मेरी डायरी देखें';

  @override
  String get diaryHazriDot => 'हाज़िरी';

  @override
  String get diaryGoalsDot => 'संकल्प';

  @override
  String get diaryWhatYouDid => 'जो आपने पूरा किया';

  @override
  String get diaryNotYet => 'अभी नहीं';

  @override
  String get diaryHazriNote =>
      'एक पाठ हो या पाँच, या एक बार का सिमरन — हाज़िरी लग जाती है। गिनती वह है जो आपने किया, वह नहीं जो करना था।';

  @override
  String get restoreTitle => 'मेरा खाता वापस लाएँ';

  @override
  String get restoreBeenHere => 'आप पहले भी यहाँ आ चुके हैं';

  @override
  String get restoreThisAccount => 'यही खाता वापस लाएँ';

  @override
  String get restoreOr => 'या';

  @override
  String get restoreStartFresh => 'नया खाता शुरू करें';

  @override
  String get restoreStartFreshSub => 'पुराने में से कुछ साथ नहीं आएगा';

  @override
  String get restoreNothingSignedOut =>
      'वापस लाने से कहीं कुछ साइन-आउट नहीं होता। एक ही खाता एक से ज़्यादा फ़ोन पर रह सकता है।';

  @override
  String get restoreSendLink => 'मुझे लिंक भेजें';

  @override
  String get restorePasteLabel => 'ईमेल वाला लिंक यहाँ डालें';

  @override
  String get restorePasteHint =>
      'इसी फ़ोन पर ईमेल खोलें, पूरा लिंक कॉपी करें और यहाँ डालें।';

  @override
  String restoreDone(int count) {
    return '$count प्रविष्टियाँ वापस आईं';
  }

  @override
  String get restoreDiaryNote =>
      'डायरी तभी वापस आती है जब सिंक चालू था। सिंक बंद हो तो ग्रुप और संकल्प रहते हैं, और डायरी उसी फ़ोन में रहती है जिसने लिखी थी।';

  @override
  String get restoreOpenToday => 'आज खोलें';

  @override
  String get linkProblemTitle => 'वह लिंक काम नहीं किया';

  @override
  String get linkUsedTitle => 'लिंक पहले ही इस्तेमाल हो चुका';

  @override
  String get linkUsedBody =>
      'यह लिंक एक फ़ोन को साइन-इन कर चुका है। हर लिंक एक बार चलता है और फिर बंद हो जाता है — इसी वजह से आगे भेजी गई ईमेल अंदर आने का रास्ता नहीं बनती।';

  @override
  String get linkExpiredTitle => 'लिंक की अवधि समाप्त';

  @override
  String get linkExpiredBody =>
      'लिंक एक घंटा चलते हैं। यह अपने आप ख़त्म हो गया — किसी ने इस्तेमाल नहीं किया।';

  @override
  String get linkWrongTitle => 'यह हमारा लिंक नहीं लगता';

  @override
  String get linkWrongBody =>
      'यह वह लिंक नहीं लगता जो हमने भेजा था। पूरा लिंक कॉपी करें, प्रश्नचिह्न के बाद वाला हिस्सा भी।';

  @override
  String get linkMismatchTitle => 'किसी और पते के लिए बना';

  @override
  String get linkMismatchBody =>
      'यह लिंक हमारा ही है और अब भी चलता है, पर यह ऊपर लिखे पते से अलग पते पर भेजा गया था। पता ठीक करें, या उसी पते पर आया लिंक पेस्ट करें — नया लिंक माँगने से कुछ नहीं होगा।';

  @override
  String get linkSendAnother => 'नया लिंक भेजें';

  @override
  String get linkWrongAddressNote =>
      'अगर इनमें से कोई भी आप नहीं थे, तो पुष्टि से पहले अपनी ईमेल बदलें। लिंक सिर्फ़ खाते वाले पते पर ही जाता है।';

  @override
  String get verifyConfirmed => 'आपकी ईमेल की पुष्टि हो गई';

  @override
  String get privacyDataTitle => 'निजता और मेरा डेटा';

  @override
  String get privacyOnPhoneOnly => 'सिर्फ़ इसी फ़ोन में';

  @override
  String get privacyPhoneDiary => 'आपकी डायरी और निरंतरता';

  @override
  String get privacyPhoneProgress => 'पढ़ने की जगह और संकल्प';

  @override
  String get privacyPhoneContent =>
      'हर बाणी, उसका पाठ और कैलेंडर (सुखमनी साहिब का पाठ एक बार डाउनलोड होता है, आपके बारे में कुछ भेजे बिना, फिर फ़ोन में रहता है)';

  @override
  String get privacyShowMyName => 'ग्रुपों में मेरा नाम दिखाएँ';

  @override
  String get privacyShowMyNameSub => 'बंद हो तो “एक सदस्य” दिखाई देता है';

  @override
  String get privacyDownload => 'जो कुछ हमारे पास है, सब डाउनलोड करें';

  @override
  String get privacyDownloadSub => 'एक फ़ाइल जो आप रख और पढ़ सकते हैं';

  @override
  String get privacyDelete => 'मेरा खाता और डेटा मिटाएँ';

  @override
  String get privacyDeleteSub => 'आपकी डायरी इसी फ़ोन में रहेगी';

  @override
  String get privacyDeleteConfirm =>
      'जो संगत के पास है, सब मिटा दें? आपके ग्रुप, आपकी गिनती और खाता चले जाएँगे। इस फ़ोन में कुछ नहीं छेड़ा जाएगा।';

  @override
  String get privacyDeleteDo => 'मिटा दें';

  @override
  String get privacyDeleted => 'आपका खाता और उसका डेटा मिट गया';

  @override
  String get libraryTitle => 'विचार';

  @override
  String get librarySubtitle => 'पढ़ें, और ढूँढें';

  @override
  String get librarySearchHint => 'लेख, गुरुद्वारे, बाणियाँ ढूँढें…';

  @override
  String get libraryKindArticle => 'लेख';

  @override
  String get libraryKindGurdwara => 'गुरुद्वारे';

  @override
  String get libraryKindGuru => 'गुरु साहिबान';

  @override
  String get libraryKindBani => 'बाणियाँ';

  @override
  String get libraryKindDay => 'सिख दिवस';

  @override
  String get libraryMoreToRead => 'और पढ़ने के लिए';

  @override
  String libraryMinutes(int count) {
    return '$count मिनट का पाठ';
  }

  @override
  String get libraryNeedsConnection =>
      'विचार वेबसाइट से आता है। पहली बार इसे इंटरनेट चाहिए; उसके बाद आख़िरी कॉपी आपके फ़ोन पर रहती है और बिना इंटरनेट के खुलती है, और इंटरनेट होने पर नई कॉपी ले ली जाती है।';

  @override
  String get libraryNothingMatches => 'इससे अभी कुछ नहीं मिलता';

  @override
  String get libraryEmpty =>
      'यहाँ अभी कुछ नहीं है। विचार वेबसाइट पर लिखा जाता है और हर फ़ोन वही पढ़ता है, इसलिए यहाँ वही आएगा जो छापा गया है।';

  @override
  String get libraryOffline => 'कोई कनेक्शन नहीं';

  @override
  String get libraryClear => 'हटाएँ';

  @override
  String libraryResults(int count, String query) {
    return '“$query” के लिए $count नतीजे';
  }

  @override
  String get libraryCorrections =>
      'वेबसाइट से लिया गया। अगर यहाँ कुछ ग़लत है, वहाँ एक बार ठीक होता है और हर फ़ोन को ठीक दिखता है।';

  @override
  String get libraryOpen => 'खोलें';

  @override
  String get saakhiTitle => 'साखियाँ';

  @override
  String get saakhiLibrarySubtitle =>
      'सिख इतिहास की कहानियाँ, बच्चों के साथ पढ़ने और सुनने के लिए।';

  @override
  String get saakhiEmpty => 'इस फ़ोन पर अभी कोई साखी नहीं है।';

  @override
  String get saakhiSeeAll => 'सभी देखें';

  @override
  String get saakhiOfTheDay => 'आज की साखी';

  @override
  String get saakhiMore => 'और साखियाँ';

  @override
  String saakhiPages(int count) {
    return '$count पन्ने';
  }

  @override
  String saakhiMinutes(int count) {
    return '$count मिनट';
  }

  @override
  String get saakhiNarrationPunjabi => 'पंजाबी और अंग्रेज़ी आवाज़';

  @override
  String get saakhiNarrationEnglish => 'अंग्रेज़ी आवाज़';

  @override
  String get saakhiNarrationComing => 'आवाज़ जल्द आ रही है';

  @override
  String get saakhiPunjabiNarrationComing => 'पंजाबी आवाज़ जल्द आ रही है';

  @override
  String get saakhiListen => 'सुनें';

  @override
  String get saakhiRead => 'साखी पढ़ें';

  @override
  String get saakhiReadShort => 'पढ़ें';

  @override
  String saakhiPageOf(int page, int total) {
    return 'पन्ना $page / $total';
  }

  @override
  String get saakhiShare => 'साझा करें';

  @override
  String get saakhiGurbani => 'गुरबाणी';

  @override
  String saakhiAng(int ang) {
    return 'अंग $ang';
  }

  @override
  String saakhiSourceAng(String source, int ang) {
    return '$source · अंग $ang';
  }

  @override
  String get saakhiReadAgain => 'फिर से पढ़ें';

  @override
  String get saakhiTalkTogether => 'मिलकर बात करें';

  @override
  String get saakhiFavourite => 'पसंदीदा';

  @override
  String get saakhiPreviousPage => 'पिछला पन्ना';

  @override
  String get saakhiNextPage => 'अगला पन्ना';

  @override
  String get saakhiPlay => 'चलाएँ';

  @override
  String get saakhiPause => 'रोकें';

  @override
  String get saakhiShareTitle => 'यह साखी साझा करें';

  @override
  String get saakhiShareThisPage => 'यह पन्ना';

  @override
  String get saakhiShareWhole => 'पूरी साखी';

  @override
  String get saakhiCopyText => 'लिखत कॉपी करें';

  @override
  String get saakhiCopied => 'संदेश कॉपी हो गया।';

  @override
  String get saakhiShareEyebrow => 'साखी';

  @override
  String get saakhiShareBandTitle => 'पूरी साखी पढ़ें और सुनें';

  @override
  String saakhiShareBandSub(String site) {
    return 'हाज़री ऐप में, मुफ़्त · $site';
  }

  @override
  String saakhiShareMessage(String title, String blurb, String link) {
    return '$title: $blurb हाज़री ऐप में मुफ़्त: $link';
  }

  @override
  String get libraryShare => 'साझा करें';

  @override
  String libraryInDays(int count) {
    return '$count दिन में';
  }

  @override
  String get libraryNextInCalendar => 'कैलेंडर में आगे';

  @override
  String get libraryPrevious => 'पिछला';

  @override
  String get libraryNext => 'अगला';

  @override
  String get libraryInTheCalendar => 'कैलेंडर में';

  @override
  String get libraryHowItUnfolds => 'कथा कैसे घटी';

  @override
  String get syncTitle => 'सिंक';

  @override
  String get syncSubtitle => 'क्या होता है, और कब';

  @override
  String get syncStateSynced => 'सिंक हो गया';

  @override
  String get syncStateSyncedSub => 'सब कुछ अप टू डेट है';

  @override
  String get syncStateWaiting => 'कोई कनेक्शन नहीं';

  @override
  String get syncStateWaitingSub =>
      'चलते रहें — आपका पाठ इसी फ़ोन में सहेजा है और कनेक्शन आने पर चला जाएगा';

  @override
  String get syncStateWifi => 'वाई-फ़ाई का इंतज़ार';

  @override
  String get syncStateWifiSub =>
      'आपका पाठ इसी फ़ोन में सहेजा है। अभी भेजना है तो “सिर्फ़ वाई-फ़ाई पर” बंद करें।';

  @override
  String syncStateSending(int count) {
    return '$count दिन भेजे जा रहे हैं';
  }

  @override
  String get syncStateOff => 'सिंक बंद है';

  @override
  String get syncStateOffSub => 'आपकी डायरी सिर्फ़ इसी फ़ोन में है';

  @override
  String get syncWorksWithout =>
      'हाज़िरी बिना सिग्नल चलती है। सिंक सिर्फ़ यह तय करता है कि नए फ़ोन पर आपकी डायरी वापस आ सके या नहीं।';

  @override
  String get syncMyDiary => 'मेरी डायरी सिंक करें';

  @override
  String get syncWifiOnly => 'सिर्फ़ वाई-फ़ाई पर';

  @override
  String get syncWifiOnlySub => 'मोबाइल डेटा बचाता है';

  @override
  String get syncNow => 'अभी सिंक करें';

  @override
  String get syncNeedsAccount =>
      'पहले संगत से जुड़ें — खाते के बिना सिंक करने के लिए कोई जगह नहीं।';

  @override
  String get notifTitle => 'सूचनाएँ';

  @override
  String get menuTooltip => 'मेन्यू';

  @override
  String simranYouAndOthers(int count) {
    return 'आप और $count अन्य';
  }

  @override
  String get simranAreHereToday => 'आज यहाँ हैं';

  @override
  String simranCitiesToday(int count) {
    return 'आज $count शहर';
  }

  @override
  String get simranLegendYou => 'आप';

  @override
  String get simranLegendHere => 'आज यहाँ';

  @override
  String simranBeginMinutes(int count) {
    return 'सिमरन शुरू करें · $count मिनट';
  }

  @override
  String get simranTurnGlobeShort => 'गोले को हाथ से घुमाएँ';

  @override
  String readerLoggedInDiary(String time) {
    return 'आपकी डायरी में दर्ज · $time';
  }

  @override
  String get readerThisMarkedHazri =>
      'हाज़िरी इसी से लगी — आज सबसे पहले यही पूरा हुआ';

  @override
  String get readerStartAgain => 'फिर से शुरू करें';

  @override
  String get readerNextBani => 'अगली बाणी';

  @override
  String get goalsCardTitle => 'आपके संकल्प';

  @override
  String goalsDoneOf(int done, int total) {
    return '$total में से $done पूरे';
  }

  @override
  String get goalHowLong => 'हर बार कितनी देर';

  @override
  String get goalCustomMinutes => 'अपनी पसंद';

  @override
  String get goalSimranLoops =>
      'पाठ पाँच मिनट का है और इससे ज़्यादा के लिए हल्की मिश्रित आवाज़ के साथ दोहराया जाता है।';

  @override
  String get groupStartCounts =>
      'यहाँ से शुरू करेंगे तो पूरा होने पर संकल्प में गिना जाएगा';

  @override
  String get groupSetGoalCta => 'साझा संकल्प तय करें';

  @override
  String get groupChangeGoal => 'संकल्प बदलें';

  @override
  String get groupNoGoalMember => 'ग्रुप क्या करेगा, यह प्रबंधक तय करता है';

  @override
  String get groupNoGoalAdmin => 'तय करें कि ग्रुप मिलकर क्या करेगा, और कितना';

  @override
  String get groupInviteCode => 'या उन्हें यह कोड दें';

  @override
  String get groupInviteCodeHow =>
      'हाज़िरी में: संगत → लिंक है? ग्रुप से जुड़ें → कोड डालें। लिंक स्वयं वेबसाइट खोलता है, जो अभी बनी नहीं है।';

  @override
  String groupInviteShareText(String group, String code) {
    return '$group के साथ हाज़िरी पर जुड़ें।\n\nहाज़िरी खोलें → संगत → “लिंक है? ग्रुप से जुड़ें”, और यह कोड डालें:\n\n$code';
  }

  @override
  String get diarySubtitle => 'हर वह दिन जब आपकी हाज़िरी लगी';

  @override
  String get diaryStatHazriDays => 'हाज़िरी वाले दिन';

  @override
  String get diaryStatGoalsMet => 'संकल्प पूरे';

  @override
  String get diaryStatPaath => 'पाठ';

  @override
  String get diaryStatSimranMinutes => 'सिमरन के मिनट';

  @override
  String get diaryStatDaysInRow => 'लगातार दिन';

  @override
  String get diaryTickAnything => 'इस दिन जो भी पूरा किया, निशान लगाएँ';

  @override
  String diaryNotYetAt(String time) {
    return 'अभी नहीं · $time';
  }

  @override
  String get simranPaused => 'रुका हुआ';

  @override
  String get simranBrandDaily => 'रोज़ाना ';

  @override
  String get simranBrandName => 'सिमरन';

  @override
  String get simranKicker => 'एक साँस · एक दुनिया · एक वाहिगुरु';

  @override
  String get simranHeadlineOne => 'एक नाम।';

  @override
  String get simranHeadlineTwoLead => 'रौशन ';

  @override
  String get simranHeadlineTwoWord => 'दुनिया।';

  @override
  String get simranVerseOne => 'शांति भीतर लें, चिंता बाहर छोड़ें।';

  @override
  String get simranVerseTwoLead => 'हर साँस के साथ कहें ';

  @override
  String get simranVerseTwoWord => 'वाहिगुरु।';

  @override
  String get notifAv1Title => 'अमृत वेला';

  @override
  String notifAv1Body(String bani) {
    return 'दिन का सबसे शांत समय आ गया है। जब आप तैयार हों, $bani खुला है।';
  }

  @override
  String notifAv2Title(String name) {
    return 'सुप्रभात, $name';
  }

  @override
  String notifAv2Body(String city, String sunrise) {
    return '$city में सूर्योदय $sunrise बजे है। आपका नितनेम तैयार है।';
  }

  @override
  String get notifAv3Title => 'संगत जाग रही है';

  @override
  String get notifAv3Body => 'संगत के साथ अपनी हाज़री लगाएँ। अभी शुरू करें।';

  @override
  String notifAv4Title(int streak) {
    return 'आपकी हाज़िरी का दिन $streak';
  }

  @override
  String notifAv4Body(int streak) {
    return 'लगातार $streak दिन। आज की प्रतीक्षा है।';
  }

  @override
  String get notifAv5Title => 'दुनिया जागने से पहले';

  @override
  String notifAv5Body(String bani) {
    return 'दिन शुरू होने से पहले कुछ शांत पल। $bani बस एक टैप दूर है।';
  }

  @override
  String notifAv6Title(String weekday) {
    return '$weekday की आपकी हाज़री';
  }

  @override
  String get notifAv6Body =>
      'नितनेम या पाँच मिनट नाम सिमरन से आज की हाज़री लगाएँ।';

  @override
  String get notifAv7Title => 'दिन की शुरुआत वाहिगुरु के साथ';

  @override
  String get notifAv7Body => 'पहले नितनेम, बाकी सब बाद में। हाज़री खुली है।';

  @override
  String notifGoalBaniTitle(String bani) {
    return '$bani का समय';
  }

  @override
  String notifGoalSimranTitle(int minutes) {
    return 'आपके $minutes मिनट नाम सिमरन';
  }

  @override
  String get notifGoalSimranBody => 'एक टैप से टाइमर शुरू।';

  @override
  String get notifGurpurabBody => 'नितनेम और हाज़री के साथ दिन मनाएँ।';

  @override
  String notifRememberTitle(String event) {
    return 'आज हम याद करते हैं: $event';
  }

  @override
  String get notifRememberBody => 'नितनेम और हाज़री के साथ दिन शुरू करें।';

  @override
  String notifEventTitle(String event) {
    return 'आज: $event';
  }

  @override
  String get notifEventBody => 'नितनेम और हाज़री के साथ दिन शुरू करें।';

  @override
  String notifEveTitle(String event) {
    return 'कल: $event';
  }

  @override
  String notifEveRememberTitle(String event) {
    return 'कल हम याद करेंगे: $event';
  }

  @override
  String get notifEveBody => 'कल का दिन नितनेम और हाज़री के साथ शुरू करें।';

  @override
  String notifGoalsOpenBody(int open, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'आपके $total लक्ष्यों में से $open आज अभी बाकी हैं।',
      one: 'आज का आपका लक्ष्य अभी बाकी है।',
    );
    return '$_temp0';
  }

  @override
  String notifGoalDayOf(int day, int days) {
    return 'आपका लक्ष्य, $days में से दिन $day।';
  }

  @override
  String notifGoalAgainBaniTitle(String bani) {
    return '$bani के लिए अभी समय है';
  }

  @override
  String notifGoalAgainSimranTitle(int minutes) {
    return '$minutes मिनट नाम सिमरन के लिए अभी समय है';
  }

  @override
  String get notifHn1Title => 'आपकी आज की हाज़री अभी बाकी है';

  @override
  String get notifHn1Body =>
      'पाँच मिनट नाम सिमरन से हाज़री लग जाती है। जब तैयार हों, शुरू करें।';

  @override
  String notifHn2Title(int count) {
    return 'आज संगत के $count लोग हाज़िर हैं';
  }

  @override
  String get notifHn2Body => 'पाँच मिनट वाहिगुरु सिमरन से उनके साथ जुड़ें।';

  @override
  String get notifHn3Title => 'पाँच मिनट, सिर्फ़ आपके लिए';

  @override
  String get notifHn3Body =>
      'दिन की शुरुआत वाहिगुरु सिमरन से करें, और हाज़री लग जाएगी।';

  @override
  String get notifHn4Title => 'इसे आदत बनाएँ';

  @override
  String get notifHn4Body =>
      'नाम सिमरन को रोज़ के लक्ष्य में जोड़ें, हाज़री आपके समय पर याद दिलाएगी।';

  @override
  String get notifHn5Title => 'दिन व्यस्त होने से पहले पाँच मिनट';

  @override
  String get notifHn5Body => 'अभी थोड़ा नाम सिमरन, और आज की हाज़री लग जाती है।';

  @override
  String notifHn6Title(String city) {
    return 'ग्लोब पर $city रोशन करें';
  }

  @override
  String get notifHn6Body =>
      'हाज़री खोलें, आज आप लाइव दिखेंगे। पाँच मिनट सिमरन से हाज़री लगती है।';

  @override
  String get notifHn7Title => 'आज एक छोटा कदम';

  @override
  String get notifHn7Body =>
      'पाँच मिनट नाम सिमरन। आज की हाज़री के लिए बस इतना ही।';

  @override
  String notifActionOpenBani(String bani) {
    return '$bani खोलें';
  }

  @override
  String notifActionBeginMinutes(int minutes) {
    return '$minutes मिनट शुरू करें';
  }

  @override
  String get notifActionSnooze => '15 मिनट बाद';

  @override
  String get notifActionSeeCalendar => 'कैलेंडर देखें';

  @override
  String get notifActionSetGoal => 'लक्ष्य बनाएँ';

  @override
  String get notifActionOpenHazri => 'हाज़री खोलें';

  @override
  String get notifActionOpenSangat => 'संगत खोलें';

  @override
  String get notifChannelAmritVela => 'अमृत वेला';

  @override
  String get notifChannelCalendar => 'गुरपुरब और सिख दिवस';

  @override
  String get notifChannelHazri => 'हाज़री की याद';

  @override
  String get notifChannelSangat => 'संगत';

  @override
  String get notifKindsHeading => 'हाज़री क्या भेजती है';

  @override
  String get notifKindAmritVela => 'अमृत वेला';

  @override
  String get notifKindAmritVelaSub => 'हर दिन सुबह 4:00 बजे';

  @override
  String get notifKindGoals => 'लक्ष्य के रिमाइंडर';

  @override
  String get notifKindGoalsSub =>
      'हर पाठ के समय पर, और न हुआ हो तो एक घंटे बाद फिर';

  @override
  String get notifKindCalendar => 'गुरपुरब और सिख दिवस';

  @override
  String get notifKindCalendarSub =>
      'एक दिन पहले शाम 8:00 बजे, और उसी दिन सुबह 6:30 बजे';

  @override
  String get notifKindHazri => 'हाज़री की याद';

  @override
  String get notifKindHazriSub =>
      'सुबह 7:00, सिर्फ़ जब कोई लक्ष्य न हो और हाज़री अभी न लगी हो';

  @override
  String get notifKindSangat => 'संगत';

  @override
  String get notifKindSangatSub => 'आपके समूह रात 9:00 बजे, और उनके पड़ाव';

  @override
  String get notifExactNote =>
      'जब तक Android हाज़िरी को \"अलार्म और रिमाइंडर\" की अनुमति नहीं देता, रिमाइंडर देर से आ सकते हैं, कभी-कभी घंटों तक।';

  @override
  String get notifNoAds =>
      'हाज़री कभी वह नहीं भेजती जो आपने नहीं माँगा, और कभी कोई विज्ञापन नहीं।';

  @override
  String get notifDiagnostics => 'जाँच';

  @override
  String get notifDiagnosticsSub => 'यह फ़ोन रिमाइंडर के बारे में क्या कहता है';

  @override
  String get notifDiagAllowed => 'सूचनाओं की अनुमति';

  @override
  String get notifDiagExact => 'सटीक अलार्म की अनुमति';

  @override
  String get notifDiagBattery => 'हाज़री के लिए बैटरी बचत बंद';

  @override
  String get notifDiagPending => 'बाकी';

  @override
  String get notifDiagNext => 'अगले';

  @override
  String get notifDiagNone => 'कुछ भी तय नहीं';

  @override
  String get notifDiagLast => 'आख़िरी पहुँची';

  @override
  String get notifDiagSendNow => 'अभी एक भेजें';

  @override
  String get notifDiagSendSoon => 'दो मिनट में एक भेजें';

  @override
  String get notifDiagTestTitle => 'हाज़री जाँच';

  @override
  String get notifDiagTestBody =>
      'अगर आप यह पढ़ सकते हैं, तो रिमाइंडर इस फ़ोन तक पहुँचते हैं।';

  @override
  String get yes => 'हाँ';

  @override
  String get no => 'नहीं';

  @override
  String get goalSetCardTitle => 'रोज़ का लक्ष्य बनाएँ';

  @override
  String get goalSetCardSubtitleFirst =>
      'वे बाणियाँ चुनें जो आप हर दिन पढ़ना चाहते हैं।';

  @override
  String get goalSetCardSubtitleAgain =>
      'आपका पिछला लक्ष्य पूरा हो गया है। नया बनाएँ।';

  @override
  String get goalWidgetTitle => 'आज का लक्ष्य';

  @override
  String goalWidgetProgress(int met, int total) {
    return '$total में से $met पूरे';
  }

  @override
  String goalTimesOfTarget(int done, int target) {
    return '$target में से $done';
  }

  @override
  String goalSimranMinutes(int minutes) {
    return '$minutes मिनट';
  }

  @override
  String goalDurationDays(int n) {
    return '$n दिनों के लिए';
  }

  @override
  String goalDurationUntil(String date) {
    return '$date तक';
  }

  @override
  String goalDayOfTotal(int n, int total) {
    return '$total में से दिन $n';
  }

  @override
  String get goalEditSave => 'सहेजें';

  @override
  String get goalRemove => 'हटाएँ';

  @override
  String goalRemoveConfirmTitle(String name) {
    return '$name हटाना है?';
  }

  @override
  String get goalRemoveConfirmBody =>
      'यह आज से आपके लक्ष्य से हट जाएगी। पहले दर्ज दिन वैसे ही रहेंगे।';

  @override
  String get goalEndDateInPast => 'आज या बाद की कोई तारीख़ चुनें।';

  @override
  String get goalReminderBody => 'आपके रोज़ के लक्ष्य का समय';

  @override
  String goalTimesRule(int times) {
    String _temp0 = intl.Intl.pluralLogic(
      times,
      locale: localeName,
      other: 'दिन में $times बार',
      one: 'दिन में एक बार',
    );
    return '$_temp0';
  }

  @override
  String get goalNaamSimran => 'नाम सिमरन';

  @override
  String get goalMinutesLabel => 'मिनट';

  @override
  String get goalEdit => 'बदलें';

  @override
  String get goalCompleteTitle => 'आज का लक्ष्य पूरा हुआ';

  @override
  String get diaryHazriMarked => 'हाज़री लग गई';

  @override
  String get diaryNoHazri => 'हाज़री नहीं लगी';

  @override
  String diaryGoalSummary(int met, int total) {
    return 'लक्ष्य: $total में से $met पूरे';
  }

  @override
  String get diaryLegendHazri => 'हाज़री';

  @override
  String get diaryLegendGoal => 'लक्ष्य पूरा';

  @override
  String get diarySourceRead => 'पढ़ा';

  @override
  String get diarySourceListened => 'सुना';

  @override
  String get diarySourceDiary => 'डायरी में दर्ज';

  @override
  String get diarySourceRestored => 'वापस लाया गया';

  @override
  String get diarySourceMigrated => 'पहले से लाया गया';

  @override
  String get diarySimranStoppedEarly => 'जल्दी रोका';

  @override
  String get diaryReadOnly => '7 दिन से पुराने दिन बदले नहीं जा सकते।';

  @override
  String get diaryRecited => 'पढ़ी गईं';

  @override
  String diaryCountTimes(int count) {
    return '× $count';
  }

  @override
  String get diaryAddRemove => 'जोड़ें या घटाएँ';

  @override
  String get diaryStreakNow => 'अब लगातार दिन';

  @override
  String get diaryStreakLongest => 'आपका सबसे लंबा';

  @override
  String get todayStreakCaption => 'लगातार हाज़िरी के दिन';

  @override
  String get todayStreakWeekCaption => 'पिछले 7 दिनों में हाज़िरी वाले दिन';

  @override
  String get actionAdd => 'जोड़ें';

  @override
  String get profileWelcome => 'स्वागत है';

  @override
  String profileWelcomeName(String name) {
    return 'स्वागत है, $name';
  }

  @override
  String get profileBannerTitle => 'अपनी प्रोफ़ाइल बनाएँ';

  @override
  String get profileBannerSubtitle =>
      'संगत के साथ ग्लोब पर आने के लिए अपना नाम और शहर जोड़ें।';

  @override
  String get profileSetupTitle => 'प्रोफ़ाइल बनाएँ';

  @override
  String get profileFieldName => 'नाम *';

  @override
  String get profileFieldEmail => 'ईमेल (वैकल्पिक)';

  @override
  String get profileNoEmail => 'अभी कोई ईमेल नहीं';

  @override
  String get profileAddEmail => 'ईमेल जोड़ें';

  @override
  String get profileNoEmailHint =>
      'ईमेल जोड़ें ताकि आपकी डायरी सुरक्षित रहे और नए फ़ोन पर वापस आ सके।';

  @override
  String get setupProfileTitle => 'अपना हाज़री कार्ड बनाएँ';

  @override
  String get setupProfileLead =>
      'आपका नाम और शहर आपको संगत के साथ ग्लोब पर लाते हैं। ईमेल जोड़ें तो आपकी डायरी सुरक्षित रहती है।';

  @override
  String get setupProfileCreate => 'मेरी प्रोफ़ाइल बनाएँ';

  @override
  String get setupProfileKept =>
      'कनेक्शन नहीं है। आपके विवरण इस फ़ोन पर रखे गए हैं, और ऑनलाइन होते ही प्रोफ़ाइल बन जाएगी।';

  @override
  String get cardYourName => 'आपका नाम';

  @override
  String get cardYourCity => 'आपका शहर';

  @override
  String get cardYourEmail => 'आपका ईमेल';

  @override
  String profileMadeTitle(String name) {
    return 'स्वागत है, $name';
  }

  @override
  String profileMadeConfirmBody(String email) {
    return 'आपकी प्रोफ़ाइल बन गई है। क्या आप $email की पुष्टि करना चाहेंगे? यह वैकल्पिक है, और बाद में प्रोफ़ाइल से भी हो सकता है।';
  }

  @override
  String get profileMadeNoEmailBody =>
      'आपकी प्रोफ़ाइल बन गई है। डायरी सुरक्षित रखने के लिए आप कभी भी प्रोफ़ाइल से ईमेल जोड़ सकते हैं।';

  @override
  String get profileMadeLater => 'बाद में, आज पर चलें';

  @override
  String get profileMadeToday => 'आज पर चलें';

  @override
  String get profileFieldPhone => 'फ़ोन (वैकल्पिक)';

  @override
  String get profileFieldCity => 'शहर *';

  @override
  String get profileSave => 'प्रोफ़ाइल सहेजें';

  @override
  String get profileErrNameEmpty => 'कृपया अपना नाम लिखें';

  @override
  String get profileErrNameInvalid =>
      'नाम 2–50 अक्षरों का हो (स्पेस, . \' - चल सकते हैं)';

  @override
  String get profileErrEmailEmpty => 'कृपया अपना ईमेल लिखें';

  @override
  String get profileErrEmailInvalid => 'कृपया सही ईमेल पता लिखें';

  @override
  String get profileErrCityEmpty => 'कृपया अपना शहर चुनें';

  @override
  String get profileErrCityName => 'कृपया अपने शहर का नाम लिखें';

  @override
  String get cityPickerTypeIt => 'आपका शहर नहीं मिला? उसका नाम लिखें';

  @override
  String get cityTypedTitle => 'अपना शहर लिखें';

  @override
  String get cityTypedField => 'आपके शहर का नाम';

  @override
  String cityTypedNote(String place) {
    return 'हाज़री आपको ग्लोब पर $place में दिखाती है, जो आपके फ़ोन का समय क्षेत्र है, और सूर्योदय व सूर्यास्त का समय वहीं से निकालती है।';
  }

  @override
  String get cityTypedUse => 'यह शहर चुनें';

  @override
  String get profileCityChoose => 'अपना शहर चुनें';

  @override
  String get profileCitySearch => 'शहर खोजें';

  @override
  String get profileSavedTitle => 'प्रोफ़ाइल सहेजी गई';

  @override
  String profileSavedBody(String email) {
    return 'क्या आप अपने ईमेल $email की पुष्टि करना चाहेंगे? यह वैकल्पिक है।';
  }

  @override
  String get profileSkipForNow => 'अभी नहीं';

  @override
  String get profileConfirmEmail => 'मेरे ईमेल की पुष्टि करें';

  @override
  String get profileSendFailed =>
      'ईमेल नहीं भेजा जा सका। आप अपनी प्रोफ़ाइल से फिर कोशिश कर सकते हैं।';

  @override
  String get profileTitle => 'प्रोफ़ाइल';

  @override
  String get profileRowName => 'नाम';

  @override
  String get profileRowEmail => 'ईमेल';

  @override
  String get profileRowPhone => 'फ़ोन';

  @override
  String get profileRowCity => 'शहर';

  @override
  String get profileRowEmailStatus => 'ईमेल की स्थिति';

  @override
  String get profileNotProvided => 'नहीं दिया';

  @override
  String get profileVerified => 'पुष्टि हुई';

  @override
  String get profileNotVerified => 'पुष्टि नहीं हुई';

  @override
  String get profileStale =>
      'सहेजे गए विवरण दिख रहे हैं। ईमेल की स्थिति ताज़ा नहीं हो सकी।';

  @override
  String get profileRetry => 'फिर कोशिश करें';

  @override
  String get profileNone => 'कोई प्रोफ़ाइल नहीं मिली';

  @override
  String get profileUnavailable => 'आपकी प्रोफ़ाइल खुल नहीं सकी।';

  @override
  String get profileChangeEmail => 'ईमेल बदलें';

  @override
  String get profileEditButton => 'प्रोफ़ाइल बदलें';

  @override
  String get profileEditTitle => 'प्रोफ़ाइल बदलें';

  @override
  String get profileEditSave => 'बदलाव सहेजें';

  @override
  String profileEmailPending(String email) {
    return '$email की पुष्टि की प्रतीक्षा है';
  }

  @override
  String get profileUpdated => 'प्रोफ़ाइल बदल दी गई';

  @override
  String get profileEmailExistsTitle => 'ईमेल पहले से दर्ज है';

  @override
  String profileEmailExistsBody(String email) {
    return '$email वाला खाता पहले से मौजूद है। इसे इस फ़ोन पर वापस लाने के लिए हम इस ईमेल पर पुष्टि का लिंक भेजेंगे।';
  }

  @override
  String get profileSendLink => 'लिंक भेजें';

  @override
  String get profileEmailNotFound =>
      'इस ईमेल का कोई खाता नहीं मिला। कृपया फिर से प्रोफ़ाइल सहेजें दबाएँ।';

  @override
  String get emailSentTitle => 'अपना ईमेल देखें';

  @override
  String emailSentVerify(String email) {
    return 'हमने $email पर लिंक भेजा है। अपने ईमेल की पुष्टि के लिए इसे इसी फ़ोन पर खोलें।';
  }

  @override
  String emailSentRestore(String email) {
    return 'हमने $email पर लिंक भेजा है। अपनी प्रोफ़ाइल वापस लाने के लिए इसे 1 घंटे के भीतर इसी फ़ोन पर खोलें।';
  }

  @override
  String get emailSentResend => 'लिंक फिर भेजें';

  @override
  String emailSentResendIn(int n) {
    return '$n सेकंड बाद फिर भेजें';
  }

  @override
  String get emailSentBackHome => 'मुख्य पेज पर वापस';

  @override
  String get emailSentWrongEmail => 'ग़लत ईमेल? बदलें';

  @override
  String get linkResultTitle => 'ईमेल लिंक';

  @override
  String get linkChecking => 'आपका लिंक जाँचा जा रहा है…';

  @override
  String get linkEmailVerifiedTitle => 'ईमेल की पुष्टि हुई';

  @override
  String get linkEmailVerified => 'आपके ईमेल की पुष्टि हो गई है।';

  @override
  String get linkEmailAlreadyVerified =>
      'आपके ईमेल की पुष्टि पहले ही हो चुकी है।';

  @override
  String get linkEmailChanged => 'आपके नए ईमेल की पुष्टि हो गई है।';

  @override
  String get linkRestoredTitle => 'प्रोफ़ाइल वापस आ गई';

  @override
  String linkRestored(String name) {
    return 'फिर से स्वागत है, $name। आपकी प्रोफ़ाइल वापस आ गई है।';
  }

  @override
  String get linkExpired => 'इस लिंक की अवधि समाप्त हो गई है।';

  @override
  String get linkInvalidTitle => 'लिंक मान्य नहीं';

  @override
  String get linkInvalid =>
      'यह लिंक मान्य नहीं है या इसकी जगह नया लिंक आ गया है।';

  @override
  String get linkUsed => 'यह लिंक पहले ही इस्तेमाल हो चुका है।';

  @override
  String get linkWrongPhoneTitle => 'ग़लत फ़ोन';

  @override
  String get linkWrongPhone =>
      'यह लिंक उस फ़ोन पर खोलें जहाँ से आपने प्रोफ़ाइल वापस माँगी थी।';

  @override
  String get linkDeviceHasProfileTitle => 'प्रोफ़ाइल पहले से बनी है';

  @override
  String get linkDeviceHasProfile => 'इस फ़ोन पर पहले से प्रोफ़ाइल है।';

  @override
  String get linkBadRequest => 'लिंक मान्य नहीं।';

  @override
  String get linkCouldNotCheckTitle => 'लिंक जाँचा नहीं जा सका';

  @override
  String get linkSendNew => 'नया लिंक भेजें';

  @override
  String get linkTryAgain => 'फिर कोशिश करें';

  @override
  String get linkGoHome => 'मुख्य पेज पर जाएँ';

  @override
  String get msgNetwork => 'इंटरनेट कनेक्शन नहीं है। कृपया फिर कोशिश करें।';

  @override
  String get msgGeneric => 'कुछ ग़लत हो गया। कृपया फिर कोशिश करें।';

  @override
  String msgRateLimitSeconds(int n) {
    return 'कृपया दूसरा ईमेल माँगने से पहले $n सेकंड रुकें।';
  }

  @override
  String msgRateLimitHours(int h) {
    return 'बहुत सारे ईमेल माँगे गए। कृपया $h घंटे बाद कोशिश करें।';
  }

  @override
  String get msgEmailNotConfigured =>
      'अभी ईमेल नहीं भेजा जा सकता। आपकी प्रोफ़ाइल सहेजी हुई है; पुष्टि बाद में करें।';

  @override
  String get changeEmailTitle => 'ईमेल बदलें';

  @override
  String get changeEmailField => 'नया ईमेल *';

  @override
  String get changeEmailHelper => 'हम इस ईमेल पर पुष्टि का नया लिंक भेजेंगे।';

  @override
  String get changeEmailSave => 'सहेजें और लिंक भेजें';

  @override
  String get changeEmailSame => 'यह पहले से आपका ईमेल है';

  @override
  String get changeEmailExists => 'इस ईमेल वाला खाता पहले से मौजूद है';

  @override
  String get changeEmailAlreadyVerified =>
      'आपके ईमेल की पुष्टि हो चुकी है और इसे बदला नहीं जा सकता।';

  @override
  String get privacyNothingUnless =>
      'जब तक आप प्रोफ़ाइल नहीं बनाते या किसी ग्रुप में नहीं जुड़ते, आपकी डायरी, लक्ष्य और पाठ कभी इस फ़ोन से बाहर नहीं जाते। हाज़री सिमरन टैब का ग्लोब और विचार की कहानियाँ अपने सर्वर से लाती है, और इन अनुरोधों के साथ केवल गुमनाम साइन-इन जाता है। उपयोग के आँकड़े इकट्ठे नहीं किए जाते, और न कोई विज्ञापन ID है न विज्ञापन।';

  @override
  String get privacyPhoneSignIn =>
      'ऐप खुलने पर एक गुमनाम साइन-इन: इंस्टॉल का एक नंबर, कभी नाम नहीं';

  @override
  String get privacyPhoneOther =>
      'आपके बैज, आपकी पसंद की गई साखियाँ, और बिना प्रोफ़ाइल खेले गए क्विज़';

  @override
  String get privacyWithProfile => 'अगर आप प्रोफ़ाइल बनाते हैं';

  @override
  String get privacyProfileDetails =>
      'आपका नाम और शहर, और ईमेल व फ़ोन नंबर अगर आप देते हैं';

  @override
  String get privacyProfileMail =>
      'ईमेल सिर्फ़ उसी पते पर: पुष्टि के लिए, और नए फ़ोन पर प्रोफ़ाइल वापस लाने के लिए';

  @override
  String get privacyProfileAttendance =>
      'दिन में एक बार, कि आपने ऐप खोला — इसी से आपका शहर ग्लोब पर दिखता है';

  @override
  String get privacyProfileBackup =>
      'आपके लक्ष्यों, पाठ, सिमरन, वाहेगुरु की गिनती और बैजों का साप्ताहिक बैकअप, ताकि प्रोफ़ाइल वापस लाने पर ये भी वापस आ सकें';

  @override
  String get privacyWithGroup => 'अगर आप किसी ग्रुप में जुड़ते हैं';

  @override
  String get privacyGroupCounts =>
      'हर पाठ या सिमरन जो आपके ग्रुपों में गिना जाता है';

  @override
  String get privacyGroupName =>
      'आपका नाम, सिर्फ़ आपके ग्रुपों के सदस्यों को दिखता';

  @override
  String get privacyGroupToken =>
      'ग्रुप की सूचनाओं के लिए इस फ़ोन का सूचना टोकन, भाषा और समय क्षेत्र';

  @override
  String get privacyGlobe =>
      'ग्लोब शहर और गिनती दिखाता है, कभी नाम नहीं। कुछ भी बेचा या किसी से साझा नहीं किया जाता।';

  @override
  String backupLastLine(String date) {
    return 'आख़िरी बैकअप $date';
  }

  @override
  String get backupNever => 'अभी बैकअप नहीं हुआ';

  @override
  String get backupStale => 'दो हफ़्ते से ज़्यादा समय से बैकअप नहीं हुआ';

  @override
  String get backupNowButton => 'अभी बैकअप करें';

  @override
  String get backupDone => 'बैकअप हो गया';

  @override
  String get restoreDataButton => 'मेरे लक्ष्य और डायरी वापस लाएँ';

  @override
  String get restoreConfirmTitle => 'बैकअप से वापस लाएँ?';

  @override
  String get restoreConfirmBody =>
      'यह बैकअप से आपके लक्ष्य और डायरी इस फ़ोन में जोड़ता है। इस फ़ोन पर पहले से मौजूद कुछ भी हटाया नहीं जाता।';

  @override
  String restoreAsOf(String date) {
    return '$date का बैकअप। उसके बाद का कुछ भी इसमें शामिल नहीं है।';
  }

  @override
  String get restoreNothing => 'अभी वापस लाने के लिए कोई बैकअप नहीं';

  @override
  String get restoreButton => 'वापस लाएँ';

  @override
  String get backupSectionTitle => 'बैकअप';

  @override
  String get sangatMyGroups => 'मेरे ग्रुप';

  @override
  String get sangatBuiltInGroups => 'संगत में जुड़ें';

  @override
  String get sangatEndedHeading => 'समाप्त';

  @override
  String get sangatCreate => 'ग्रुप बनाएँ';

  @override
  String get sangatJoinWithCode => 'कोड से जुड़ें';

  @override
  String get sangatJoin => 'जुड़ें';

  @override
  String get sangatLeave => 'छोड़ें';

  @override
  String get sangatCreateNeedsProfile =>
      'अपना ग्रुप शुरू करने के लिए अपनी प्रोफ़ाइल बनाएँ।';

  @override
  String sangatLimitReached(int limit) {
    return 'आपके $limit चल रहे ग्रुप हैं। और शुरू करने के लिए support@hazri.me पर लिखें।';
  }

  @override
  String get sangatGroupName => 'ग्रुप का नाम';

  @override
  String get sangatGoalBani => 'एक बाणी के पाठ';

  @override
  String get sangatGoalSimran => 'नाम सिमरन';

  @override
  String get sangatGoalTarget => 'लक्ष्य';

  @override
  String get sangatGoalEnds => 'समाप्ति';

  @override
  String sangatGoalSummaryBani(int target, String bani, String date) {
    return '$date तक $target $bani';
  }

  @override
  String sangatGoalSummarySimran(int target, String date) {
    return '$date तक $target मिनट नाम सिमरन';
  }

  @override
  String sangatProgress(int total, int target, int pct) {
    return '$target में से $total · $pct%';
  }

  @override
  String sangatToday(int count) {
    return 'आज $count';
  }

  @override
  String sangatDaysLeft(int days) {
    return '$days दिन बाक़ी';
  }

  @override
  String sangatEndedOn(String date) {
    return '$date को समाप्त';
  }

  @override
  String sangatMembers(int count) {
    return '$count सदस्य';
  }

  @override
  String sangatMoreMembers(int count) {
    return '$count और सदस्य';
  }

  @override
  String get sangatAnonymousName => 'संगत सदस्य';

  @override
  String get sangatCreatorLabel => 'यह ग्रुप शुरू किया';

  @override
  String get sangatShareInvite => 'निमंत्रण भेजें';

  @override
  String sangatInviteMessage(
    String group,
    int target,
    String goal,
    String date,
    String link,
    String code,
  ) {
    return 'हाज़री पर \"$group\" में जुड़ें: $date तक मिलकर $target $goal। $link खोलें या ऐप में कोड $code लिखें।';
  }

  @override
  String get sangatResetCode => 'निमंत्रण कोड नया करें';

  @override
  String get sangatPasteCode => 'कोड चिपकाएँ';

  @override
  String get sangatCodeInvalid => 'यह कोड मान्य नहीं है। नया निमंत्रण माँगें।';

  @override
  String get sangatGroupFull => 'यह ग्रुप भर गया है।';

  @override
  String get sangatGroupEnded => 'यह ग्रुप समाप्त हो गया है।';

  @override
  String get sangatChangeEndDate => 'समाप्ति की तारीख़ बदलें';

  @override
  String get sangatRemoveMember => 'ग्रुप से हटाएँ';

  @override
  String get sangatDeleteGroup => 'ग्रुप मिटाएँ';

  @override
  String get sangatReport => 'ग्रुप की शिकायत करें';

  @override
  String get sangatReportReasonOffensive => 'आपत्तिजनक नाम';

  @override
  String get sangatReportReasonSpam => 'स्पैम';

  @override
  String get sangatReportReasonOffTopic => 'सिखी के बारे में नहीं';

  @override
  String get sangatReportReasonOther => 'अन्य';

  @override
  String get sangatReportSent => 'धन्यवाद। हम इसे देखेंगे।';

  @override
  String sangatUpdatedAt(String time) {
    return '$time को ताज़ा किया';
  }

  @override
  String get sangatOffline => 'अभी संगत से जुड़ नहीं पा रहे';

  @override
  String get sangatGoalTitle => 'लक्ष्य तय करें';

  @override
  String get sangatCreateAction => 'बनाएँ';

  @override
  String get sangatGoalOnce =>
      'लक्ष्य बाद में बदला नहीं जा सकता; सिर्फ़ समाप्ति की तारीख़।';

  @override
  String get sangatNameRequired => 'कृपया ग्रुप का नाम लिखें';

  @override
  String get sangatTargetInvalid => '1 से 10,00,000 तक संख्या लिखें';

  @override
  String get sangatChooseBani => 'बाणी चुनें';

  @override
  String get sangatNoGoalYet => 'अभी कोई लक्ष्य नहीं';

  @override
  String get sangatJoinTitle => 'ग्रुप में जुड़ें';

  @override
  String get sangatCodeLabel => 'निमंत्रण कोड';

  @override
  String sangatLeaveConfirm(String group) {
    return '$group छोड़ना है? आपका योगदान इसके कुल में रहेगा।';
  }

  @override
  String sangatDeleteConfirmMembers(String group, String count) {
    return '$group सबके लिए मिटाना है? इसके $count सदस्यों से यह ग्रुप, इसका लक्ष्य और इतिहास हट जाएगा। यह वापस नहीं हो सकता।';
  }

  @override
  String sangatDeleteConfirm(String group) {
    return '$group मिटाना है? यह ग्रुप और इसमें सब कुछ हटा देता है।';
  }

  @override
  String sangatRemoveConfirm(String name) {
    return '$name को ग्रुप से हटाना है? उनका योगदान रहेगा।';
  }

  @override
  String get sangatReportNote => 'नोट (वैकल्पिक)';

  @override
  String get sangatReportSend => 'भेजें';

  @override
  String get sangatLeft => 'छोड़ दिया';

  @override
  String get sangatYou => 'आप';

  @override
  String get sangatNoGroups => 'आप अभी किसी ग्रुप में नहीं हैं।';

  @override
  String get sangatJoinFromInvite => 'आपको एक ग्रुप का निमंत्रण है।';

  @override
  String get simranLegendLive => 'लाइव';

  @override
  String globeLiveCount(int count) {
    return 'आज $count हाज़िर';
  }

  @override
  String get globeLiveLabel => 'आज हाज़िर';

  @override
  String get globeHereLabel => 'आज यहाँ';

  @override
  String globeHereCount(int count) {
    return 'आज $count यहाँ';
  }

  @override
  String globeStale(String time) {
    return 'आख़िरी बार ताज़ा $time';
  }

  @override
  String get globeOffline => 'अभी संगत से जुड़ नहीं पा रहे';

  @override
  String get globeProfileBanner =>
      'ग्लोब पर ख़ुद को देखने के लिए अपनी प्रोफ़ाइल बनाएँ';

  @override
  String get appBarTitle => 'हाज़री';

  @override
  String todayStreakDays(int count) {
    return '$count';
  }

  @override
  String get badgesTitle => 'बैज';

  @override
  String badgesSummary(int earned, int count) {
    return '10 में से $earned मिले · $count दिन हाज़िरी';
  }

  @override
  String get badgesSeeAll => 'सभी 10 देखें';

  @override
  String badgesMenuCount(int earned) {
    return '10 में से $earned';
  }

  @override
  String badgeEarnedOn(String date) {
    return '$date को मिला';
  }

  @override
  String get badgeNotYet => 'अभी नहीं';

  @override
  String badgeNumber(int n) {
    return '10 में से बैज $n';
  }

  @override
  String get badgeWhatItMarks => 'यह क्या दर्शाता है';

  @override
  String get badgeHowEarned => 'यह कैसे मिलता है';

  @override
  String get badgeEarnedNew => 'नया बैज';

  @override
  String get badgeEarnedYours => 'आपके बैज';

  @override
  String get badgeEarnedDone => 'ठीक है';

  @override
  String get badgeEarnedSee => 'सभी बैज देखें';

  @override
  String get badgeAwardBanner => 'नया बैज मिला!';

  @override
  String get badgeMarksJigyasu => 'खोजी: पहली हाज़िरी';

  @override
  String get badgeMarksShardhalu => 'श्रद्धा से बार-बार आना';

  @override
  String get badgeMarksAbhyasi => 'अभ्यास करने वाला: आदत बन रही है';

  @override
  String get badgeMarksNitnemi => 'नितनेम निभाने वाला';

  @override
  String get badgeMarksSimrani => 'सिमरन में टिका';

  @override
  String get badgeMarksPaathi => 'हर बाणी पूरी पढ़ी, सुखमनी साहिब समेत';

  @override
  String get badgeMarksSevadar => 'संगत में सेवा: ग्रुप के लक्ष्य पूरे किए';

  @override
  String get badgeMarksGursikh => 'महीनों तक सब कुछ एक साथ निभाया';

  @override
  String get badgeMarksSatsangi => 'दूसरों को संगत में लाए';

  @override
  String get badgeMarksVichari => 'लंबी राह: एक साल के दिन';

  @override
  String get badgeRuleJigyasu => 'आपकी पहली हाज़िरी';

  @override
  String get badgeRuleShardhalu => '7 दिन हाज़िरी';

  @override
  String get badgeRuleAbhyasi => '40 दिन हाज़िरी';

  @override
  String get badgeRuleNitnemi => '40 दिन सुबह की पाँच बाणियाँ';

  @override
  String get badgeRuleSimrani => '108 दिन 5 मिनट या अधिक सिमरन';

  @override
  String get badgeRulePaathi => 'हर बाणी एक बार पूरी पढ़ी';

  @override
  String get badgeRuleSevadar => 'आपके साथ 3 संगत लक्ष्य पूरे';

  @override
  String get badgeRuleGursikh => 'नितनेमी, सिमरनी, पाठी और 180 दिन हाज़िरी';

  @override
  String get badgeRuleSatsangi => 'आपके बनाए ग्रुपों में 5 लोग जुड़े';

  @override
  String get badgeRuleVichari => '365 दिन हाज़िरी';

  @override
  String get badgeHowJigyasu =>
      'एक बार हाज़िरी लगाएँ: कोई भी बाणी पूरी करें, या 5 मिनट सिमरन करें।';

  @override
  String get badgeHowShardhalu => '7 दिन हाज़िरी। दिन लगातार होने ज़रूरी नहीं।';

  @override
  String get badgeHowAbhyasi => '40 दिन हाज़िरी। दिन लगातार होने ज़रूरी नहीं।';

  @override
  String badgeHowNitnemi(String banis) {
    return '$banis, पाँचों एक ही दिन, 40 दिन। दिन लगातार होने ज़रूरी नहीं।';
  }

  @override
  String get badgeHowSimrani =>
      '108 दिन 5 मिनट या अधिक का सिमरन। दिन लगातार होने ज़रूरी नहीं।';

  @override
  String get badgeHowPaathi =>
      'ऐप की हर बाणी कम से कम एक बार अंत तक पढ़ें या सुनें, अरदास और सुखमनी साहिब समेत।';

  @override
  String get badgeHowSevadar =>
      '3 संगत लक्ष्यों का हिस्सा बनें जो पूरे हों, हर एक में कम से कम एक पाठ आपका। प्रोफ़ाइल चाहिए।';

  @override
  String get badgeHowGursikh =>
      'नितनेमी, सिमरनी और पाठी पाएँ, और 180 दिन हाज़िरी। दिन लगातार होने ज़रूरी नहीं।';

  @override
  String get badgeHowSatsangi =>
      'आपके बनाए ग्रुपों में 5 लोग जुड़ें, हर कोई एक बार गिना जाता है। प्रोफ़ाइल चाहिए।';

  @override
  String get badgeHowVichari => '365 दिन हाज़िरी। दिन लगातार होने ज़रूरी नहीं।';

  @override
  String get welcomeTitleLead => 'अमृत वेले से सोने तक, अपनी हाज़िरी लगाएँ';

  @override
  String get welcomeTitleWord => 'वाहिगुरु के आगे।';

  @override
  String get welcomeAmritVelaTime => 'सुबह 4:00';

  @override
  String get welcomeAmritVela => 'अमृत वेला';

  @override
  String welcomeAmritVelaSub(String bani) {
    return 'एक हल्की याद, $bani तैयार है';
  }

  @override
  String get welcomeHazriTime => 'सुबह 5:10';

  @override
  String welcomeHazriSub(String bani) {
    return '$bani से';
  }

  @override
  String get welcomeGoalTime => 'शाम 6:30';

  @override
  String get welcomeGoal => 'रोज़ाना लक्ष्य · 2 में से 1 पूरा';

  @override
  String welcomeGoalSub(String bani) {
    return '$bani, और 11 मिनट सिमरन';
  }

  @override
  String get welcomeSangatTime => 'रात 9:00';

  @override
  String get welcomeSangat => 'आपका संगत ग्रुप';

  @override
  String welcomeSangatSub(String bani) {
    return 'मिलकर 101 में से 68 $bani';
  }

  @override
  String get welcomeStreakTime => 'रात';

  @override
  String get welcomeStreak => 'लगातार 12 दिन';

  @override
  String get welcomeStreakSub => 'आपकी डायरी में दर्ज';

  @override
  String get welcomeBegin => 'शुरू करें';

  @override
  String get setupLanguageNote => 'आप इसे कभी भी सेटिंग्स में बदल सकते हैं।';

  @override
  String get elderModeSetup => 'बड़े अक्षर और आसान स्क्रीन';

  @override
  String get sangatSimranMinutesUnit => 'मिनट नाम सिमरन';

  @override
  String sangatProgressMinutes(int total, int target, int pct) {
    return '$target मिनट में से $total · $pct%';
  }

  @override
  String sangatTodayMinutes(int count) {
    return 'आज $count मिनट';
  }

  @override
  String get sangatGoalTargetMinutes => 'लक्ष्य, नाम सिमरन के मिनटों में';

  @override
  String get readerStartAgainNote =>
      'फिर से शुरू करें आपको पहली पंक्ति पर ले जाता है और जहाँ आपने छोड़ा था उसे मिटा देता है।';

  @override
  String get goalPlayNow => 'अभी चलाएँ';

  @override
  String get notifExactAllow => 'समय पर रिमाइंडर की अनुमति दें';

  @override
  String playerQueuePosition(String slot, int index, int count) {
    return '$slot · $count में से $index';
  }

  @override
  String get sangatCreateSub => 'एक लक्ष्य, एक आख़िरी तारीख़';

  @override
  String get sangatJoinGroupTile => 'ग्रुप से जुड़ें';

  @override
  String get sangatJoinGroupSub => 'लिंक या कोड से';

  @override
  String sangatTotalOf(String total, String target) {
    return '$target में से $total';
  }

  @override
  String sangatTotalOfMinutes(String total, String target) {
    return '$target मिनट में से $total';
  }

  @override
  String sangatOfTarget(String target) {
    return '$target में से';
  }

  @override
  String sangatOfTargetMinutes(String target) {
    return '$target मिनट में से';
  }

  @override
  String get sangatBuiltInKind => 'साझा ग्रुप';

  @override
  String get sangatGroupMenu => 'ग्रुप मेन्यू';

  @override
  String get sangatThisGoal => 'यह लक्ष्य';

  @override
  String sangatDayOf(int day, int days) {
    return '$days में से दिन $day';
  }

  @override
  String get sangatStarted => 'शुरू हुआ';

  @override
  String get sangatEnds => 'समाप्ति';

  @override
  String sangatEndsNewGoal(String date) {
    return 'समाप्ति; नया लक्ष्य $date से';
  }

  @override
  String get sangatTargetMetNewGoal => 'लक्ष्य पूरा · नया लक्ष्य कल से';

  @override
  String get sangatNewGoalTomorrow => 'नया लक्ष्य कल से';

  @override
  String get sangatFigureSangatToday => 'आज संगत';

  @override
  String get sangatFigureYoursToday => 'आज आपके';

  @override
  String get sangatFigureYoursGoal => 'लक्ष्य की ओर आपके';

  @override
  String get sangatMinUnit => 'मिनट';

  @override
  String sangatSitFor(String paath) {
    return '$paath के लिए बैठें';
  }

  @override
  String get sangatMembersHeading => 'सदस्य';

  @override
  String sangatMembersAtoZ(String count) {
    return '$count · वर्णक्रम में';
  }

  @override
  String sangatAndMore(String count) {
    return 'और $count अन्य';
  }

  @override
  String get profileYourTitle => 'आपकी प्रोफ़ाइल';

  @override
  String profileStatHazriDays(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'दिन हाज़िरी',
      one: 'दिन हाज़िरी',
    );
    return '$_temp0';
  }

  @override
  String get profileStatInARow => 'लगातार';

  @override
  String profileStatBadges(num count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'बैज मिले',
      one: 'बैज मिला',
    );
    return '$_temp0';
  }

  @override
  String get profilePhoneNotProvided => 'फ़ोन नहीं दिया';

  @override
  String get profilePrivacyLine =>
      'आपका ईमेल ऐप में कभी किसी को नहीं दिखाया जाता। आपका शहर सिमरन ग्लोब पर बस एक बिंदु है, इससे ज़्यादा कुछ नहीं।';

  @override
  String profileEditTodayIn(String city) {
    return 'आज $city में';
  }

  @override
  String profileEditChangedFrom(String city) {
    return '$city से बदला';
  }

  @override
  String get profileEditSunrise => 'सूर्योदय';

  @override
  String get profileEditSunset => 'सूर्यास्त';

  @override
  String get profileEditCityHelp =>
      'आज स्क्रीन पर सूर्योदय के समय और सिमरन ग्लोब पर आपका बिंदु इसी शहर के हिसाब से चलते हैं।';

  @override
  String get profileEditNameHelp =>
      '2 से 50 अक्षर। स्पेस, पूर्ण विराम, एपॉस्ट्रॉफ़ी और हाइफ़न चल सकते हैं।';

  @override
  String get profileEditEmailHelp =>
      'नया ईमेल तभी लागू होता है जब आप हमारे भेजे लिंक से उसकी पुष्टि करते हैं।';

  @override
  String get notifDiagProbeHeading => 'अलार्म जाँच';

  @override
  String get notifDiagProbeExact => 'Android अलार्म';

  @override
  String get notifDiagProbeClock => 'अलार्म-घड़ी वाला अलार्म';

  @override
  String get notifDiagProbeButton => 'लगभग एक मिनट में दो अलार्म जाँचें';

  @override
  String get notifDiagProbeNever => 'अभी जाँच नहीं की';

  @override
  String notifDiagProbeWaiting(String set) {
    return '$set के लिए लगाया · अभी नहीं पहुँचा';
  }

  @override
  String notifDiagProbeArrived(String set, String arrived) {
    return '$set के लिए लगाया · $arrived पर पहुँचा';
  }

  @override
  String get notifDiagProbeTitle => 'हाज़िरी अलार्म जाँच';

  @override
  String get notifDiagBatteryAllow => 'हाज़िरी को बैकग्राउंड में चलने दें';

  @override
  String get notifDiagRefresh => 'रीफ़्रेश करें';

  @override
  String get notifDiagProfile => 'प्रोफ़ाइल जाँचें';

  @override
  String get notifDiagProfileSub =>
      'इस फ़ोन ने आपकी प्रोफ़ाइल के बारे में क्या किया, सबसे नया अंत में। केवल इसी फ़ोन पर रखा जाता है; सहायता को भेजने के लिए कॉपी करें।';

  @override
  String get notifDiagProfileEmpty => 'अभी कुछ दर्ज नहीं';

  @override
  String get notifDiagCopy => 'कॉपी करें';

  @override
  String get notifDiagCopied => 'कॉपी हो गया';

  @override
  String get globeTipYou => 'आप यहाँ हैं';

  @override
  String globeTipLive(int count) {
    return 'आज $count हाज़िर';
  }

  @override
  String globeTipHere(int count) {
    return '$count आज यहाँ';
  }

  @override
  String sangatGlobeKey(String today, String notYet, String cities) {
    return 'आप · आज $today · $notYet अभी नहीं · $cities शहर';
  }

  @override
  String sangatArrivals(String count) {
    return 'पिछले घंटे में $count पाठ पहुँचे';
  }

  @override
  String sangatArrivalsMinutes(String minutes) {
    return 'पिछले घंटे में $minutes मिनट नाम सिमरन';
  }

  @override
  String sangatGlobeTipToday(int count) {
    return 'आज $count';
  }

  @override
  String sangatGlobeTipNotYet(int count) {
    return '$count अभी नहीं';
  }

  @override
  String get privacyGroupGlobe =>
      'ग्रुप का ग्लोब दिखाता है कि हर शहर में उसके कितने सदस्य हैं, कभी उनके नाम नहीं। छोटे ग्रुप में, एक सदस्य वाला शहर उस सदस्य की ओर इशारा कर सकता है।';

  @override
  String get quizTitle => 'गुरमत क्विज़';

  @override
  String get quizDidYouKnow => 'क्या आप जानते हैं?';

  @override
  String get quizKnowMore => 'और जानें';

  @override
  String get quizTakeQuiz => 'क्विज़';

  @override
  String quizQuestionOf(int n, int total) {
    return 'प्रश्न $n / $total';
  }

  @override
  String get quizNext => 'आगे';

  @override
  String get quizNextQuestion => 'अगला सवाल';

  @override
  String quizTheAnswerIs(String answer) {
    return 'सही जवाब: $answer';
  }

  @override
  String get quizEasy => 'आसान';

  @override
  String get quizMedium => 'मध्यम';

  @override
  String get quizHard => 'कठिन';

  @override
  String get quizTenPoints => '10 अंक';

  @override
  String get quizSeeResult => 'अपना परिणाम देखें';

  @override
  String get quizRight => 'सही';

  @override
  String get quizWrong => 'सही नहीं';

  @override
  String get quizLeaveTitle => 'क्विज़ छोड़नी है?';

  @override
  String get quizLeaveBody => 'यह क्विज़ नहीं गिनी जाएगी।';

  @override
  String get quizKeepGoing => 'जारी रखें';

  @override
  String get quizLeave => 'छोड़ें';

  @override
  String get quizEnglishOnly => 'प्रश्न अभी अंग्रेज़ी में हैं।';

  @override
  String get quizStarting => 'आपके प्रश्न आ रहे हैं…';

  @override
  String get quizResultTitle => 'आपके उत्तर';

  @override
  String quizPointsEarned(int points) {
    return '+$points अंक';
  }

  @override
  String get quizPointsNeedConnection => 'अंकों के लिए इंटरनेट चाहिए';

  @override
  String get quizDailyLimit => 'आज आपने बहुत क्विज़ दी हैं। कल फिर आइए।';

  @override
  String get quizMakeProfileToEarn =>
      'अंक कमाने और लीडरबोर्ड में आने के लिए प्रोफ़ाइल बनाएँ';

  @override
  String quizShareChallenge(int score) {
    return 'क्या आपका परिवार 5 में से $score से आगे जा सकता है?';
  }

  @override
  String quizShareEventLine(String topic, String label) {
    return '$topic के $label पर क्विज़ साझा करें और मिलकर इतिहास जानें।';
  }

  @override
  String get quizShareLine => 'क्विज़ साझा करें और मिलकर सीखें।';

  @override
  String get quizShareButton => 'क्विज़ साझा करें';

  @override
  String get quizShareBand => 'यही क्विज़ दें · Hazri ऐप में मुफ़्त';

  @override
  String quizShareMessage(int score, String topic, String link) {
    return 'मैंने Hazri पर $topic क्विज़ में 5 में से $score लिए। क्या आप आगे जा सकते हैं? $link';
  }

  @override
  String quizShareYourScore(int score) {
    return '5 में से $score';
  }

  @override
  String quizSeeLeaderboardPlace(int place) {
    return 'लीडरबोर्ड देखें · आप #$place हैं';
  }

  @override
  String get quizSeeLeaderboard => 'लीडरबोर्ड देखें';

  @override
  String get quizLeaderboardTitle => 'लीडरबोर्ड';

  @override
  String get quizPeriodToday => 'आज';

  @override
  String get quizPeriodMonth => 'महीना';

  @override
  String get quizEveryone => 'सभी';

  @override
  String get quizYou => 'आप';

  @override
  String quizPlayedToday(int count) {
    return 'शीर्ष 20 · आज $count ने खेली · भारतीय समय आधी रात को नया';
  }

  @override
  String quizPlayedMonth(int count) {
    return 'शीर्ष 20 · इस महीने $count ने खेली · 1 तारीख़ को भारतीय समय आधी रात को नया';
  }

  @override
  String get quizBoardStale => 'अपडेट नहीं · इंटरनेट नहीं';

  @override
  String get quizBoardOffline => 'लीडरबोर्ड के लिए इंटरनेट चाहिए।';

  @override
  String get quizBoardEmptyToday =>
      'आज अभी किसी ने यह क्विज़ नहीं खेला। आज का बोर्ड आधी रात (IST) को फिर से शुरू होता है; पहले के क्विज़ इस महीने के और अब तक के बोर्ड पर हैं।';

  @override
  String get quizSeeMonth => 'यह महीना देखें';

  @override
  String get quizBoardEmpty => 'अभी किसी ने अंक नहीं लिए। पहले बनिए।';

  @override
  String get quizProfileCardTitle => 'लीडरबोर्ड में आने के लिए प्रोफ़ाइल बनाएँ';

  @override
  String get quizProfileCardBody =>
      'प्रोफ़ाइल बनाने के दिन से आपके अंक गिने जाएँगे। बस नाम और शहर।';

  @override
  String get quizMakeProfile => 'प्रोफ़ाइल बनाएँ';

  @override
  String get quizMakeProfileHeader => 'अंक कमाने के लिए प्रोफ़ाइल बनाएँ';

  @override
  String get quizComingUp => 'कैलेंडर में आगे';

  @override
  String get quizStart => 'शुरू करें';

  @override
  String get quizFeatured => 'विशेष श्रेणियाँ';

  @override
  String get quizCatAll => 'सभी';

  @override
  String get quizCatGurus => 'गुरु साहिबान';

  @override
  String get quizCatGurdwaras => 'गुरुद्वारे';

  @override
  String get quizCatBanis => 'बाणियाँ';

  @override
  String get quizCatHeroes => 'सूरमे';

  @override
  String get quizCatCulture => 'संस्कृति';

  @override
  String quizCount(int count) {
    return '$count क्विज़';
  }

  @override
  String quizRowLine(int points) {
    return '5 प्रश्न हर बार नए · अब तक $points अंक';
  }

  @override
  String get quizRowLineNoProfile => '5 प्रश्न हर बार नए';

  @override
  String get quizAllQuizzes => 'सभी क्विज़';

  @override
  String get quizPickAnother => 'या कोई और चुनें';

  @override
  String get quizCardLine => '5 सवाल · हर एक के 10 अंक';

  @override
  String get quizCardLineNoProfile => '5 सवाल · इसी फ़ोन पर खेलें';

  @override
  String quizPointsToday(int points) {
    return 'आज +$points';
  }

  @override
  String quizPointsShort(int points) {
    return '$points अंक';
  }

  @override
  String get quizYourNumbers => 'आपकी क्विज़';

  @override
  String get quizPointsLabel => 'अंक';

  @override
  String get quizPlaceToday => 'आज';

  @override
  String get quizPlaceMonth => 'इस महीने';

  @override
  String quizMonthTotal(int points) {
    return '$points अंक';
  }

  @override
  String get quizEmpty => 'क्विज़ अभी इस फ़ोन पर नहीं है।';

  @override
  String get privacyProfileQuiz =>
      'जब आप इंटरनेट से गुरमत क्विज़ देते हैं: उसका विषय और आपके पाँच उत्तर, जिनके अंक सर्वर पर गिने जाते हैं। प्रोफ़ाइल के बिना क्विज़ इसी फ़ोन पर रहती है और कुछ नहीं भेजती';

  @override
  String get privacyProfileLeaderboard =>
      'क्विज़ लीडरबोर्ड पर, जिसे हर Hazri उपयोगकर्ता देख सकता है: आपका पहला नाम, अंतिम नाम का पहला अक्षर, आपका शहर और आपके क्विज़ अंक';

  @override
  String get sangatJoinedChip => 'जुड़े हुए';

  @override
  String goalShowAll(int count) {
    return 'सभी $count देखें';
  }

  @override
  String get goalShowFewer => 'कम देखें';

  @override
  String goalDoneCount(int count) {
    return '$count हो गए';
  }

  @override
  String get goalNow => 'अभी';

  @override
  String get goalMissed => 'छूट गया';

  @override
  String goalNextLine(String name, String time) {
    return 'अगला: $name, $time बजे';
  }

  @override
  String nitnemGoalsCount(int done, int total) {
    return 'आज $total में से $done';
  }

  @override
  String get nitnemGoalsChange => 'बदलें';

  @override
  String get slotAnyTime => 'दिन में किसी भी समय';

  @override
  String get privacyAccountTitle => 'आपका खाता';

  @override
  String get privacyDeleteHow =>
      'hazri.me खुलेगा, जहाँ आप ईमेल से माँग सकते हैं। यह 30 दिनों के भीतर हो जाता है। आपकी डायरी इस फ़ोन में तब तक रहती है जब तक आप हाज़री अनइंस्टॉल नहीं करते।';

  @override
  String get privacyDeleteNoBrowser =>
      'ब्राउज़र नहीं खुल सका। पेज है hazri.me/delete-account';

  @override
  String get sangatTabDiscover => 'खोजें';

  @override
  String sangatTabMine(int count) {
    return 'मेरे समूह · $count';
  }

  @override
  String get sangatRunningHeading => 'चल रहे';

  @override
  String get sangatOwnGroup => 'अपना समूह';

  @override
  String get sangatOwnGroupSub =>
      'निजी, केवल न्योते से। एक लक्ष्य और अंतिम तारीख़ रखें, और साथ बैठें।';

  @override
  String get liveTag => 'लाइव';

  @override
  String liveListening(int count) {
    return '$count सुन रहे';
  }

  @override
  String liveCities(int count) {
    return 'लाइव संगत · सदा चालू · $count शहर';
  }

  @override
  String liveJoinedFrom(String name, String city) {
    return '$name $city से जुड़े';
  }

  @override
  String get liveJoin => 'जुड़ें';

  @override
  String get liveJoined => 'जुड़े हुए';

  @override
  String get liveSwipeUp => 'समूह के लिए ऊपर स्वाइप करें';

  @override
  String get liveYouAreIn => 'लाइव, जिनमें आप हैं';

  @override
  String get liveListen => 'सुनें';

  @override
  String liveYouListened(int minutes) {
    return 'आज आपने $minutes मिनट सुना';
  }

  @override
  String get liveMinutesListened => 'सुने गए मिनट';

  @override
  String get liveSangatToday => 'आज संगत';

  @override
  String get liveSangatMonth => 'इस महीने संगत';

  @override
  String get liveYoursToday => 'आपके आज';

  @override
  String get liveYoursMonth => 'आपके इस महीने';

  @override
  String get liveWaiting => 'संगत की प्रतीक्षा…';

  @override
  String get liveKindMeditation => 'ध्यान';

  @override
  String get liveKindJaap => 'जाप';

  @override
  String liveMembers(int count) {
    return 'सदस्य · $count';
  }

  @override
  String get liveNoMembers => 'अभी कोई नहीं जुड़ा।';

  @override
  String liveMinutesShort(int minutes) {
    return '$minutes मिनट';
  }

  @override
  String liveLeaveConfirm(String group) {
    return '$group छोड़ना है? आप फिर भी सुन सकते हैं, और कभी भी फिर से जुड़ सकते हैं।';
  }

  @override
  String get liveJoinNeedsProfile =>
      'लाइव समूह से जुड़ने के लिए अपना हाज़री कार्ड बनाएँ। सुनने के लिए इसकी ज़रूरत नहीं।';

  @override
  String get liveSit => 'बैठें';

  @override
  String liveSitFor(int minutes) {
    return '$minutes मिनट बैठें';
  }

  @override
  String get liveSitCounts =>
      'बैठना नाम सिमरन के रूप में गिना जाता है, हाज़री और आपके लक्ष्य की ओर। केवल सुनना किसी में नहीं गिना जाता।';

  @override
  String get liveSound => 'आवाज़';

  @override
  String get liveSoundOff => 'आवाज़ बंद';

  @override
  String liveSleepIn(int minutes) {
    return '$minutes मिनट में रुकेगा';
  }

  @override
  String get liveSleepOff => 'कोई स्लीप टाइमर नहीं';

  @override
  String get liveSittingLeft => 'बाकी';

  @override
  String get liveListeningLabel => 'सुन रहे';

  @override
  String get liveSatLabel => 'बैठे';

  @override
  String get privacyProfileLive =>
      'जब कोई लाइव समूह चलता है, हर पाँच मिनट सुनने का निशान: समूह, और आपकी प्रोफ़ाइल का शहर। आपके सुने मिनट इस फ़ोन पर गिने जाते हैं';

  @override
  String get privacyProfileLiveJoin =>
      'अगर आप लाइव समूह से जुड़ते हैं: आपका पहला नाम, आख़िरी नाम का पहला अक्षर और शहर, उसके पन्ने पर सबको जुड़े हुए के रूप में दिखते हैं, इस महीने वहाँ आपके मिनटों के साथ';

  @override
  String get quizPeriodAllTime => 'अब तक';

  @override
  String quizPlayedAllTime(int count) {
    return 'शीर्ष 20 · $count ने खेली · कभी नया नहीं होता';
  }

  @override
  String get quizBoardEmptyMonth =>
      'इस महीने अभी किसी ने यह क्विज़ नहीं खेला। पहले के क्विज़ अब तक के बोर्ड पर हैं।';

  @override
  String get quizSeeAllTime => 'अब तक का बोर्ड देखें';

  @override
  String get quizPlaceAllTime => 'अब तक';

  @override
  String get recitationDownloadOnce =>
      'पाठ की आवाज़ एक बार डाउनलोड होती है। फिर यह आपके फ़ोन में रहती है और इंटरनेट के बिना चलती है।';

  @override
  String recitationDownloading(String done, String total) {
    return 'डाउनलोड हो रहा है · $total में से $done MB';
  }

  @override
  String get recitationNoInternet =>
      'इंटरनेट नहीं है। पाठ की आवाज़ डाउनलोड करने के लिए एक बार जुड़ें; पाठ इसके बिना भी खुलता है।';

  @override
  String get recitationDownloadFailed => 'डाउनलोड पूरा नहीं हुआ।';

  @override
  String get keepAwakeTitle => 'रिमाइंडर आते रहें';

  @override
  String get keepAwakeBody =>
      'Android उन ऐप्स के रिमाइंडर चुपचाप बंद कर देता है जो उसे इस्तेमाल में नहीं लगते। ये दो सेटिंग हाज़री के रिमाइंडर जारी रखती हैं। परिवार का कोई सदस्य एक बार यह कर सकता है।';

  @override
  String get keepAwakeUnusedTitle => 'हाज़री को न रोकें';

  @override
  String get keepAwakeUnusedSub =>
      '“इस्तेमाल न होने पर ऐप गतिविधि रोकें” बंद करें';

  @override
  String get keepAwakeBatteryTitle => 'हाज़री को बैकग्राउंड में चलने दें';

  @override
  String get keepAwakeBatterySub =>
      'बैटरी में “कोई प्रतिबंध नहीं” या “बैकग्राउंड गतिविधि की अनुमति” चुनें';

  @override
  String get keepAwakeOpen => 'खोलें';

  @override
  String get keepAwakeDone => 'हो गया';

  @override
  String get keepAwakeLater => 'अभी नहीं';

  @override
  String get announcementTitle => 'हाज़री की ओर से संदेश';

  @override
  String get announcementOffline =>
      'यह संदेश खोलने के लिए इंटरनेट चाहिए। जुड़ने पर फिर कोशिश करें।';

  @override
  String get notifChannelAnnouncements => 'घोषणाएँ';

  @override
  String get notifKindAnnouncements => 'घोषणाएँ';

  @override
  String get notifKindAnnouncementsSub => 'कभी-कभी, हाज़री की ओर से एक संदेश';

  @override
  String get privacyProfileAnnouncements =>
      'आपके फ़ोन का सूचना पता, भाषा और समय-क्षेत्र, ताकि हाज़री आपको घोषणाएँ भेज सके (सूचनाओं में बंद कर सकते हैं); जब आप कोई खोलते हैं, कि आपने उसे खोला';

  @override
  String get profileRestoreWaitingTitle => 'आपके लिंक की प्रतीक्षा';

  @override
  String profileRestoreWaitingBody(String email) {
    return 'हमने $email पर एक लिंक भेजा है। अपनी प्रोफ़ाइल वापस लाने के लिए इसे इसी फ़ोन पर खोलें। जब तक आप नहीं खोलते, इस फ़ोन पर कोई प्रोफ़ाइल नहीं है।';
  }

  @override
  String get profileRestoreLostTitle => 'अपनी प्रोफ़ाइल वापस लाएँ';

  @override
  String profileRestoreLostBody(String email) {
    return 'आपकी प्रोफ़ाइल इस फ़ोन पर थी। हम $email पर एक लिंक भेजेंगे; उसे वापस लाने के लिए इसे यहीं खोलें।';
  }

  @override
  String get profileRestoreNew => 'इसके बजाय नई प्रोफ़ाइल बनाएँ';

  @override
  String get profileRestoreGone =>
      'उस ईमेल की अब कोई प्रोफ़ाइल नहीं है। आप नई बना सकते हैं।';

  @override
  String get emailSentRestoreUntil =>
      'जब तक आप इसे नहीं खोलते, इस फ़ोन पर कोई प्रोफ़ाइल नहीं है।';

  @override
  String get updateDownloading => 'अपडेट डाउनलोड हो रहा है…';

  @override
  String get updateDownloaded => 'अपडेट डाउनलोड हो गया';

  @override
  String get updateRestart => 'फिर से चालू करें';

  @override
  String get menuRate => 'प्ले स्टोर पर हाज़िरी को रेट करें';

  @override
  String get privacyPhonePlay =>
      'अपडेट और रेटिंग: ये इस फ़ोन पर गूगल प्ले के ज़रिए होते हैं, और हाज़िरी आपकी रेटिंग कभी नहीं देखती';

  @override
  String get vicharCardTitle => 'कार्ड बनाएँ';

  @override
  String get vicharCardTabStyle => 'रूप';

  @override
  String get vicharCardTabWords => 'शब्द';

  @override
  String get vicharCardTabSize => 'आकार';

  @override
  String get vicharCardAsText => 'टेक्स्ट में';

  @override
  String get vicharCardWhatsApp => 'WhatsApp';

  @override
  String get vicharCardShare => 'शेयर करें';

  @override
  String get vicharStyleOfDay => 'आज का';

  @override
  String get vicharStyleFolio => 'पत्रा';

  @override
  String get vicharStyleDawn => 'अमृत वेला';

  @override
  String get vicharStyleNight => 'रात';

  @override
  String get vicharStylePhulkari => 'फुलकारी';

  @override
  String get vicharStyleBold => 'गाढ़ा';

  @override
  String get vicharStylePhoto => 'तस्वीर';

  @override
  String vicharStyleResolves(String style) {
    return 'आज: $style';
  }

  @override
  String get vicharStyleRemembrance => 'स्मरण';

  @override
  String get vicharStylePrakash => 'प्रकाश पर्व';

  @override
  String get vicharWordsGreeting => 'शुभकामना';

  @override
  String get vicharWordsMeaning => 'अर्थ';

  @override
  String get vicharWordsFrom => 'की ओर से';

  @override
  String get vicharWordsFromHint =>
      'चाहें तो अपना नाम। यह इसी फ़ोन पर रहता है।';

  @override
  String get vicharWordsDateLine => 'तारीख़ और दिन';

  @override
  String get vicharMeaningPunjabi => 'ਪੰਜਾਬੀ';

  @override
  String get vicharMeaningEnglish => 'English';

  @override
  String get vicharMeaningBoth => 'दोनों';

  @override
  String get vicharMeaningNone => 'सिर्फ़ पंक्ति';

  @override
  String get vicharGreetNone => 'कोई नहीं';

  @override
  String get vicharGreetMorning => 'शुभ प्रभात जी';

  @override
  String get vicharGreetFateh => 'वाहिगुरु जी का खालसा, वाहिगुरु जी की फ़तह';

  @override
  String get vicharGreetShaheedi => 'शहीदों को कोटि कोटि प्रणाम';

  @override
  String get vicharGreetPurab => 'गुरपुरब की लख लख बधाइयाँ';

  @override
  String vicharFrom(String name) {
    return '$name की ओर से';
  }

  @override
  String get vicharSizeStatus => 'स्टेटस';

  @override
  String get vicharSizePost => 'पोस्ट';

  @override
  String get vicharSizeSquare => 'वर्गाकार';

  @override
  String get vicharSizeStatusHint =>
      'WhatsApp स्टेटस और स्टोरी के लिए, QR कोड के साथ';

  @override
  String get vicharSizePostHint => 'चैट या फ़ीड के लिए';

  @override
  String get vicharSizeSquareHint => 'ग्रुप या पोस्ट के लिए';

  @override
  String vicharShareCaption(String link) {
    return 'आज का विचार। हर रोज़ हाज़री पर पढ़ें: $link';
  }

  @override
  String get sangatInviteTitle => 'परिवार को बुलाएँ';

  @override
  String get sangatInviteOpening => 'आइए मिलकर पाठ करें 🙏';

  @override
  String get sangatInviteAsSent => 'संदेश, जैसा यह भेजा जाएगा';

  @override
  String get sangatInviteWhatsApp => 'WhatsApp पर भेजें';

  @override
  String get sangatInviteOtherApps => 'अन्य ऐप';

  @override
  String get sangatInviteCopyCode => 'कोड कॉपी करें';

  @override
  String get notifActionShareFamily => 'परिवार के साथ शेयर करें';

  @override
  String get eventCardKickerShaheedi => 'शहीदी दिवस';

  @override
  String get eventCardKickerJotiJot => 'ज्योति ज्योत दिवस';

  @override
  String get eventCardKickerPrakash => 'प्रकाश पर्व';

  @override
  String get eventCardKickerGurgaddi => 'गुरगद्दी पर्व';

  @override
  String get eventCardKickerDay => 'सिख कैलेंडर में';

  @override
  String get eventCardFoot => 'पूरी कहानी हाज़री पर पढ़ें';

  @override
  String eventCardCaption(String event, String link) {
    return '$event। हाज़री पर संगत के साथ दिन याद करें: $link';
  }

  @override
  String get todayEventReadStory => 'कहानी पढ़ें';

  @override
  String get todayEventCalendar => 'सिख कैलेंडर';

  @override
  String get privacyCrashTitle => 'क्रैश रिपोर्ट';

  @override
  String get privacyCrashWhat =>
      'जब हाज़री में कोई गड़बड़ी हो या वह रुक जाए: ऐप में कहाँ हुआ, हाज़री का वर्ज़न, फ़ोन की कंपनी, मॉडल और एंड्रॉइड वर्ज़न, खाली मेमोरी और स्टोरेज, एक बेतरतीब इंस्टॉल नंबर, और प्रोफ़ाइल के साथ ऐप के आख़िरी कुछ कदम, बिना किसी नाम के। गूगल की सेवा Firebase Crashlytics को भेजी जाती हैं।';

  @override
  String get privacyCrashNever =>
      'आपका नाम, ईमेल, शहर, डायरी, लक्ष्य या आपका लिखा कुछ भी कभी नहीं।';

  @override
  String get privacyCrashOff =>
      'चालू रहती हैं जब तक आप बंद न करें: सेटिंग्स, क्रैश रिपोर्ट भेजें।';

  @override
  String get feedbackTitle => 'सुझाव भेजें';

  @override
  String get feedbackKindIdea => 'एक सुझाव';

  @override
  String get feedbackKindIdeaSub => 'कुछ जोड़ने के लिए';

  @override
  String get feedbackKindProblem => 'काम नहीं कर रहा';

  @override
  String get feedbackKindProblemSub => 'कुछ गड़बड़ है';

  @override
  String get feedbackKindMessage => 'एक संदेश';

  @override
  String get feedbackKindMessageSub => 'और कुछ भी';

  @override
  String get feedbackHint => 'अपना संदेश लिखें';

  @override
  String get feedbackContact => 'ईमेल या फ़ोन';

  @override
  String get feedbackOptional => 'वैकल्पिक';

  @override
  String get feedbackContactHint => 'सिर्फ़ अगर आप जवाब चाहते हैं।';

  @override
  String get feedbackContactInvalid => 'ईमेल या फ़ोन नंबर लिखें';

  @override
  String get feedbackSubmit => 'भेजें';

  @override
  String get feedbackSent => 'धन्यवाद';

  @override
  String get feedbackSentBody =>
      'आपका संदेश हाज़री टीम तक पहुँच गया है। हर संदेश पढ़ा जाता है।';

  @override
  String get feedbackBackToday => 'आज पर वापस';

  @override
  String get feedbackAnother => 'और भेजें';

  @override
  String get feedbackLimit =>
      'आप आज पाँच संदेश भेज चुके हैं। कल और भेज सकते हैं।';

  @override
  String get feedbackFailed => 'संदेश नहीं भेजा जा सका। फिर से कोशिश करें।';

  @override
  String get privacyFeedbackTitle => 'अगर आप सुझाव भेजें';

  @override
  String get privacyFeedbackWhat =>
      'जब आप भेजें दबाते हैं: आपका संदेश, चुनी हुई किस्म, और ईमेल या फ़ोन नंबर अगर आप दें; प्रोफ़ाइल हो तो आपका नाम और शहर; हाज़री का वर्ज़न और फ़ोन का मॉडल। सिर्फ़ हाज़री टीम पढ़ती है।';

  @override
  String get saakhiNew => 'नई';

  @override
  String get storyQuizEyebrow => 'ख़ुद को परखें';

  @override
  String get storyQuizTap => 'एक जवाब चुनें। यह ऊपर कहानी में है।';

  @override
  String get storyQuizRight => 'सही।';

  @override
  String get storyQuizWrong => 'पूरा सही नहीं।';

  @override
  String get storyQuizMore => 'गुरमत क्विज़ में और सवाल';

  @override
  String get storyQuizPlay => 'क्विज़ खेलें';

  @override
  String storyQuizCount(int n, int total) {
    return 'सवाल $n / $total';
  }

  @override
  String get storyQuizNext => 'अगला सवाल';

  @override
  String get storyQuizSeeScore => 'अपना नतीजा देखें';

  @override
  String storyQuizScore(int right, int total) {
    return '$total में से $right सही';
  }

  @override
  String get storyQuizAgain => 'फिर से करें';

  @override
  String get privacyPhoneLiveAudio =>
      'लाइव समूह की नई रिकॉर्डिंग और उसके कैप्शन, जब हाज़री जारी करे: हाज़री के फ़ाइल स्टोरेज (Firebase Storage) से डाउनलोड होते हैं, आपके बारे में कुछ भेजे बिना, फिर इस फ़ोन में रहते हैं';

  @override
  String get privacyProfileLiveAudio =>
      'जब इस फ़ोन ने लाइव समूह की नई रिकॉर्डिंग डाउनलोड कर ली: कौन-सी (समूह और उसका वर्ज़न), ताकि हाज़री जान सके कि कितने फ़ोनों में यह है';

  @override
  String get noorName => 'नूर';

  @override
  String noorPartOf(int n, int total) {
    return 'नूर · $total में से $n';
  }

  @override
  String get noorAsk => 'नूर से संगत के बारे में सुनें';

  @override
  String get noorPause => 'रोकें';

  @override
  String get noorPlay => 'चलाएँ';

  @override
  String get noorSkip => 'आगे';

  @override
  String get noorClose => 'टूर बंद करें';

  @override
  String get noorExample => 'नमूना';

  @override
  String get noorExampleGroup => 'परिवार का जपुजी साहिब';

  @override
  String get noorTopic1 => 'संगत में स्वागत है';

  @override
  String get noorTopic2 => 'तीन लाइव समूह';

  @override
  String get noorTopic3 => 'सुनना, और कौन जुड़ा';

  @override
  String get noorTopic4 => 'संगत के अपने समूह';

  @override
  String get noorTopic5 => 'आपका अपना समूह';

  @override
  String get noorTopic6 => 'परिवार को आमंत्रित करें';

  @override
  String get noorTopic7 => 'समूह का ग्लोब';

  @override
  String get noorCompAsk => 'नूर से क्विज़ के बारे में सुनें';

  @override
  String get noorCompTopic1 => 'साहिबज़ादे शहीदी क्विज़';

  @override
  String get noorCompTopic2 => 'हर दिन एक राउंड';

  @override
  String get noorCompTopic3 => 'पाँच सवाल, 30 सेकंड, एक मौका';

  @override
  String get noorCompTopic4 => 'बराबर अंक, और आपका हाज़री कार्ड';

  @override
  String get noorCompTopic5 => 'इनाम और सर्टिफ़िकेट';

  @override
  String get noorCompTopic6 => 'सबको साथ जोड़ें';

  @override
  String get naamCountBar => 'वाहिगुरू गिनें';

  @override
  String naamCountToday(int count) {
    return 'आज $count';
  }

  @override
  String naamCountMalas(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count मालाएँ',
      one: '1 माला',
    );
    return '$_temp0';
  }

  @override
  String get naamCountHint => 'हर वाहिगुरू के लिए यहाँ छुएँ';

  @override
  String get naamCountHoldHint => 'एक घटाने के लिए दबाकर रखें';

  @override
  String get naamCountTakeBack => 'एक घटाएँ';

  @override
  String get naamCountReset => 'फिर से शुरू करें';

  @override
  String get naamCountResetTitle => 'आज की गिनती फिर से शुरू करें?';

  @override
  String naamCountResetBody(int count) {
    return 'आज के $count फिर 0 हो जाएँगे।';
  }

  @override
  String get naamCountVibrate => 'हर छुअन पर कंपन';

  @override
  String naamCountSpoken(int count) {
    return 'आज $count बार वाहिगुरू गिना';
  }

  @override
  String naamCountTodayOf(int bead) {
    return 'आज · 108 में से $bead';
  }

  @override
  String get naamCountAllTime => 'कुल';

  @override
  String get naamCountTabCount => 'गिनती';

  @override
  String get naamCountTabWeek => 'सप्ताह';

  @override
  String get naamWeekTitle => 'यह सप्ताह';

  @override
  String naamWeekBest(String day, String count) {
    return 'सबसे ज़्यादा $day, $count';
  }

  @override
  String get naamWeekEmptyTitle => 'इस सप्ताह अभी कोई गिनती नहीं';

  @override
  String get naamWeekEmptyBody =>
      'कुछ वाहिगुरू गिनें, सप्ताह का हर दिन यहाँ दिखेगा।';

  @override
  String get naamCountUndoTip =>
      'एक घटाएँ। आज फिर से शुरू करने के लिए दबाकर रखें';

  @override
  String get naamDiaryTitle => 'वाहिगुरू गिना';

  @override
  String get naamDiaryWhere => 'सिमरन टैब पर';

  @override
  String get compEyebrow => 'क्विज़ प्रतियोगिता';

  @override
  String compRoundOf(int n, int total) {
    return 'राउंड $n / $total';
  }

  @override
  String compRoundTitle(int n, String title) {
    return 'राउंड $n · $title';
  }

  @override
  String compYourPlace(int place) {
    return 'आपका स्थान #$place';
  }

  @override
  String compClosesIn(String time) {
    return '$time में बंद';
  }

  @override
  String compHoursMinutes(int h, int m) {
    return '$hघं $mमि';
  }

  @override
  String get compPlay => 'खेलें';

  @override
  String compPlayRound(int n) {
    return 'राउंड $n खेलें';
  }

  @override
  String compDoneToday(int n) {
    return 'आज का राउंड $n हो गया';
  }

  @override
  String get compLeaderboard => 'लीडरबोर्ड';

  @override
  String get compInviteFamily => 'परिवार को बुलाएँ';

  @override
  String compInviteText(String name, String date, String link) {
    return 'हाज़री में $name में मेरे साथ खेलें: हर दिन एक राउंड, पाँच सवाल, $date से। $link';
  }

  @override
  String get compLiveNow => 'अभी चल रहा';

  @override
  String get compPrizesTop3 => 'पहले 3 के लिए इनाम';

  @override
  String get compCertForAll => 'खेलने वाले हर किसी को प्रमाणपत्र मिलता है';

  @override
  String get compSee => 'देखें';

  @override
  String compStartsIn(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिनों में शुरू',
      one: 'कल शुरू',
      zero: 'आज शुरू',
    );
    return '$_temp0';
  }

  @override
  String compStartsOn(String date) {
    return '$date से शुरू';
  }

  @override
  String get compDays => 'दिन';

  @override
  String get compHrs => 'घंटे';

  @override
  String get compMins => 'मिनट';

  @override
  String get compStatRounds => 'राउंड';

  @override
  String compStatSeconds(int seconds) {
    return '$seconds सेकंड';
  }

  @override
  String get compStatAQuestion => 'हर सवाल';

  @override
  String get compStatPrizes => 'पहले 3 इनाम';

  @override
  String get compHowItWorks => 'यह कैसे चलता है';

  @override
  String compRuleRounds(int count) {
    return '$count राउंड, हर दिन एक, आधी रात से आधी रात तक (भारत का समय)';
  }

  @override
  String compRuleQuestions(int questions, int seconds) {
    return 'हर राउंड में $questions सवाल, हर एक के लिए $seconds सेकंड, सही जवाब के 10 अंक';
  }

  @override
  String compRuleOneTry(String date) {
    return 'हर राउंड एक बार। जवाब $date तक नहीं दिखाए जाते';
  }

  @override
  String get compRuleTie => 'बराबर अंक? कम कुल समय वाला आगे';

  @override
  String get compRuleProfile =>
      'कोई भी खेल सकता है। लीडरबोर्ड पर आपके नाम, प्रमाणपत्र और इनाम के लिए आपका हाज़री कार्ड चाहिए: नाम और शहर';

  @override
  String get compRounds => 'राउंड';

  @override
  String compRoundScore(int points, String time) {
    return '$points अंक · $time';
  }

  @override
  String get compRoundOpenToday => 'आज खुला';

  @override
  String get compRoundMissed => 'नहीं खेला';

  @override
  String compRoundOpens(String date) {
    return '$date को खुलेगा';
  }

  @override
  String get compPrizes => 'इनाम';

  @override
  String get compTest => 'टेस्ट';

  @override
  String compReadyBody(int questions, int seconds, String date) {
    return '$questions सवाल, हर एक के लिए $seconds सेकंड। सिर्फ़ एक बार। सही और ग़लत $date तक नहीं दिखाए जाते।';
  }

  @override
  String get compReadyLeave => 'अगर आप छोड़कर जाते हैं, घड़ी चलती रहती है।';

  @override
  String get compStart => 'शुरू करें';

  @override
  String compQuestionOf(int n, int total) {
    return 'सवाल $n / $total';
  }

  @override
  String compResultTitle(int n) {
    return 'राउंड $n हो गया';
  }

  @override
  String compPoints(int points) {
    return '$points अंक';
  }

  @override
  String compInTime(String time) {
    return '$time में';
  }

  @override
  String compAnswersOnDate(String date) {
    return 'कौन से जवाब सही थे, यह $date को खुलेगा।';
  }

  @override
  String get compBackToToday => 'हो गया';

  @override
  String get compOverall => 'कुल';

  @override
  String compRoundShort(int n) {
    return 'राउंड $n';
  }

  @override
  String compAfterRounds(int played, int total) {
    return '$total में से $played के बाद';
  }

  @override
  String get compAroundYou => 'आपके आस-पास';

  @override
  String get compYou => 'आप';

  @override
  String compFaster(int seconds, int place) {
    return 'इन्हीं अंकों के साथ $seconds सेकंड तेज़ होते तो आप #$place होते।';
  }

  @override
  String get compSeeTop => 'पहले 20 देखें';

  @override
  String get compBoardEmpty => 'अभी किसी ने नहीं खेला।';

  @override
  String compPlayed(int count) {
    return '$count ने खेला';
  }

  @override
  String get compPlayToSee => 'अपना स्थान देखने के लिए एक राउंड खेलें।';

  @override
  String get compAnswers => 'जवाब';

  @override
  String compYourAnswer(String choice) {
    return 'आपका जवाब: $choice';
  }

  @override
  String get compNotAnswered => 'जवाब नहीं दिया';

  @override
  String compAnswersClosed(String date) {
    return 'जवाब $date को खुलेंगे।';
  }

  @override
  String get compResultsOut => 'नतीजे आ गए हैं';

  @override
  String compYourResult(int points, int place, int players) {
    return '$points अंक · $players में से #$place';
  }

  @override
  String get compCertificate => 'आपका प्रमाणपत्र';

  @override
  String get compCertParticipation => 'सहभागिता प्रमाणपत्र';

  @override
  String get compCertMerit => 'योग्यता प्रमाणपत्र';

  @override
  String get compCertPresented => 'यह सम्मान सहित दिया जाता है';

  @override
  String compCertFor(String name) {
    return '$name में हिस्सा लेने के लिए';
  }

  @override
  String compCertForMerit(int place, String name) {
    return '$name में #$place स्थान के लिए';
  }

  @override
  String get compCertShare => 'साझा करें';

  @override
  String get compCertNeedPlay => 'अपना प्रमाणपत्र पाने के लिए एक राउंड खेलें।';

  @override
  String compCertShareText(String name, String link) {
    return 'हाज़री पर $name का मेरा प्रमाणपत्र। $link';
  }

  @override
  String get compPast => 'पिछली प्रतियोगिताएँ';

  @override
  String get compRoundClosed => 'यह राउंड अभी खुला नहीं है।';

  @override
  String get compAlreadyPlayed => 'आपने यह राउंड खेल लिया है।';

  @override
  String get compOffline => 'इंटरनेट नहीं। जाँचकर फिर कोशिश करें।';

  @override
  String get notifKindCompetition => 'क्विज़ प्रतियोगिता';

  @override
  String get notifKindCompetitionSub => 'हर राउंड वाले दिन याद';

  @override
  String get notifChannelCompetition => 'क्विज़ प्रतियोगिता';

  @override
  String compReminderTitle(String name, int n) {
    return '$name · राउंड $n';
  }

  @override
  String compReminderBody(String title) {
    return 'आज: $title। पाँच सवाल, हर एक के लिए 30 सेकंड। आधी रात तक खुला।';
  }

  @override
  String compLastCallBody(int n, String title) {
    return 'आख़िरी मौक़ा: राउंड $n आधी रात को बंद। $title।';
  }

  @override
  String get privacyProfileCompetition =>
      'जब आप क्विज़ प्रतियोगिता खेलते हैं: राउंड और हर जवाब, जिसका समय सर्वर पर गिना जाता है; प्रोफ़ाइल के साथ, इसके लीडरबोर्ड पर आपका पहला नाम, अंतिम नाम का पहला अक्षर, शहर, अंक और समय। प्रोफ़ाइल के बिना, जवाब गुमनाम साइन-इन से जाते हैं और किसी लीडरबोर्ड पर नहीं आते';

  @override
  String get compPointsLabel => 'आपके अंक';

  @override
  String get compPlaceLabel => 'आपका स्थान';

  @override
  String get compPlayingLabel => 'खेल रहे';

  @override
  String get compQuestionsLabel => 'सवाल';

  @override
  String get compEachLabel => 'हर एक';

  @override
  String get compTryLabel => 'बार';

  @override
  String get compLeaveTitle => 'क्या यह राउंड छोड़ना है?';

  @override
  String compLeaveBody(int n) {
    return 'अब तक के जवाब गिने जाएँगे। घड़ी चलती रहेगी, और राउंड $n फिर से नहीं खेला जा सकता।';
  }

  @override
  String get compLeave => 'छोड़ें';

  @override
  String get compKeepGoing => 'जारी रखें';

  @override
  String get compTimeUpNext => 'समय ख़त्म। यह सवाल बिना जवाब गिना जाएगा।';

  @override
  String get compLockedNext => 'जवाब सहेजा · अगला सवाल…';

  @override
  String compTapToLock(String date) {
    return 'जवाब पक्का करने के लिए छुएँ। सही जवाब $date को दिखाए जाएँगे।';
  }

  @override
  String get compThisRound => 'यह राउंड';

  @override
  String compNextOpens(int n) {
    return 'राउंड $n आधी रात को खुलेगा (भारत का समय)';
  }

  @override
  String get compRetry => 'फिर कोशिश करें';

  @override
  String compYouGot(int right, int total) {
    return 'आपके $total में से $right सही';
  }

  @override
  String get compRight => 'सही';

  @override
  String get compWrong => 'ग़लत';

  @override
  String get compMakeCard => 'अपना हाज़री कार्ड बनाएँ';

  @override
  String get compNoCardNote =>
      'आप इसके बिना भी खेल सकते हैं। लीडरबोर्ड पर अपना नाम दिखाने, प्रमाणपत्र और इनाम के लिए अपना हाज़री कार्ड बनाएँ: नाम और शहर।';

  @override
  String compWouldPlace(int place) {
    return 'आपके अंकों से आप #$place पर होते';
  }

  @override
  String compDateRange(String from, String to) {
    return '$from – $to';
  }

  @override
  String get compHours => 'घंटे';

  @override
  String get compPrizesShort => 'इनाम';

  @override
  String get compInvite => 'बुलाएँ';

  @override
  String compInDays(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count दिन',
      one: '1 दिन',
    );
    return '$_temp0';
  }

  @override
  String get compTop3 => 'पहले 3';

  @override
  String get compPrizeDetails => 'विवरण';

  @override
  String compPlayNowLeft(int hours) {
    return 'अभी खेलें · $hours घंटे बाकी';
  }

  @override
  String get compHowRoundTitle => 'हर दिन एक राउंड';

  @override
  String get compHowRoundSub =>
      'आधी रात को खुलता है, रात 11:59 बजे बंद (भारत का समय)';

  @override
  String compHowQTitle(int count) {
    return '$count सवाल';
  }

  @override
  String get compHowQSub => 'उस दिन सबके लिए एक जैसे';

  @override
  String compHowSecTitle(int count) {
    return 'हर एक के लिए $count सेकंड';
  }

  @override
  String get compHowSecSub => 'सही जवाब के 10 अंक; जवाब न दिया तो गलत';

  @override
  String get compHowTryTitle => 'एक ही मौका';

  @override
  String compHowTrySub(String date) {
    return 'जवाब $date को खुलेंगे';
  }

  @override
  String get compHowTieTitle => 'बराबर अंक: तेज़ जीते';

  @override
  String get compHowTieSub => 'समय सर्वर गिनता है';

  @override
  String get compHowCardTitle => 'आपका हाज़री कार्ड';

  @override
  String get compHowCardSub => 'लीडरबोर्ड पर आपका नाम लाता है';

  @override
  String get compInviteToPlay => 'परिवार को खेलने के लिए बुलाएँ';

  @override
  String get compInviteToPlaySub => 'उन्हें तस्वीर और हाज़री का लिंक मिलेगा';

  @override
  String get compInviteHook => 'आप साके के बारे में कितना जानते हैं?';

  @override
  String compInviteJoin(String name, String dates) {
    return '$dates दुनिया भर के सिख परिवारों के साथ $name में शामिल हों।';
  }

  @override
  String get compInviteWhyPrizes => 'सिख इतिहास की किताबें जीतें';

  @override
  String get compInviteWhyCert => 'आपके नाम का प्रमाणपत्र';

  @override
  String get compInviteWhyFamily => 'पूरे परिवार के साथ खेलें';

  @override
  String get compInviteFree => 'मुफ़्त · कोई विज्ञापन नहीं · कोई साइन-अप नहीं';

  @override
  String get compFreeOn => 'मुफ़्त';

  @override
  String get compGooglePlay => 'Google Play';

  @override
  String get compMiniQuestions => 'सवाल';

  @override
  String get compMiniEach => 'हर एक';

  @override
  String compInviteMessage(String name, String from, String to, String link) {
    return 'वाहिगुरु जी का खालसा, वाहिगुरु जी की फ़तह 🙏\n\nहम चार साहिबज़ादों के साके के बारे में कितना जानते हैं? $from से $to तक हाज़री में $name हो रहा है: हर दिन पाँच सवाल, पहले 3 के लिए इनाम, और खेलने वाले हर किसी को प्रमाणपत्र।\n\nआइए परिवार के साथ खेलें। हाज़री मुफ़्त है, बिना विज्ञापन और बिना साइन-अप के 👇\n$link';
  }

  @override
  String get todayStreakNone => 'दिन अब तक';

  @override
  String get todayStreakToday => 'आज';

  @override
  String get compCertWord => 'प्रमाणपत्र';

  @override
  String get compCertOfParticipation => 'भागीदारी का';

  @override
  String get compCertOfMerit => 'योग्यता का';

  @override
  String get compCertProudly => 'यह गर्व से भेंट किया जाता है';

  @override
  String compCertForLong(String name, String from, String to) {
    return 'चार साहिबज़ादों और माता गुजरी जी की याद में $from से $to तक हाज़री पर हुए $name में भाग लेने के लिए।';
  }

  @override
  String compCertForMeritLong(
    String place,
    String name,
    String from,
    String to,
  ) {
    return 'चार साहिबज़ादों और माता गुजरी जी की याद में $from से $to तक हाज़री पर हुए $name में $place स्थान पाने के लिए।';
  }

  @override
  String get compPlace1st => 'पहला';

  @override
  String get compPlace2nd => 'दूसरा';

  @override
  String get compPlace3rd => 'तीसरा';

  @override
  String compCertRoundsOf(int played, int total) {
    return '$total में से $played';
  }

  @override
  String get compCertRoundsLabel => 'राउंड';

  @override
  String get compCertPointsLabel => 'अंक';

  @override
  String get compCertPlaceLabel => 'स्थान';

  @override
  String get compCertDateOfIssue => 'जारी करने की तारीख़';

  @override
  String get compCertSignedFor => 'हाज़री की ओर से';

  @override
  String compCertNumber(String number) {
    return 'सं. $number';
  }

  @override
  String get compStartsInLabel => 'शुरू होने में';

  @override
  String get quizBoardAllTimeEyebrow => 'लीडरबोर्ड · अब तक';

  @override
  String quizYouAreAt(int place) {
    return 'आप #$place हैं';
  }

  @override
  String get quizNotOnBoardYet => 'बोर्ड पर आने के लिए एक क्विज़ खेलें';

  @override
  String get quizYourPoints => 'आपके अंक';

  @override
  String compCertLocked(String date) {
    return '$date तक बंद';
  }

  @override
  String get compCertLockedSub => 'आख़िरी राउंड के बाद खुलेगा';

  @override
  String compCertRoundsPlayed(int played, int total) {
    return '$total में से $played राउंड खेले';
  }

  @override
  String get compCertOnItsWay => 'आपका प्रमाणपत्र तैयार हो रहा है';

  @override
  String compCertOnItsWayBody(int played, int total) {
    return 'यह आख़िरी राउंड के बाद आपके अंतिम अंकों और स्थान के साथ खुलेगा। अब तक $total में से $played राउंड खेले।';
  }

  @override
  String compCertShareOpens(String date) {
    return '$date को साझा कर सकेंगे';
  }

  @override
  String get compCertNonePlayed =>
      'आपने इस प्रतियोगिता का कोई राउंड नहीं खेला, इसलिए इस बार प्रमाणपत्र नहीं है।';

  @override
  String compMissedBody(int missed, int n, int left) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: 'अभी $left राउंड बाकी हैं',
      one: 'यह आख़िरी राउंड है',
    );
    return 'आपका राउंड $missed छूट गया। राउंड $n आधी रात तक खुला है, $_temp0।';
  }

  @override
  String compLateJoin(int left) {
    String _temp0 = intl.Intl.pluralLogic(
      left,
      locale: localeName,
      other: '$left राउंड बाकी हैं। एक भी खेलें और प्रमाणपत्र पाएँ।',
      one: 'एक राउंड बाकी है। आज खेलें और प्रमाणपत्र पाएँ।',
    );
    return '$_temp0';
  }

  @override
  String get compWinnersAnnounced => 'विजेताओं की घोषणा';

  @override
  String get compYouWon1 => 'आपने पहला स्थान जीता';

  @override
  String get compYouWon2 => 'आपने दूसरा स्थान जीता';

  @override
  String get compYouWon3 => 'आपने तीसरा स्थान जीता';

  @override
  String compWinnerContact(String ways) {
    return 'इनाम भेजने के लिए हम आपसे $ways पर संपर्क करेंगे।';
  }

  @override
  String get compWinnerNoContact =>
      'अपने हाज़री कार्ड में ईमेल या फ़ोन जोड़ें ताकि हम इनाम के बारे में आप तक पहुँच सकें।';

  @override
  String get compYourCertificate => 'आपका प्रमाणपत्र';

  @override
  String get compCheckDetails => 'मेरी जानकारी देखें';

  @override
  String get compAddContact => 'संपर्क जोड़ें';

  @override
  String get naamCountVibrateShort => 'कंपन';

  @override
  String get simranDoneChip => 'आज हो गया';

  @override
  String simranSitAgain(int count) {
    return 'फिर बैठें · $count मिनट';
  }
}
