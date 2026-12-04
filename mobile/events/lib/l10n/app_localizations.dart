import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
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
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In ar, this message translates to:
  /// **'مراسم'**
  String get appTitle;

  /// No description provided for @welcomeBack.
  ///
  /// In ar, this message translates to:
  /// **'مرحباً بعودتك'**
  String get welcomeBack;

  /// No description provided for @loginSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'قم بتسجيل الدخول لمتابعة إدارة فعالياتك.'**
  String get loginSubtitle;

  /// No description provided for @emailLabel.
  ///
  /// In ar, this message translates to:
  /// **'البريد الإلكتروني'**
  String get emailLabel;

  /// No description provided for @emailHint.
  ///
  /// In ar, this message translates to:
  /// **'أدخل بريدك الإلكتروني'**
  String get emailHint;

  /// No description provided for @passwordLabel.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور'**
  String get passwordLabel;

  /// No description provided for @passwordHint.
  ///
  /// In ar, this message translates to:
  /// **'أدخل كلمة المرور'**
  String get passwordHint;

  /// No description provided for @forgotPassword.
  ///
  /// In ar, this message translates to:
  /// **'هل نسيت كلمة المرور؟'**
  String get forgotPassword;

  /// No description provided for @or.
  ///
  /// In ar, this message translates to:
  /// **'أو'**
  String get or;

  /// No description provided for @continueWithGoogle.
  ///
  /// In ar, this message translates to:
  /// **'المتابعة باستخدام Google'**
  String get continueWithGoogle;

  /// No description provided for @createAccount.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء حساب'**
  String get createAccount;

  /// No description provided for @signIn.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الدخول'**
  String get signIn;

  /// No description provided for @signingIn.
  ///
  /// In ar, this message translates to:
  /// **'جاري تسجيل الدخول...'**
  String get signingIn;

  /// No description provided for @validationRequired.
  ///
  /// In ar, this message translates to:
  /// **'هذا الحقل مطلوب'**
  String get validationRequired;

  /// No description provided for @validationEmail.
  ///
  /// In ar, this message translates to:
  /// **'يرجى إدخال بريد إلكتروني صحيح'**
  String get validationEmail;

  /// No description provided for @validationPassword.
  ///
  /// In ar, this message translates to:
  /// **'يجب أن تتكون كلمة المرور من 6 أحرف على الأقل'**
  String get validationPassword;

  /// No description provided for @stepXofY.
  ///
  /// In ar, this message translates to:
  /// **'الخطوة {current} من {total}'**
  String stepXofY(int current, int total);

  /// No description provided for @createYourAccount.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء حسابك'**
  String get createYourAccount;

  /// No description provided for @signupSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ إدارة فعالياتك مع مراسم.'**
  String get signupSubtitle;

  /// No description provided for @workspaceSlug.
  ///
  /// In ar, this message translates to:
  /// **'رابط مساحة العمل'**
  String get workspaceSlug;

  /// No description provided for @workspaceSlugHint.
  ///
  /// In ar, this message translates to:
  /// **'مثال: شركتي'**
  String get workspaceSlugHint;

  /// No description provided for @subdomainLabel.
  ///
  /// In ar, this message translates to:
  /// **'نطاق فرعي'**
  String get subdomainLabel;

  /// No description provided for @firstNameLabel.
  ///
  /// In ar, this message translates to:
  /// **'الاسم الأول'**
  String get firstNameLabel;

  /// No description provided for @firstNameHint.
  ///
  /// In ar, this message translates to:
  /// **'مثال: أحمد'**
  String get firstNameHint;

  /// No description provided for @lastNameLabel.
  ///
  /// In ar, this message translates to:
  /// **'اسم العائلة'**
  String get lastNameLabel;

  /// No description provided for @lastNameHint.
  ///
  /// In ar, this message translates to:
  /// **'مثال: محمد'**
  String get lastNameHint;

  /// No description provided for @checkingAvailability.
  ///
  /// In ar, this message translates to:
  /// **'جاري التحقق من التوفر...'**
  String get checkingAvailability;

  /// No description provided for @workspaceAvailable.
  ///
  /// In ar, this message translates to:
  /// **'مساحة العمل متاحة!'**
  String get workspaceAvailable;

  /// No description provided for @workspaceTaken.
  ///
  /// In ar, this message translates to:
  /// **'مساحة العمل مأخوذة بالفعل'**
  String get workspaceTaken;

  /// No description provided for @continueBtn.
  ///
  /// In ar, this message translates to:
  /// **'متابعة'**
  String get continueBtn;

  /// No description provided for @accountDetails.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل الحساب'**
  String get accountDetails;

  /// No description provided for @accountDetailsSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'قم بإعداد بيانات الدخول الخاصة بك.'**
  String get accountDetailsSubtitle;

  /// No description provided for @phoneTab.
  ///
  /// In ar, this message translates to:
  /// **'هاتف'**
  String get phoneTab;

  /// No description provided for @emailTab.
  ///
  /// In ar, this message translates to:
  /// **'بريد'**
  String get emailTab;

  /// No description provided for @phoneLabel.
  ///
  /// In ar, this message translates to:
  /// **'رقم الهاتف'**
  String get phoneLabel;

  /// No description provided for @phoneHint.
  ///
  /// In ar, this message translates to:
  /// **'مثال: +1234567890'**
  String get phoneHint;

  /// No description provided for @passwordCreateHint.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء كلمة مرور'**
  String get passwordCreateHint;

  /// No description provided for @sendCode.
  ///
  /// In ar, this message translates to:
  /// **'إرسال الرمز'**
  String get sendCode;

  /// No description provided for @sendingCode.
  ///
  /// In ar, this message translates to:
  /// **'جاري الإرسال...'**
  String get sendingCode;

  /// No description provided for @verifyCode.
  ///
  /// In ar, this message translates to:
  /// **'تحقق من الرمز'**
  String get verifyCode;

  /// No description provided for @verifyCodeSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'أدخل الرمز المكون من 6 أرقام المرسل إلى {device}.'**
  String verifyCodeSubtitle(String device);

  /// No description provided for @provisioning.
  ///
  /// In ar, this message translates to:
  /// **'جاري إعداد مساحة العمل الخاصة بك...'**
  String get provisioning;

  /// No description provided for @didntReceiveCode.
  ///
  /// In ar, this message translates to:
  /// **'لم تتلقَ الرمز؟'**
  String get didntReceiveCode;

  /// No description provided for @resendIn.
  ///
  /// In ar, this message translates to:
  /// **'إعادة الإرسال بعد {seconds}ث'**
  String resendIn(int seconds);

  /// No description provided for @resendCode.
  ///
  /// In ar, this message translates to:
  /// **'إعادة إرسال الرمز'**
  String get resendCode;

  /// No description provided for @verifyAndComplete.
  ///
  /// In ar, this message translates to:
  /// **'تحقق وإكمال'**
  String get verifyAndComplete;

  /// No description provided for @onboarding1Title.
  ///
  /// In ar, this message translates to:
  /// **'نظّم فعالياتك من مكان واحد'**
  String get onboarding1Title;

  /// No description provided for @onboarding1Desc.
  ///
  /// In ar, this message translates to:
  /// **'الصالات والضيوف والدعوات، كلها من هاتفك.'**
  String get onboarding1Desc;

  /// No description provided for @onboarding2Title.
  ///
  /// In ar, this message translates to:
  /// **'ادعُ ضيوفك عبر واتساب'**
  String get onboarding2Title;

  /// No description provided for @onboarding2Desc.
  ///
  /// In ar, this message translates to:
  /// **'أرسل دعوات شخصية واستلم التأكيدات مع تذكرة QR.'**
  String get onboarding2Desc;

  /// No description provided for @onboarding3Title.
  ///
  /// In ar, this message translates to:
  /// **'استقبال سريع حتى بدون إنترنت'**
  String get onboarding3Title;

  /// No description provided for @onboarding3Desc.
  ///
  /// In ar, this message translates to:
  /// **'امسح رموز QR عند البوابة، وتتم المزامنة عند عودة الاتصال.'**
  String get onboarding3Desc;

  /// No description provided for @intro1Title.
  ///
  /// In ar, this message translates to:
  /// **'نظّم فعالياتك من مكان واحد'**
  String get intro1Title;

  /// No description provided for @intro1Subtitle.
  ///
  /// In ar, this message translates to:
  /// **'الصالات والضيوف والدعوات، كلها من هاتفك.'**
  String get intro1Subtitle;

  /// No description provided for @intro2Title.
  ///
  /// In ar, this message translates to:
  /// **'ادعُ ضيوفك عبر واتساب'**
  String get intro2Title;

  /// No description provided for @intro2Subtitle.
  ///
  /// In ar, this message translates to:
  /// **'أرسل دعوات شخصية واستلم التأكيدات مع تذكرة QR.'**
  String get intro2Subtitle;

  /// No description provided for @intro3Title.
  ///
  /// In ar, this message translates to:
  /// **'استقبال سريع حتى بدون إنترنت'**
  String get intro3Title;

  /// No description provided for @intro3Subtitle.
  ///
  /// In ar, this message translates to:
  /// **'امسح رموز QR عند البوابة، وتتم المزامنة عند عودة الاتصال.'**
  String get intro3Subtitle;

  /// No description provided for @skip.
  ///
  /// In ar, this message translates to:
  /// **'تخطي'**
  String get skip;

  /// No description provided for @alreadyHaveAccount.
  ///
  /// In ar, this message translates to:
  /// **'لدي حساب بالفعل'**
  String get alreadyHaveAccount;

  /// No description provided for @nextBtn.
  ///
  /// In ar, this message translates to:
  /// **'التالي'**
  String get nextBtn;

  /// No description provided for @getStartedBtn.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ الآن'**
  String get getStartedBtn;

  /// No description provided for @serverError.
  ///
  /// In ar, this message translates to:
  /// **'حدث خطأ في الاتصال بالسيرفر'**
  String get serverError;

  /// No description provided for @loading.
  ///
  /// In ar, this message translates to:
  /// **'جاري التحميل...'**
  String get loading;

  /// No description provided for @invalidCredentials.
  ///
  /// In ar, this message translates to:
  /// **'اسم المستخدم أو كلمة المرور غير صحيحة'**
  String get invalidCredentials;

  /// No description provided for @validationInvalidEmail.
  ///
  /// In ar, this message translates to:
  /// **'الرجاء إدخال بريد إلكتروني صحيح'**
  String get validationInvalidEmail;

  /// No description provided for @usernameLabel.
  ///
  /// In ar, this message translates to:
  /// **'اسم المستخدم'**
  String get usernameLabel;

  /// No description provided for @usernameHint.
  ///
  /// In ar, this message translates to:
  /// **'اختر اسم مستخدم'**
  String get usernameHint;

  /// No description provided for @validationPasswordLength.
  ///
  /// In ar, this message translates to:
  /// **'يجب أن تتكون كلمة المرور من 8 أحرف على الأقل'**
  String get validationPasswordLength;

  /// No description provided for @confirmPasswordLabel.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد كلمة المرور'**
  String get confirmPasswordLabel;

  /// No description provided for @confirmPasswordHint.
  ///
  /// In ar, this message translates to:
  /// **'أعد إدخال كلمة المرور'**
  String get confirmPasswordHint;

  /// No description provided for @validationPasswordMismatch.
  ///
  /// In ar, this message translates to:
  /// **'كلمتا المرور غير متطابقتين'**
  String get validationPasswordMismatch;

  /// No description provided for @yourDevice.
  ///
  /// In ar, this message translates to:
  /// **'جهازك'**
  String get yourDevice;

  /// No description provided for @provisioningWorkspace.
  ///
  /// In ar, this message translates to:
  /// **'جاري إعداد مساحة العمل الخاصة بك...'**
  String get provisioningWorkspace;

  /// No description provided for @googleSignIn.
  ///
  /// In ar, this message translates to:
  /// **'المتابعة باستخدام جوجل'**
  String get googleSignIn;

  /// No description provided for @homeTitle.
  ///
  /// In ar, this message translates to:
  /// **'الرئيسية'**
  String get homeTitle;

  /// No description provided for @roleLabel.
  ///
  /// In ar, this message translates to:
  /// **'الدور'**
  String get roleLabel;

  /// No description provided for @tenantLabel.
  ///
  /// In ar, this message translates to:
  /// **'مساحة العمل'**
  String get tenantLabel;

  /// No description provided for @testApiCallBtn.
  ///
  /// In ar, this message translates to:
  /// **'اختبار الاتصال'**
  String get testApiCallBtn;

  /// No description provided for @logoutTooltip.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الخروج'**
  String get logoutTooltip;

  /// No description provided for @toastSuccess.
  ///
  /// In ar, this message translates to:
  /// **'نجاح'**
  String get toastSuccess;

  /// No description provided for @toastError.
  ///
  /// In ar, this message translates to:
  /// **'خطأ'**
  String get toastError;

  /// No description provided for @toastWarning.
  ///
  /// In ar, this message translates to:
  /// **'تحذير'**
  String get toastWarning;

  /// No description provided for @toastInfo.
  ///
  /// In ar, this message translates to:
  /// **'معلومات'**
  String get toastInfo;

  /// No description provided for @settingsTitle.
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات'**
  String get settingsTitle;

  /// No description provided for @settingsSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'تفضيلات التطبيق وإعدادات مساحة العمل'**
  String get settingsSubtitle;

  /// No description provided for @appearanceSection.
  ///
  /// In ar, this message translates to:
  /// **'المظهر'**
  String get appearanceSection;

  /// No description provided for @appearanceSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'خصص مظهر جيتس فلو على جهازك'**
  String get appearanceSubtitle;

  /// No description provided for @themeModeLabel.
  ///
  /// In ar, this message translates to:
  /// **'نمط السمة'**
  String get themeModeLabel;

  /// No description provided for @lightTheme.
  ///
  /// In ar, this message translates to:
  /// **'فاتح'**
  String get lightTheme;

  /// No description provided for @darkTheme.
  ///
  /// In ar, this message translates to:
  /// **'داكن'**
  String get darkTheme;

  /// No description provided for @systemTheme.
  ///
  /// In ar, this message translates to:
  /// **'تلقائي'**
  String get systemTheme;

  /// No description provided for @languageSection.
  ///
  /// In ar, this message translates to:
  /// **'اللغة'**
  String get languageSection;

  /// No description provided for @languageSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'اختر لغة العرض المفضلة'**
  String get languageSubtitle;

  /// No description provided for @arabicLanguage.
  ///
  /// In ar, this message translates to:
  /// **'العربية'**
  String get arabicLanguage;

  /// No description provided for @englishLanguage.
  ///
  /// In ar, this message translates to:
  /// **'English'**
  String get englishLanguage;

  /// No description provided for @workspaceSection.
  ///
  /// In ar, this message translates to:
  /// **'مساحة العمل والحساب'**
  String get workspaceSection;

  /// No description provided for @aboutSection.
  ///
  /// In ar, this message translates to:
  /// **'حول التطبيق'**
  String get aboutSection;

  /// No description provided for @versionLabel.
  ///
  /// In ar, this message translates to:
  /// **'الإصدار'**
  String get versionLabel;

  /// No description provided for @onboardingAddVenueTitle.
  ///
  /// In ar, this message translates to:
  /// **'إضافة مكان الفعالية'**
  String get onboardingAddVenueTitle;

  /// No description provided for @onboardingAddVenueSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'حدد موقع صالتك أو قاعتك على الخريطة لإنشاء روابط توجيه دقيقة للمدعوين.'**
  String get onboardingAddVenueSubtitle;

  /// No description provided for @onboardingCreateEventTitle.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء أول فعالية'**
  String get onboardingCreateEventTitle;

  /// No description provided for @onboardingCreateEventSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'حدد موعد فعاليتك القادمة واربطها بالقاعة التي قمت بإضافتها.'**
  String get onboardingCreateEventSubtitle;

  /// No description provided for @onboardingAddGuestsTitle.
  ///
  /// In ar, this message translates to:
  /// **'إضافة المدعوين'**
  String get onboardingAddGuestsTitle;

  /// No description provided for @onboardingAddGuestsSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'الصق الأسماء وأرقام الهواتف أدناه. يمكنك مراجعة الدعوات وإرسالها لاحقاً.'**
  String get onboardingAddGuestsSubtitle;

  /// No description provided for @onboardingAddStaffTitle.
  ///
  /// In ar, this message translates to:
  /// **'إضافة طاقم البوابة'**
  String get onboardingAddStaffTitle;

  /// No description provided for @onboardingAddStaffSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'أنشئ حسابات لمنظمي البوابة. يمكنهم فقط استخدام ماسح الرمز لتسجيل الحضور.'**
  String get onboardingAddStaffSubtitle;

  /// No description provided for @onboardingDoneTitle.
  ///
  /// In ar, this message translates to:
  /// **'مساحة العمل جاهزة!'**
  String get onboardingDoneTitle;

  /// No description provided for @onboardingDoneSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'تم إعداد مكان الفعالية بنجاح وأصبح جاهزاً لاستقبال الفعاليات.'**
  String get onboardingDoneSubtitle;

  /// No description provided for @skipForNow.
  ///
  /// In ar, this message translates to:
  /// **'تخطي الآن'**
  String get skipForNow;

  /// No description provided for @saveVenueAndContinue.
  ///
  /// In ar, this message translates to:
  /// **'حفظ المكان والمتابعة'**
  String get saveVenueAndContinue;

  /// No description provided for @createEventAndContinue.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء الفعالية والمتابعة'**
  String get createEventAndContinue;

  /// No description provided for @saveGuestsAndContinue.
  ///
  /// In ar, this message translates to:
  /// **'حفظ المدعوين والمتابعة'**
  String get saveGuestsAndContinue;

  /// No description provided for @addStaffAndFinish.
  ///
  /// In ar, this message translates to:
  /// **'إضافة الطاقم والإنهاء'**
  String get addStaffAndFinish;

  /// No description provided for @goToDashboard.
  ///
  /// In ar, this message translates to:
  /// **'الانتقال إلى لوحة التحكم'**
  String get goToDashboard;

  /// No description provided for @selectLocationOnMap.
  ///
  /// In ar, this message translates to:
  /// **'حدد الموقع على الخريطة *'**
  String get selectLocationOnMap;

  /// No description provided for @useCurrentLocation.
  ///
  /// In ar, this message translates to:
  /// **'استخدام الموقع الحالي'**
  String get useCurrentLocation;

  /// No description provided for @navHome.
  ///
  /// In ar, this message translates to:
  /// **'الرئيسية'**
  String get navHome;

  /// No description provided for @navEvents.
  ///
  /// In ar, this message translates to:
  /// **'الفعاليات'**
  String get navEvents;

  /// No description provided for @navGuests.
  ///
  /// In ar, this message translates to:
  /// **'المدعوين'**
  String get navGuests;

  /// No description provided for @navTasks.
  ///
  /// In ar, this message translates to:
  /// **'المهام'**
  String get navTasks;

  /// No description provided for @navMore.
  ///
  /// In ar, this message translates to:
  /// **'المزيد'**
  String get navMore;

  /// No description provided for @navProfile.
  ///
  /// In ar, this message translates to:
  /// **'الملف الشخصي'**
  String get navProfile;

  /// No description provided for @navHelp.
  ///
  /// In ar, this message translates to:
  /// **'المساعدة والدعم'**
  String get navHelp;

  /// No description provided for @navStaff.
  ///
  /// In ar, this message translates to:
  /// **'إدارة الطاقم'**
  String get navStaff;

  /// No description provided for @navAnalytics.
  ///
  /// In ar, this message translates to:
  /// **'التحليلات'**
  String get navAnalytics;

  /// No description provided for @navSettings.
  ///
  /// In ar, this message translates to:
  /// **'الإعدادات'**
  String get navSettings;

  /// No description provided for @logOut.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الخروج'**
  String get logOut;

  /// No description provided for @workspace.
  ///
  /// In ar, this message translates to:
  /// **'مساحة العمل'**
  String get workspace;

  /// No description provided for @quickActions.
  ///
  /// In ar, this message translates to:
  /// **'الإجراءات السريعة'**
  String get quickActions;

  /// No description provided for @createVenue.
  ///
  /// In ar, this message translates to:
  /// **'إضافة مكان'**
  String get createVenue;

  /// No description provided for @createEvent.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء فعالية'**
  String get createEvent;

  /// No description provided for @scanTicket.
  ///
  /// In ar, this message translates to:
  /// **'مسح التذكرة'**
  String get scanTicket;

  /// No description provided for @gateLookup.
  ///
  /// In ar, this message translates to:
  /// **'بحث البوابة'**
  String get gateLookup;

  /// No description provided for @addTask.
  ///
  /// In ar, this message translates to:
  /// **'إضافة مهمة'**
  String get addTask;

  /// No description provided for @venueInfo.
  ///
  /// In ar, this message translates to:
  /// **'بيانات المكان'**
  String get venueInfo;

  /// No description provided for @eventLiveNow.
  ///
  /// In ar, this message translates to:
  /// **'🔴 الفعالية مباشرة الآن • البوابات مفتوحة'**
  String get eventLiveNow;

  /// No description provided for @startsToday.
  ///
  /// In ar, this message translates to:
  /// **'تبدأ اليوم'**
  String get startsToday;

  /// No description provided for @startsInDays.
  ///
  /// In ar, this message translates to:
  /// **'تبدأ خلال {days} أيام'**
  String startsInDays(int days);

  /// No description provided for @eventDashboard.
  ///
  /// In ar, this message translates to:
  /// **'لوحة الفعالية'**
  String get eventDashboard;

  /// No description provided for @postEventWrapUp.
  ///
  /// In ar, this message translates to:
  /// **'تقرير ما بعد الفعالية والحضور'**
  String get postEventWrapUp;

  /// No description provided for @needsAttention.
  ///
  /// In ar, this message translates to:
  /// **'يحتاج إلى انتباه'**
  String get needsAttention;

  /// No description provided for @allClear.
  ///
  /// In ar, this message translates to:
  /// **'الوضع مستقر'**
  String get allClear;

  /// No description provided for @alertsPending.
  ///
  /// In ar, this message translates to:
  /// **'{count} تنبيهات معلقة ←'**
  String alertsPending(int count);

  /// No description provided for @noPendingAlerts.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد تنبيهات معلقة'**
  String get noPendingAlerts;

  /// No description provided for @teamTasks.
  ///
  /// In ar, this message translates to:
  /// **'مهام الفريق'**
  String get teamTasks;

  /// No description provided for @activeShiftView.
  ///
  /// In ar, this message translates to:
  /// **'الوردية النشطة • عرض ←'**
  String get activeShiftView;

  /// No description provided for @viewDuties.
  ///
  /// In ar, this message translates to:
  /// **'عرض المهام ←'**
  String get viewDuties;

  /// No description provided for @arrivedBreakdown.
  ///
  /// In ar, this message translates to:
  /// **'وصلوا • التفاصيل ←'**
  String get arrivedBreakdown;

  /// No description provided for @venueTbd.
  ///
  /// In ar, this message translates to:
  /// **'المكان قيد التحديد'**
  String get venueTbd;

  /// No description provided for @detailsArrow.
  ///
  /// In ar, this message translates to:
  /// **'التفاصيل ←'**
  String get detailsArrow;

  /// No description provided for @step1CreateFirstVenue.
  ///
  /// In ar, this message translates to:
  /// **'الخطوة 1: إنشاء المكان الأول'**
  String get step1CreateFirstVenue;

  /// No description provided for @step1CreateFirstVenueDesc.
  ///
  /// In ar, this message translates to:
  /// **'قبل إنشاء فعالياتك، قم بإضافة قاعتك أو مكان مناسبتك الأولى للبدء.'**
  String get step1CreateFirstVenueDesc;

  /// No description provided for @createFirstVenueBtn.
  ///
  /// In ar, this message translates to:
  /// **'إضافة المكان الأول'**
  String get createFirstVenueBtn;

  /// No description provided for @step2CreateFirstEvent.
  ///
  /// In ar, this message translates to:
  /// **'الخطوة 2: إنشاء أول فعالية'**
  String get step2CreateFirstEvent;

  /// No description provided for @step2CreateFirstEventDesc.
  ///
  /// In ar, this message translates to:
  /// **'مكان فعاليتك جاهز! أنشئ فعاليتك الأولى لتنظيم الدعوات وتوزيع الطاولات وتسجيل الدخول.'**
  String get step2CreateFirstEventDesc;

  /// No description provided for @createFirstEventBtn.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء الفعالية الأولى'**
  String get createFirstEventBtn;

  /// No description provided for @noAssignedEventsStaff.
  ///
  /// In ar, this message translates to:
  /// **'لم يتم تكليفك بأي فعاليات حتى الآن. اسحب للأسفل للتحديث أو تواصل مع المنظم.'**
  String get noAssignedEventsStaff;

  /// No description provided for @pullToRefresh.
  ///
  /// In ar, this message translates to:
  /// **'اسحب للأسفل للتحديث'**
  String get pullToRefresh;

  /// No description provided for @setupAddGuestsTitle.
  ///
  /// In ar, this message translates to:
  /// **'إعداد: إضافة المدعوين'**
  String get setupAddGuestsTitle;

  /// No description provided for @setupAddGuestsDesc.
  ///
  /// In ar, this message translates to:
  /// **'فعاليتك جاهزة! أضف قائمة ضيوفك لبدء تتبع الدعوات وتأكيدات الحضور.'**
  String get setupAddGuestsDesc;

  /// No description provided for @addGuestsBtn.
  ///
  /// In ar, this message translates to:
  /// **'إضافة مدعوين'**
  String get addGuestsBtn;

  /// No description provided for @setupReadyToInviteTitle.
  ///
  /// In ar, this message translates to:
  /// **'إعداد: جاهز لإرسال الدعوات'**
  String get setupReadyToInviteTitle;

  /// No description provided for @setupReadyToInviteDesc.
  ///
  /// In ar, this message translates to:
  /// **'لديك {count} من المدعوين الجاهزين. راجع التذاكر وأرسل الدعوات.'**
  String setupReadyToInviteDesc(int count);

  /// No description provided for @sendInvitesBtn.
  ///
  /// In ar, this message translates to:
  /// **'إرسال الدعوات'**
  String get sendInvitesBtn;

  /// No description provided for @scanTicketTooltip.
  ///
  /// In ar, this message translates to:
  /// **'انقر: مسح الرمز QR | اضغط مطولاً: بحث يدوي'**
  String get scanTicketTooltip;

  /// No description provided for @eventsHeader.
  ///
  /// In ar, this message translates to:
  /// **'الفعاليات'**
  String get eventsHeader;

  /// No description provided for @createEventTooltip.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء فعالية'**
  String get createEventTooltip;

  /// No description provided for @noEventsTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد فعاليات'**
  String get noEventsTitle;

  /// No description provided for @noEventsDesc.
  ///
  /// In ar, this message translates to:
  /// **'لم تقم بإنشاء أي فعاليات بعد. ابدأ بإنشاء فعاليتك الأولى.'**
  String get noEventsDesc;

  /// No description provided for @guestsHeader.
  ///
  /// In ar, this message translates to:
  /// **'المدعوين'**
  String get guestsHeader;

  /// No description provided for @exportGuestsTooltip.
  ///
  /// In ar, this message translates to:
  /// **'تصدير قائمة المدعوين (المالك)'**
  String get exportGuestsTooltip;

  /// No description provided for @exportingGuestsToast.
  ///
  /// In ar, this message translates to:
  /// **'جاري تصدير قائمة المدعوين...'**
  String get exportingGuestsToast;

  /// No description provided for @tasksHeader.
  ///
  /// In ar, this message translates to:
  /// **'المهام والورديات'**
  String get tasksHeader;

  /// No description provided for @noTasksAssigned.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مهام معينة'**
  String get noTasksAssigned;

  /// No description provided for @noTasksAssignedDesc.
  ///
  /// In ar, this message translates to:
  /// **'جميع المهام مكتملة حالياً. اسحب للأسفل للتحديث عند تعيين مهام جديدة.'**
  String get noTasksAssignedDesc;

  /// No description provided for @refreshTasksBtn.
  ///
  /// In ar, this message translates to:
  /// **'تحديث المهام'**
  String get refreshTasksBtn;

  /// No description provided for @scanTicketsHeader.
  ///
  /// In ar, this message translates to:
  /// **'مسح التذاكر'**
  String get scanTicketsHeader;

  /// No description provided for @alignQrCodeInstruction.
  ///
  /// In ar, this message translates to:
  /// **'وجّه رمز الـ QR داخل الإطار للتحقق من الحضور'**
  String get alignQrCodeInstruction;

  /// No description provided for @guestCheckedInTitle.
  ///
  /// In ar, this message translates to:
  /// **'تم تسجيل حضور الضيف'**
  String get guestCheckedInTitle;

  /// No description provided for @tableLabel.
  ///
  /// In ar, this message translates to:
  /// **'الطاولة: {table}'**
  String tableLabel(String table);

  /// No description provided for @allowedCompanionsLabel.
  ///
  /// In ar, this message translates to:
  /// **'المرافقون المسموح بهم'**
  String get allowedCompanionsLabel;

  /// No description provided for @confirmCheckInBtn.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد تسجيل الدخول'**
  String get confirmCheckInBtn;

  /// No description provided for @invalidTicketMsg.
  ///
  /// In ar, this message translates to:
  /// **'تذكرة غير صالحة'**
  String get invalidTicketMsg;

  /// No description provided for @venueNameValidation.
  ///
  /// In ar, this message translates to:
  /// **'يرجى إدخال اسم القاعة / المكان'**
  String get venueNameValidation;

  /// No description provided for @cityValidation.
  ///
  /// In ar, this message translates to:
  /// **'يرجى إدخال المدينة'**
  String get cityValidation;

  /// No description provided for @addressValidation.
  ///
  /// In ar, this message translates to:
  /// **'يرجى إدخال عنوان المكان'**
  String get addressValidation;

  /// No description provided for @locationValidation.
  ///
  /// In ar, this message translates to:
  /// **'يرجى تحديد موقع المكان على الخريطة'**
  String get locationValidation;

  /// No description provided for @eventTitleValidation.
  ///
  /// In ar, this message translates to:
  /// **'يرجى إدخال عنوان الفعالية'**
  String get eventTitleValidation;

  /// No description provided for @staffFieldsValidation.
  ///
  /// In ar, this message translates to:
  /// **'يرجى إكمال جميع بيانات الطاقم أو النقر على تخطي'**
  String get staffFieldsValidation;

  /// No description provided for @venueCreatedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم إنشاء المكان بنجاح!'**
  String get venueCreatedSuccess;

  /// No description provided for @eventScheduledSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم جدولة الفعالية بنجاح!'**
  String get eventScheduledSuccess;

  /// No description provided for @guestsAddedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تمت إضافة {count} ضيفاً بنجاح!'**
  String guestsAddedSuccess(int count);

  /// No description provided for @staffCreatedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم إنشاء حساب الطاقم بنجاح!'**
  String get staffCreatedSuccess;

  /// No description provided for @assignToCurrentEvent.
  ///
  /// In ar, this message translates to:
  /// **'التعيين لهذه الفعالية'**
  String get assignToCurrentEvent;

  /// No description provided for @staffCanScanSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'يمكن للمنظم مسح التذاكر فوراً لـ \"{event}\"'**
  String staffCanScanSubtitle(String event);

  /// No description provided for @createNewEventTitle.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء فعالية جديدة'**
  String get createNewEventTitle;

  /// No description provided for @eventTitleLabel.
  ///
  /// In ar, this message translates to:
  /// **'عنوان الفعالية *'**
  String get eventTitleLabel;

  /// No description provided for @eventTitleHint.
  ///
  /// In ar, this message translates to:
  /// **'مثال: الحفل السنوي 2026'**
  String get eventTitleHint;

  /// No description provided for @venueHallLabel.
  ///
  /// In ar, this message translates to:
  /// **'المكان / القاعة *'**
  String get venueHallLabel;

  /// No description provided for @addNewVenueAction.
  ///
  /// In ar, this message translates to:
  /// **'+ إضافة مكان جديد'**
  String get addNewVenueAction;

  /// No description provided for @selectDateLabel.
  ///
  /// In ar, this message translates to:
  /// **'التاريخ *'**
  String get selectDateLabel;

  /// No description provided for @selectTimeLabel.
  ///
  /// In ar, this message translates to:
  /// **'الوقت *'**
  String get selectTimeLabel;

  /// No description provided for @createEventSubmitBtn.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء الفعالية'**
  String get createEventSubmitBtn;

  /// No description provided for @createVenueTitle.
  ///
  /// In ar, this message translates to:
  /// **'إضافة مكان / قاعة'**
  String get createVenueTitle;

  /// No description provided for @venueHallNameLabel.
  ///
  /// In ar, this message translates to:
  /// **'اسم المكان / القاعة *'**
  String get venueHallNameLabel;

  /// No description provided for @venueHallNameHint.
  ///
  /// In ar, this message translates to:
  /// **'مثال: قاعة الاحتفالات الكبرى'**
  String get venueHallNameHint;

  /// No description provided for @cityLabel.
  ///
  /// In ar, this message translates to:
  /// **'المدينة *'**
  String get cityLabel;

  /// No description provided for @cityHint.
  ///
  /// In ar, this message translates to:
  /// **'مثال: طرابلس'**
  String get cityHint;

  /// No description provided for @capacityLabel.
  ///
  /// In ar, this message translates to:
  /// **'السعة (مقاعد)'**
  String get capacityLabel;

  /// No description provided for @capacityHint.
  ///
  /// In ar, this message translates to:
  /// **'مثال: 500'**
  String get capacityHint;

  /// No description provided for @streetAddressLabel.
  ///
  /// In ar, this message translates to:
  /// **'العنوان التفصيلي *'**
  String get streetAddressLabel;

  /// No description provided for @streetAddressHint.
  ///
  /// In ar, this message translates to:
  /// **'مثال: طريق الملك فهد، العليا'**
  String get streetAddressHint;

  /// No description provided for @contactPhoneOptional.
  ///
  /// In ar, this message translates to:
  /// **'رقم الهاتف للتواصل (اختياري)'**
  String get contactPhoneOptional;

  /// No description provided for @saveVenueBtn.
  ///
  /// In ar, this message translates to:
  /// **'حفظ المكان'**
  String get saveVenueBtn;

  /// No description provided for @cancelBtn.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get cancelBtn;

  /// No description provided for @pickVenueLocationTitle.
  ///
  /// In ar, this message translates to:
  /// **'تحديد موقع القاعة'**
  String get pickVenueLocationTitle;

  /// No description provided for @confirmLocationBtn.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الموقع'**
  String get confirmLocationBtn;

  /// No description provided for @streetAddressOptionalHint.
  ///
  /// In ar, this message translates to:
  /// **'العنوان التفصيلي (اختياري)'**
  String get streetAddressOptionalHint;

  /// No description provided for @searchPlacesHint.
  ///
  /// In ar, this message translates to:
  /// **'ابحث عن الأماكن أو القاعات أو المعالم...'**
  String get searchPlacesHint;

  /// No description provided for @myVenuesHeader.
  ///
  /// In ar, this message translates to:
  /// **'قاعاتي'**
  String get myVenuesHeader;

  /// No description provided for @placesHeader.
  ///
  /// In ar, this message translates to:
  /// **'أماكن مقترحة'**
  String get placesHeader;

  /// No description provided for @offlineLocationModeTitle.
  ///
  /// In ar, this message translates to:
  /// **'وضع تحديد الموقع غير المتصل'**
  String get offlineLocationModeTitle;

  /// No description provided for @offlineLocationModeDesc.
  ///
  /// In ar, this message translates to:
  /// **'معاينة الخريطة غير متاحة، لكن لا يزال بإمكانك تسجيل إحداثياتك.'**
  String get offlineLocationModeDesc;

  /// No description provided for @useCurrentGpsBtn.
  ///
  /// In ar, this message translates to:
  /// **'استخدام موقع GPS الحالي'**
  String get useCurrentGpsBtn;

  /// No description provided for @latitudeLabel.
  ///
  /// In ar, this message translates to:
  /// **'خط العرض *'**
  String get latitudeLabel;

  /// No description provided for @longitudeLabel.
  ///
  /// In ar, this message translates to:
  /// **'خط الطول *'**
  String get longitudeLabel;

  /// No description provided for @confirmCoordinatesBtn.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الإحداثيات'**
  String get confirmCoordinatesBtn;

  /// No description provided for @pasteGoogleMapsLink.
  ///
  /// In ar, this message translates to:
  /// **'أو الصق رابط خرائط جوجل...'**
  String get pasteGoogleMapsLink;

  /// No description provided for @resolveLink.
  ///
  /// In ar, this message translates to:
  /// **'استخراج'**
  String get resolveLink;

  /// No description provided for @getDirections.
  ///
  /// In ar, this message translates to:
  /// **'الاتجاهات:'**
  String get getDirections;

  /// No description provided for @phoneValidation.
  ///
  /// In ar, this message translates to:
  /// **'صيغة رقم الهاتف غير صحيحة. يجب أن يكون رقم هاتف صالح (مثال: +218927633595 أو 0927633595).'**
  String get phoneValidation;

  /// No description provided for @capacityValidation.
  ///
  /// In ar, this message translates to:
  /// **'يرجى إدخال سعة ضيوف صحيحة (أكبر من 0).'**
  String get capacityValidation;

  /// No description provided for @venueSelectValidation.
  ///
  /// In ar, this message translates to:
  /// **'يرجى اختيار أو إنشاء قاعة أولاً'**
  String get venueSelectValidation;

  /// No description provided for @venueCoordinatesValidation.
  ///
  /// In ar, this message translates to:
  /// **'إحداثيات غير صحيحة (0, 0). يرجى تحديد موقع القاعة على الخريطة.'**
  String get venueCoordinatesValidation;

  /// No description provided for @venueSaveSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ القاعة \"{name}\" بنجاح!'**
  String venueSaveSuccess(String name);

  /// No description provided for @venueSaveError.
  ///
  /// In ar, this message translates to:
  /// **'فشل حفظ القاعة'**
  String get venueSaveError;

  /// No description provided for @eventCreateError.
  ///
  /// In ar, this message translates to:
  /// **'فشل إنشاء الفعالية'**
  String get eventCreateError;

  /// No description provided for @venuesAndHalls.
  ///
  /// In ar, this message translates to:
  /// **'القاعات والمقرات'**
  String get venuesAndHalls;

  /// No description provided for @newVenue.
  ///
  /// In ar, this message translates to:
  /// **'قاعة جديدة'**
  String get newVenue;

  /// No description provided for @editVenue.
  ///
  /// In ar, this message translates to:
  /// **'تعديل القاعة'**
  String get editVenue;

  /// No description provided for @deleteVenue.
  ///
  /// In ar, this message translates to:
  /// **'حذف القاعة'**
  String get deleteVenue;

  /// No description provided for @archiveVenue.
  ///
  /// In ar, this message translates to:
  /// **'أرشفة القاعة'**
  String get archiveVenue;

  /// No description provided for @restoreVenue.
  ///
  /// In ar, this message translates to:
  /// **'استعادة للنشاط'**
  String get restoreVenue;

  /// No description provided for @venueInUseTitle.
  ///
  /// In ar, this message translates to:
  /// **'القاعة قيد الاستخدام'**
  String get venueInUseTitle;

  /// No description provided for @venueInUseDesc.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن حذف \"{name}\" لأنها مرتبطة بـ {count} فعالية.\n\nهل ترغب في أرشفتها بدلاً من ذلك؟'**
  String venueInUseDesc(String name, int count);

  /// No description provided for @searchVenuesTooltip.
  ///
  /// In ar, this message translates to:
  /// **'بحث في القاعات'**
  String get searchVenuesTooltip;

  /// No description provided for @closeSearchTooltip.
  ///
  /// In ar, this message translates to:
  /// **'إغلاق البحث'**
  String get closeSearchTooltip;

  /// No description provided for @collapseSearchTooltip.
  ///
  /// In ar, this message translates to:
  /// **'طي البحث'**
  String get collapseSearchTooltip;

  /// No description provided for @searchVenuesPlaceholder.
  ///
  /// In ar, this message translates to:
  /// **'ابحث بالاسم، المدينة، العنوان...'**
  String get searchVenuesPlaceholder;

  /// No description provided for @allFilter.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get allFilter;

  /// No description provided for @withEventsFilter.
  ///
  /// In ar, this message translates to:
  /// **'مع فعاليات'**
  String get withEventsFilter;

  /// No description provided for @noEventsFilter.
  ///
  /// In ar, this message translates to:
  /// **'بدون فعاليات'**
  String get noEventsFilter;

  /// No description provided for @activeFilter.
  ///
  /// In ar, this message translates to:
  /// **'نشطة'**
  String get activeFilter;

  /// No description provided for @archivedFilter.
  ///
  /// In ar, this message translates to:
  /// **'مؤرشفة'**
  String get archivedFilter;

  /// No description provided for @needsPinFilter.
  ///
  /// In ar, this message translates to:
  /// **'بحاجة لموقع'**
  String get needsPinFilter;

  /// No description provided for @unlocatedVenuesWarning.
  ///
  /// In ar, this message translates to:
  /// **'{count} قاعة بدون موقع محدد على الخريطة.'**
  String unlocatedVenuesWarning(int count);

  /// No description provided for @noVenuesFoundTitle.
  ///
  /// In ar, this message translates to:
  /// **'لم يتم العثور على قاعات'**
  String get noVenuesFoundTitle;

  /// No description provided for @noVenuesFoundDesc.
  ///
  /// In ar, this message translates to:
  /// **'جرّب تغيير عبارة البحث أو الفلتر لتجد ما تبحث عنه.'**
  String get noVenuesFoundDesc;

  /// No description provided for @clearFiltersBtn.
  ///
  /// In ar, this message translates to:
  /// **'مسح الفلاتر'**
  String get clearFiltersBtn;

  /// No description provided for @createFirstVenue.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء أول قاعة'**
  String get createFirstVenue;

  /// No description provided for @createFirstVenueDesc.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ بإضافة قاعتك أو صالتك الأولى لجدولة الفعاليات.'**
  String get createFirstVenueDesc;

  /// No description provided for @myLocationTooltip.
  ///
  /// In ar, this message translates to:
  /// **'موقعي الحالي'**
  String get myLocationTooltip;

  /// No description provided for @fitAllVenuesTooltip.
  ///
  /// In ar, this message translates to:
  /// **'عرض جميع القاعات'**
  String get fitAllVenuesTooltip;

  /// No description provided for @zoomInTooltip.
  ///
  /// In ar, this message translates to:
  /// **'تكبير'**
  String get zoomInTooltip;

  /// No description provided for @zoomOutTooltip.
  ///
  /// In ar, this message translates to:
  /// **'تصغير'**
  String get zoomOutTooltip;

  /// No description provided for @legendLive.
  ///
  /// In ar, this message translates to:
  /// **'مباشر الآن'**
  String get legendLive;

  /// No description provided for @legendUpcoming.
  ///
  /// In ar, this message translates to:
  /// **'فعالية قادمة'**
  String get legendUpcoming;

  /// No description provided for @legendNoEvents.
  ///
  /// In ar, this message translates to:
  /// **'بدون فعاليات'**
  String get legendNoEvents;

  /// No description provided for @legendSelected.
  ///
  /// In ar, this message translates to:
  /// **'المحدد'**
  String get legendSelected;

  /// No description provided for @legendArchived.
  ///
  /// In ar, this message translates to:
  /// **'مؤرشفة'**
  String get legendArchived;

  /// No description provided for @venueDetailsTitle.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل القاعة'**
  String get venueDetailsTitle;

  /// No description provided for @totalEventsLabel.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي الفعاليات'**
  String get totalEventsLabel;

  /// No description provided for @liveNowLabel.
  ///
  /// In ar, this message translates to:
  /// **'مباشر الآن'**
  String get liveNowLabel;

  /// No description provided for @upcomingLabel.
  ///
  /// In ar, this message translates to:
  /// **'قادمة'**
  String get upcomingLabel;

  /// No description provided for @capacityMetricLabel.
  ///
  /// In ar, this message translates to:
  /// **'السعة'**
  String get capacityMetricLabel;

  /// No description provided for @liveEventsSection.
  ///
  /// In ar, this message translates to:
  /// **'الفعاليات المباشرة'**
  String get liveEventsSection;

  /// No description provided for @upcomingEventsSection.
  ///
  /// In ar, this message translates to:
  /// **'الفعاليات القادمة'**
  String get upcomingEventsSection;

  /// No description provided for @pastEventsSection.
  ///
  /// In ar, this message translates to:
  /// **'الفعاليات السابقة'**
  String get pastEventsSection;

  /// No description provided for @noEventsScheduled.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد فعاليات مجدولة حالياً'**
  String get noEventsScheduled;

  /// No description provided for @createEventHere.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء فعالية هنا'**
  String get createEventHere;

  /// No description provided for @showMoreBtn.
  ///
  /// In ar, this message translates to:
  /// **'عرض المزيد'**
  String get showMoreBtn;

  /// No description provided for @missingLocationNotice.
  ///
  /// In ar, this message translates to:
  /// **'هذه القاعة بدون موقع محدد على الخريطة.'**
  String get missingLocationNotice;

  /// No description provided for @addLocationBtn.
  ///
  /// In ar, this message translates to:
  /// **'إضافة موقع'**
  String get addLocationBtn;

  /// No description provided for @directionsBtn.
  ///
  /// In ar, this message translates to:
  /// **'الاتجاهات'**
  String get directionsBtn;

  /// No description provided for @shareBtn.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة'**
  String get shareBtn;

  /// No description provided for @editBtn.
  ///
  /// In ar, this message translates to:
  /// **'تعديل'**
  String get editBtn;

  /// No description provided for @venueFormBasicInfo.
  ///
  /// In ar, this message translates to:
  /// **'المعلومات الأساسية'**
  String get venueFormBasicInfo;

  /// No description provided for @venueFormCapacityContact.
  ///
  /// In ar, this message translates to:
  /// **'السعة والتواصل'**
  String get venueFormCapacityContact;

  /// No description provided for @venueFormLocation.
  ///
  /// In ar, this message translates to:
  /// **'موقع القاعة'**
  String get venueFormLocation;

  /// No description provided for @venueFormDescription.
  ///
  /// In ar, this message translates to:
  /// **'الوصف (اختياري)'**
  String get venueFormDescription;

  /// No description provided for @venueFormDescriptionHint.
  ///
  /// In ar, this message translates to:
  /// **'أضف أي تفاصيل أو مرافق إضافية...'**
  String get venueFormDescriptionHint;

  /// No description provided for @tapToPickLocation.
  ///
  /// In ar, this message translates to:
  /// **'انقر لتحديد الموقع على الخريطة'**
  String get tapToPickLocation;

  /// No description provided for @locationSelectedBadge.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديد الموقع'**
  String get locationSelectedBadge;

  /// No description provided for @updateVenueBtn.
  ///
  /// In ar, this message translates to:
  /// **'تحديث القاعة'**
  String get updateVenueBtn;

  /// No description provided for @venueArchivedToast.
  ///
  /// In ar, this message translates to:
  /// **'تم أرشفة القاعة.'**
  String get venueArchivedToast;

  /// No description provided for @venueRestoredToast.
  ///
  /// In ar, this message translates to:
  /// **'تمت استعادة القاعة للنشاط.'**
  String get venueRestoredToast;

  /// No description provided for @venueDeletedToast.
  ///
  /// In ar, this message translates to:
  /// **'تم حذف القاعة.'**
  String get venueDeletedToast;

  /// No description provided for @dragDownToViewMap.
  ///
  /// In ar, this message translates to:
  /// **'اسحب لأسفل لعرض الخريطة'**
  String get dragDownToViewMap;

  /// No description provided for @dragUpForList.
  ///
  /// In ar, this message translates to:
  /// **'اسحب لأعلى لعرض القائمة'**
  String get dragUpForList;

  /// No description provided for @eventsAtVenue.
  ///
  /// In ar, this message translates to:
  /// **'الفعاليات في هذه القاعة'**
  String get eventsAtVenue;

  /// No description provided for @finishedLabel.
  ///
  /// In ar, this message translates to:
  /// **'منتهية'**
  String get finishedLabel;

  /// No description provided for @eventsCountLabel.
  ///
  /// In ar, this message translates to:
  /// **'عدد الفعاليات المشارك بها:'**
  String get eventsCountLabel;

  /// No description provided for @noPinLabel.
  ///
  /// In ar, this message translates to:
  /// **'بدون موقع'**
  String get noPinLabel;

  /// No description provided for @shareDirections.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة الاتجاهات'**
  String get shareDirections;

  /// No description provided for @scheduleNextEventHere.
  ///
  /// In ar, this message translates to:
  /// **'جدول فعاليتك القادمة هنا بنقرة واحدة.'**
  String get scheduleNextEventHere;

  /// No description provided for @optionsTooltip.
  ///
  /// In ar, this message translates to:
  /// **'خيارات'**
  String get optionsTooltip;

  /// No description provided for @locationPermissionDenied.
  ///
  /// In ar, this message translates to:
  /// **'تم رفض إذن الوصول للموقع'**
  String get locationPermissionDenied;

  /// No description provided for @movedToCurrentLocation.
  ///
  /// In ar, this message translates to:
  /// **'تم الانتقال إلى موقعك الحالي'**
  String get movedToCurrentLocation;

  /// No description provided for @deleteBtn.
  ///
  /// In ar, this message translates to:
  /// **'حذف'**
  String get deleteBtn;

  /// No description provided for @retryBtn.
  ///
  /// In ar, this message translates to:
  /// **'إعادة المحاولة'**
  String get retryBtn;

  /// No description provided for @legendVenue.
  ///
  /// In ar, this message translates to:
  /// **'قاعة'**
  String get legendVenue;

  /// No description provided for @deleteVenueConfirm.
  ///
  /// In ar, this message translates to:
  /// **'هل أنت متأكد من رغبتك في حذف هذه القاعة نهائياً؟ لا يمكن التراجع عن هذا الإجراء.'**
  String get deleteVenueConfirm;

  /// No description provided for @deleteVenueFailed.
  ///
  /// In ar, this message translates to:
  /// **'فشل حذف القاعة'**
  String get deleteVenueFailed;

  /// No description provided for @shareViaWhatsApp.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة عبر واتساب'**
  String get shareViaWhatsApp;

  /// No description provided for @copyDirectionsLink.
  ///
  /// In ar, this message translates to:
  /// **'نسخ رابط الاتجاهات'**
  String get copyDirectionsLink;

  /// No description provided for @openInNavApp.
  ///
  /// In ar, this message translates to:
  /// **'فتح في تطبيق الملاحة'**
  String get openInNavApp;

  /// No description provided for @directionsCopiedToast.
  ///
  /// In ar, this message translates to:
  /// **'تم نسخ تفاصيل القاعة والاتجاهات!'**
  String get directionsCopiedToast;

  /// No description provided for @locationServicesDisabled.
  ///
  /// In ar, this message translates to:
  /// **'خدمات الموقع معطلة على جهازك.'**
  String get locationServicesDisabled;

  /// No description provided for @locationPermissionsDenied.
  ///
  /// In ar, this message translates to:
  /// **'تم رفض أذونات الموقع.'**
  String get locationPermissionsDenied;

  /// No description provided for @locationPermissionsPermanentlyDenied.
  ///
  /// In ar, this message translates to:
  /// **'تم رفض أذونات الموقع بشكل دائم. يرجى تفعيلها من إعدادات النظام.'**
  String get locationPermissionsPermanentlyDenied;

  /// No description provided for @couldNotDetermineGps.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تحديد موقع GPS: {error}'**
  String couldNotDetermineGps(String error);

  /// No description provided for @offlineLocationTitle.
  ///
  /// In ar, this message translates to:
  /// **'موقع غير متصل'**
  String get offlineLocationTitle;

  /// No description provided for @tryMapBtn.
  ///
  /// In ar, this message translates to:
  /// **'تجربة الخريطة'**
  String get tryMapBtn;

  /// No description provided for @switchToOfflineModeTooltip.
  ///
  /// In ar, this message translates to:
  /// **'التبديل إلى الوضع غير المتصل'**
  String get switchToOfflineModeTooltip;

  /// No description provided for @searchVenuesOrPlaces.
  ///
  /// In ar, this message translates to:
  /// **'ابحث عن قاعات أو أماكن أو عناوين...'**
  String get searchVenuesOrPlaces;

  /// No description provided for @myVenuesSection.
  ///
  /// In ar, this message translates to:
  /// **'قاعاتي'**
  String get myVenuesSection;

  /// No description provided for @placesAndAddressesSection.
  ///
  /// In ar, this message translates to:
  /// **'الأماكن والعناوين'**
  String get placesAndAddressesSection;

  /// No description provided for @startTypingToSearch.
  ///
  /// In ar, this message translates to:
  /// **'ابدأ بالكتابة للبحث عن قاعات أو أماكن'**
  String get startTypingToSearch;

  /// No description provided for @noMatchingPlacesFound.
  ///
  /// In ar, this message translates to:
  /// **'لم يتم العثور على قاعات أو أماكن مطابقة'**
  String get noMatchingPlacesFound;

  /// No description provided for @newEventBtn.
  ///
  /// In ar, this message translates to:
  /// **'فعالية جديدة'**
  String get newEventBtn;

  /// No description provided for @statusUpcoming.
  ///
  /// In ar, this message translates to:
  /// **'قادمة'**
  String get statusUpcoming;

  /// No description provided for @statusLive.
  ///
  /// In ar, this message translates to:
  /// **'جارية الآن'**
  String get statusLive;

  /// No description provided for @statusFinished.
  ///
  /// In ar, this message translates to:
  /// **'منتهية'**
  String get statusFinished;

  /// No description provided for @statusCancelled.
  ///
  /// In ar, this message translates to:
  /// **'ملغاة'**
  String get statusCancelled;

  /// No description provided for @searchEventsHint.
  ///
  /// In ar, this message translates to:
  /// **'ابحث عن الفعاليات بالاسم أو القاعة...'**
  String get searchEventsHint;

  /// No description provided for @clearFilter.
  ///
  /// In ar, this message translates to:
  /// **'مسح التصفية'**
  String get clearFilter;

  /// No description provided for @noFilteredEvents.
  ///
  /// In ar, this message translates to:
  /// **'لم يتم العثور على فعاليات تطابق هذا الفلتر.'**
  String get noFilteredEvents;

  /// No description provided for @expectedGuestsFormat.
  ///
  /// In ar, this message translates to:
  /// **'{actual} / {expected} متوقع'**
  String expectedGuestsFormat(int actual, int expected);

  /// No description provided for @guestsSimpleCount.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{0 ضيف} =1{ضيف واحد} =2{ضيفان} few{{count} ضيوف} other{{count} ضيف}}'**
  String guestsSimpleCount(int count);

  /// No description provided for @editEventAction.
  ///
  /// In ar, this message translates to:
  /// **'تعديل'**
  String get editEventAction;

  /// No description provided for @duplicateEventAction.
  ///
  /// In ar, this message translates to:
  /// **'تكرار الفعالية'**
  String get duplicateEventAction;

  /// No description provided for @cancelEventAction.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الفعالية'**
  String get cancelEventAction;

  /// No description provided for @deleteEventAction.
  ///
  /// In ar, this message translates to:
  /// **'حذف الفعالية'**
  String get deleteEventAction;

  /// No description provided for @addGuestsAction.
  ///
  /// In ar, this message translates to:
  /// **'إضافة ضيوف'**
  String get addGuestsAction;

  /// No description provided for @confirmCancelEventTitle.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الفعالية؟'**
  String get confirmCancelEventTitle;

  /// No description provided for @confirmCancelEventDesc.
  ///
  /// In ar, this message translates to:
  /// **'سيتم تعيين حالة الفعالية كملغاة مع الاحتفاظ بجميع بيانات الضيوف والدعوات.'**
  String get confirmCancelEventDesc;

  /// No description provided for @cancelReasonLabel.
  ///
  /// In ar, this message translates to:
  /// **'سبب الإلغاء (اختياري)'**
  String get cancelReasonLabel;

  /// No description provided for @cancelEventConfirmBtn.
  ///
  /// In ar, this message translates to:
  /// **'نعم، إلغاء الفعالية'**
  String get cancelEventConfirmBtn;

  /// No description provided for @confirmDeleteEventTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف الفعالية؟'**
  String get confirmDeleteEventTitle;

  /// No description provided for @confirmDeleteEventDesc.
  ///
  /// In ar, this message translates to:
  /// **'هل أنت متأكد من رغبتك في حذف هذه الفعالية نهائياً؟ لا يمكن التراجع عن هذا الإجراء.'**
  String get confirmDeleteEventDesc;

  /// No description provided for @eventDetailsChangedWarning.
  ///
  /// In ar, this message translates to:
  /// **'تمت دعوة {count} ضيف بالفعل. لن يؤدي تغيير التاريخ أو الوقت أو القاعة إلى إشعارهم تلقائياً.'**
  String eventDetailsChangedWarning(int count);

  /// No description provided for @continueAndUpdateBtn.
  ///
  /// In ar, this message translates to:
  /// **'متابعة وحفظ'**
  String get continueAndUpdateBtn;

  /// No description provided for @guestsNeedUpdate.
  ///
  /// In ar, this message translates to:
  /// **'الضيوف بحاجة لتحديث'**
  String get guestsNeedUpdate;

  /// No description provided for @eventDetailsHeader.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل الفعالية'**
  String get eventDetailsHeader;

  /// No description provided for @overviewTab.
  ///
  /// In ar, this message translates to:
  /// **'نظرة عامة'**
  String get overviewTab;

  /// No description provided for @totalGuestsKpi.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي المدعوين'**
  String get totalGuestsKpi;

  /// No description provided for @confirmedKpi.
  ///
  /// In ar, this message translates to:
  /// **'مؤكد'**
  String get confirmedKpi;

  /// No description provided for @declinedKpi.
  ///
  /// In ar, this message translates to:
  /// **'معتذر'**
  String get declinedKpi;

  /// No description provided for @noReplyKpi.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار الرد'**
  String get noReplyKpi;

  /// No description provided for @checkedInKpi.
  ///
  /// In ar, this message translates to:
  /// **'حضروا'**
  String get checkedInKpi;

  /// No description provided for @sendInvitationsPlaceholder.
  ///
  /// In ar, this message translates to:
  /// **'إرسال الدعوات'**
  String get sendInvitationsPlaceholder;

  /// No description provided for @comingNextBadge.
  ///
  /// In ar, this message translates to:
  /// **'قريباً'**
  String get comingNextBadge;

  /// No description provided for @shareDirectionsBtn.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة الموقع'**
  String get shareDirectionsBtn;

  /// No description provided for @filterAll.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get filterAll;

  /// No description provided for @filterAccepted.
  ///
  /// In ar, this message translates to:
  /// **'مقبول'**
  String get filterAccepted;

  /// No description provided for @filterDeclined.
  ///
  /// In ar, this message translates to:
  /// **'معتذر'**
  String get filterDeclined;

  /// No description provided for @filterNoReply.
  ///
  /// In ar, this message translates to:
  /// **'لم يرد'**
  String get filterNoReply;

  /// No description provided for @searchGuestsHint.
  ///
  /// In ar, this message translates to:
  /// **'ابحث بالاسم أو رقم الهاتف...'**
  String get searchGuestsHint;

  /// No description provided for @callGuestTooltip.
  ///
  /// In ar, this message translates to:
  /// **'اتصال'**
  String get callGuestTooltip;

  /// No description provided for @whatsAppGuestTooltip.
  ///
  /// In ar, this message translates to:
  /// **'واتساب'**
  String get whatsAppGuestTooltip;

  /// No description provided for @whatsAppCallGuestTooltip.
  ///
  /// In ar, this message translates to:
  /// **'اتصال واتساب'**
  String get whatsAppCallGuestTooltip;

  /// No description provided for @setRsvpManually.
  ///
  /// In ar, this message translates to:
  /// **'تحديد الحضور يدوياً'**
  String get setRsvpManually;

  /// No description provided for @addGuestsSheetTitle.
  ///
  /// In ar, this message translates to:
  /// **'إضافة ضيوف'**
  String get addGuestsSheetTitle;

  /// No description provided for @pickFromContacts.
  ///
  /// In ar, this message translates to:
  /// **'اختيار من جهات الاتصال'**
  String get pickFromContacts;

  /// No description provided for @pasteList.
  ///
  /// In ar, this message translates to:
  /// **'لصق قائمة ضيوف'**
  String get pasteList;

  /// No description provided for @quickAdd.
  ///
  /// In ar, this message translates to:
  /// **'إضافة سريعة'**
  String get quickAdd;

  /// No description provided for @pasteListHint.
  ///
  /// In ar, this message translates to:
  /// **'الصق سطور: الاسم الهاتف +المرافقين\nمثال: أحمد 0501234567 +1'**
  String get pasteListHint;

  /// No description provided for @validateAndPreview.
  ///
  /// In ar, this message translates to:
  /// **'تدقيق ومعاينة'**
  String get validateAndPreview;

  /// No description provided for @addAnotherBtn.
  ///
  /// In ar, this message translates to:
  /// **'إضافة ضيف آخر'**
  String get addAnotherBtn;

  /// No description provided for @noGuestsYet.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد ضيوف حتى الآن'**
  String get noGuestsYet;

  /// No description provided for @noGuestsYetDesc.
  ///
  /// In ar, this message translates to:
  /// **'أضف ضيوفك من جهات الاتصال، أو الصق قائمة، أو أضفهم واحداً تلو الآخر.'**
  String get noGuestsYetDesc;

  /// No description provided for @offlineBanner.
  ///
  /// In ar, this message translates to:
  /// **'وضع عدم الاتصال · عرض البيانات المحفوظة'**
  String get offlineBanner;

  /// No description provided for @onlineOnlyAction.
  ///
  /// In ar, this message translates to:
  /// **'هذا الإجراء يتطلب اتصالاً بالإنترنت.'**
  String get onlineOnlyAction;

  /// No description provided for @expectedGuestsLabel.
  ///
  /// In ar, this message translates to:
  /// **'الضيوف المتوقعون (اختياري)'**
  String get expectedGuestsLabel;

  /// No description provided for @expectedGuestsHelper.
  ///
  /// In ar, this message translates to:
  /// **'يمكنك تخطي هذا وإضافة الضيوف لاحقاً'**
  String get expectedGuestsHelper;

  /// No description provided for @duplicateSuffix.
  ///
  /// In ar, this message translates to:
  /// **'(نسخة)'**
  String get duplicateSuffix;

  /// No description provided for @guestsTitle.
  ///
  /// In ar, this message translates to:
  /// **'الضيوف'**
  String get guestsTitle;

  /// No description provided for @allEventsOption.
  ///
  /// In ar, this message translates to:
  /// **'جميع الفعاليات'**
  String get allEventsOption;

  /// No description provided for @selectEventPrompt.
  ///
  /// In ar, this message translates to:
  /// **'يرجى تحديد فعالية لإضافة الضيوف إليها'**
  String get selectEventPrompt;

  /// No description provided for @filterCheckedIn.
  ///
  /// In ar, this message translates to:
  /// **'حضروا'**
  String get filterCheckedIn;

  /// No description provided for @needsAttentionTitle.
  ///
  /// In ar, this message translates to:
  /// **'بحاجة لاهتمام'**
  String get needsAttentionTitle;

  /// No description provided for @unassignedConfirmedAlert.
  ///
  /// In ar, this message translates to:
  /// **'{count} مؤكد بدون طاولة'**
  String unassignedConfirmedAlert(int count);

  /// No description provided for @noReply3dAlert.
  ///
  /// In ar, this message translates to:
  /// **'{count} لم يرد منذ 3 أيام أو أكثر'**
  String noReply3dAlert(int count);

  /// No description provided for @failedInvitesAlert.
  ///
  /// In ar, this message translates to:
  /// **'{count} تعذر تسليم الدعوة عبر واتساب'**
  String failedInvitesAlert(int count);

  /// No description provided for @invalidPhoneAlert.
  ///
  /// In ar, this message translates to:
  /// **'{count} أرقام هواتف غير صحيحة'**
  String invalidPhoneAlert(int count);

  /// No description provided for @peopleTotalsSummary.
  ///
  /// In ar, this message translates to:
  /// **'المدعوون {invited} · المؤكدون {confirmed}'**
  String peopleTotalsSummary(int invited, int confirmed);

  /// No description provided for @filtersTitle.
  ///
  /// In ar, this message translates to:
  /// **'التصفية والترتيب'**
  String get filtersTitle;

  /// No description provided for @rsvpStatusLabel.
  ///
  /// In ar, this message translates to:
  /// **'حالة الحضور'**
  String get rsvpStatusLabel;

  /// No description provided for @inviteStatusLabel.
  ///
  /// In ar, this message translates to:
  /// **'حالة الدعوة'**
  String get inviteStatusLabel;

  /// No description provided for @tableFilterLabel.
  ///
  /// In ar, this message translates to:
  /// **'الطاولة'**
  String get tableFilterLabel;

  /// No description provided for @companionsFilterLabel.
  ///
  /// In ar, this message translates to:
  /// **'المرافقون'**
  String get companionsFilterLabel;

  /// No description provided for @checkInStatusLabel.
  ///
  /// In ar, this message translates to:
  /// **'حالة تسجيل الدخول'**
  String get checkInStatusLabel;

  /// No description provided for @issuesLabel.
  ///
  /// In ar, this message translates to:
  /// **'تنبيهات'**
  String get issuesLabel;

  /// No description provided for @sortOrderLabel.
  ///
  /// In ar, this message translates to:
  /// **'الترتيب حسب'**
  String get sortOrderLabel;

  /// No description provided for @applyFiltersBtn.
  ///
  /// In ar, this message translates to:
  /// **'تطبيق التصفية'**
  String get applyFiltersBtn;

  /// No description provided for @resetFiltersBtn.
  ///
  /// In ar, this message translates to:
  /// **'إعادة ضبط'**
  String get resetFiltersBtn;

  /// No description provided for @allTables.
  ///
  /// In ar, this message translates to:
  /// **'جميع الطاولات'**
  String get allTables;

  /// No description provided for @assignedOnly.
  ///
  /// In ar, this message translates to:
  /// **'موزع على طاولة'**
  String get assignedOnly;

  /// No description provided for @unassignedOnly.
  ///
  /// In ar, this message translates to:
  /// **'بدون طاولة'**
  String get unassignedOnly;

  /// No description provided for @withCompanions.
  ///
  /// In ar, this message translates to:
  /// **'مع مرافقين'**
  String get withCompanions;

  /// No description provided for @withoutCompanions.
  ///
  /// In ar, this message translates to:
  /// **'بدون مرافقين'**
  String get withoutCompanions;

  /// No description provided for @checkedInOnly.
  ///
  /// In ar, this message translates to:
  /// **'سجلوا حضورهم فقط'**
  String get checkedInOnly;

  /// No description provided for @notCheckedInOnly.
  ///
  /// In ar, this message translates to:
  /// **'لم يسجلوا حضورهم'**
  String get notCheckedInOnly;

  /// No description provided for @sortNameAsc.
  ///
  /// In ar, this message translates to:
  /// **'الاسم (أ - ي)'**
  String get sortNameAsc;

  /// No description provided for @sortNameDesc.
  ///
  /// In ar, this message translates to:
  /// **'الاسم (ي - أ)'**
  String get sortNameDesc;

  /// No description provided for @sortNewest.
  ///
  /// In ar, this message translates to:
  /// **'الأحدث إضافة'**
  String get sortNewest;

  /// No description provided for @sortOldest.
  ///
  /// In ar, this message translates to:
  /// **'الأقدم إضافة'**
  String get sortOldest;

  /// No description provided for @sortTableNumber.
  ///
  /// In ar, this message translates to:
  /// **'رقم الطاولة'**
  String get sortTableNumber;

  /// No description provided for @selectedCountLabel.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديد {count}'**
  String selectedCountLabel(int count);

  /// No description provided for @selectAllBtn.
  ///
  /// In ar, this message translates to:
  /// **'تحديد الكل'**
  String get selectAllBtn;

  /// No description provided for @deselectAllBtn.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء التحديد'**
  String get deselectAllBtn;

  /// No description provided for @assignTableAction.
  ///
  /// In ar, this message translates to:
  /// **'تعيين طاولة'**
  String get assignTableAction;

  /// No description provided for @bulkDeleteTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف الضيوف المحددين؟'**
  String get bulkDeleteTitle;

  /// No description provided for @bulkDeleteConfirm.
  ///
  /// In ar, this message translates to:
  /// **'هل أنت متأكد من رغبتك في حذف {count} ضيف محدد؟ لا يمكن التراجع عن هذا الإجراء.'**
  String bulkDeleteConfirm(int count);

  /// No description provided for @sendReminderAction.
  ///
  /// In ar, this message translates to:
  /// **'إرسال تذكير'**
  String get sendReminderAction;

  /// No description provided for @exportCsvAction.
  ///
  /// In ar, this message translates to:
  /// **'تصدير إلى CSV'**
  String get exportCsvAction;

  /// No description provided for @tablesTitle.
  ///
  /// In ar, this message translates to:
  /// **'الطاولات'**
  String get tablesTitle;

  /// No description provided for @manageTablesBtn.
  ///
  /// In ar, this message translates to:
  /// **'إدارة الطاولات'**
  String get manageTablesBtn;

  /// No description provided for @generateTablesTitle.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء طاولات تسلسلياً'**
  String get generateTablesTitle;

  /// No description provided for @addTableBtn.
  ///
  /// In ar, this message translates to:
  /// **'إضافة طاولة'**
  String get addTableBtn;

  /// No description provided for @editTableBtn.
  ///
  /// In ar, this message translates to:
  /// **'تعديل الطاولة'**
  String get editTableBtn;

  /// No description provided for @deleteTableBtn.
  ///
  /// In ar, this message translates to:
  /// **'حذف الطاولة'**
  String get deleteTableBtn;

  /// No description provided for @tableNumberLabel.
  ///
  /// In ar, this message translates to:
  /// **'اسم / رقم الطاولة'**
  String get tableNumberLabel;

  /// No description provided for @seatedCountLabel.
  ///
  /// In ar, this message translates to:
  /// **'المقاعد المشغولة'**
  String get seatedCountLabel;

  /// No description provided for @availableSeatsLabel.
  ///
  /// In ar, this message translates to:
  /// **'متبقي {count} مقاعد'**
  String availableSeatsLabel(int count);

  /// No description provided for @tableFullBadge.
  ///
  /// In ar, this message translates to:
  /// **'مكتملة'**
  String get tableFullBadge;

  /// No description provided for @generateTablesPrefix.
  ///
  /// In ar, this message translates to:
  /// **'البادئة (مثال: طاولة، VIP)'**
  String get generateTablesPrefix;

  /// No description provided for @generateTablesCount.
  ///
  /// In ar, this message translates to:
  /// **'عدد الطاولات المراد إنشاؤها'**
  String get generateTablesCount;

  /// No description provided for @generateTablesStartNumber.
  ///
  /// In ar, this message translates to:
  /// **'رقم البداية'**
  String get generateTablesStartNumber;

  /// No description provided for @tableHasGuestsConflict.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن حذف طاولة تحتوي على ضيوف. يرجى نقلهم أولاً.'**
  String get tableHasGuestsConflict;

  /// No description provided for @tableAssignedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم تعيين الطاولة بنجاح'**
  String get tableAssignedSuccess;

  /// No description provided for @unassignedTable.
  ///
  /// In ar, this message translates to:
  /// **'بدون طاولة'**
  String get unassignedTable;

  /// No description provided for @copyFromEventTitle.
  ///
  /// In ar, this message translates to:
  /// **'نسخ ضيوف من فعالية'**
  String get copyFromEventTitle;

  /// No description provided for @sourceEventLabel.
  ///
  /// In ar, this message translates to:
  /// **'الفعالية المصدر'**
  String get sourceEventLabel;

  /// No description provided for @targetEventLabel.
  ///
  /// In ar, this message translates to:
  /// **'الفعالية الهدف'**
  String get targetEventLabel;

  /// No description provided for @includeCompanionsLabel.
  ///
  /// In ar, this message translates to:
  /// **'تضمين المرافقين المسموح بهم'**
  String get includeCompanionsLabel;

  /// No description provided for @copyGuestsSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم نسخ {copied} ضيف (تم تخطي {skipped} رقم مكرر)'**
  String copyGuestsSuccess(int copied, int skipped);

  /// No description provided for @guestDetailsTitle.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل الضيف'**
  String get guestDetailsTitle;

  /// No description provided for @companionsCountLabel.
  ///
  /// In ar, this message translates to:
  /// **'المرافقون'**
  String get companionsCountLabel;

  /// No description provided for @tableAssignedLabel.
  ///
  /// In ar, this message translates to:
  /// **'الطاولة المخصصة'**
  String get tableAssignedLabel;

  /// No description provided for @changeTableBtn.
  ///
  /// In ar, this message translates to:
  /// **'تغيير الطاولة'**
  String get changeTableBtn;

  /// No description provided for @timelineTitle.
  ///
  /// In ar, this message translates to:
  /// **'سجل النشاط'**
  String get timelineTitle;

  /// No description provided for @addedAtLabel.
  ///
  /// In ar, this message translates to:
  /// **'تمت الإضافة'**
  String get addedAtLabel;

  /// No description provided for @invitedAtLabel.
  ///
  /// In ar, this message translates to:
  /// **'أُرسلت الدعوة'**
  String get invitedAtLabel;

  /// No description provided for @repliedAtLabel.
  ///
  /// In ar, this message translates to:
  /// **'تم الرد على الدعوة'**
  String get repliedAtLabel;

  /// No description provided for @checkedInAtLabel.
  ///
  /// In ar, this message translates to:
  /// **'تم تسجيل الحضور'**
  String get checkedInAtLabel;

  /// No description provided for @deleteGuestConfirm.
  ///
  /// In ar, this message translates to:
  /// **'هل تريد إزالة {name} من هذه الفعالية؟'**
  String deleteGuestConfirm(String name);

  /// No description provided for @tableCapacityExceeded.
  ///
  /// In ar, this message translates to:
  /// **'سعة الطاولة لا تتسع لهذا العدد من الضيوف والمرافقين'**
  String get tableCapacityExceeded;

  /// No description provided for @exportingCsv.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ تصدير الملف...'**
  String get exportingCsv;

  /// No description provided for @groupsTitle.
  ///
  /// In ar, this message translates to:
  /// **'المجموعات والتصنيفات'**
  String get groupsTitle;

  /// No description provided for @addGroup.
  ///
  /// In ar, this message translates to:
  /// **'إضافة مجموعة'**
  String get addGroup;

  /// No description provided for @createGroup.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء مجموعة جديدة'**
  String get createGroup;

  /// No description provided for @editGroup.
  ///
  /// In ar, this message translates to:
  /// **'تعديل المجموعة'**
  String get editGroup;

  /// No description provided for @groupName.
  ///
  /// In ar, this message translates to:
  /// **'اسم المجموعة *'**
  String get groupName;

  /// No description provided for @colorTag.
  ///
  /// In ar, this message translates to:
  /// **'لون التصنيف'**
  String get colorTag;

  /// No description provided for @noGroupsYet.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مجموعات بعد'**
  String get noGroupsYet;

  /// No description provided for @noGroupsDesc.
  ///
  /// In ar, this message translates to:
  /// **'قم بتنظيم ضيوفك في مجموعات مثل VIP، العائلة، الإعلام'**
  String get noGroupsDesc;

  /// No description provided for @membersCount.
  ///
  /// In ar, this message translates to:
  /// **'أعضاء'**
  String get membersCount;

  /// No description provided for @groupCreatedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم إنشاء المجموعة بنجاح'**
  String get groupCreatedSuccess;

  /// No description provided for @groupUpdatedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديث المجموعة'**
  String get groupUpdatedSuccess;

  /// No description provided for @groupDeletedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم حذف المجموعة'**
  String get groupDeletedSuccess;

  /// No description provided for @deleteGroupConfirmTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف المجموعة؟'**
  String get deleteGroupConfirmTitle;

  /// No description provided for @deleteGroupConfirmDesc.
  ///
  /// In ar, this message translates to:
  /// **'حذف المجموعة لن يحذف الضيوف الموجودين بداخلها. سيتم فقط إزالة تصنيفهم من هذه المجموعة.'**
  String get deleteGroupConfirmDesc;

  /// No description provided for @selectGuestsTitle.
  ///
  /// In ar, this message translates to:
  /// **'إضافة ضيوف للفعالية'**
  String get selectGuestsTitle;

  /// No description provided for @selectGuestsSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'اختر من الدليل أو المجموعات أو فعالية سابقة'**
  String get selectGuestsSubtitle;

  /// No description provided for @newContact.
  ///
  /// In ar, this message translates to:
  /// **'جهة جديدة'**
  String get newContact;

  /// No description provided for @directoryGuestsTab.
  ///
  /// In ar, this message translates to:
  /// **'من الدليل'**
  String get directoryGuestsTab;

  /// No description provided for @groupsTab.
  ///
  /// In ar, this message translates to:
  /// **'المجموعات'**
  String get groupsTab;

  /// No description provided for @previousEventTab.
  ///
  /// In ar, this message translates to:
  /// **'فعالية سابقة'**
  String get previousEventTab;

  /// No description provided for @alreadyInEvent.
  ///
  /// In ar, this message translates to:
  /// **'مضاف مسبقاً'**
  String get alreadyInEvent;

  /// No description provided for @onlyConfirmedGuests.
  ///
  /// In ar, this message translates to:
  /// **'الضيوف المؤكدون فقط'**
  String get onlyConfirmedGuests;

  /// No description provided for @onlyConfirmedDesc.
  ///
  /// In ar, this message translates to:
  /// **'استيراد من أكدوا حضورهم فقط في تلك الفعالية'**
  String get onlyConfirmedDesc;

  /// No description provided for @addSelectedToEvent.
  ///
  /// In ar, this message translates to:
  /// **'إضافة للفعالية'**
  String get addSelectedToEvent;

  /// No description provided for @dedupeAutoNote.
  ///
  /// In ar, this message translates to:
  /// **'يتم تخطي المضافين مسبقاً تلقائياً'**
  String get dedupeAutoNote;

  /// No description provided for @noOtherEvents.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد فعاليات سابقة للاستيراد منها'**
  String get noOtherEvents;

  /// No description provided for @guestUpdatedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديث بيانات الضيف'**
  String get guestUpdatedSuccess;

  /// No description provided for @deleteGuestConfirmTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف الضيف من الدليل؟'**
  String get deleteGuestConfirmTitle;

  /// No description provided for @deleteGuestConfirmDesc.
  ///
  /// In ar, this message translates to:
  /// **'سيتم حذف جهة الاتصال من الدليل العام. سجلات حضوره في الفعاليات السابقة ستبقى محفوظة بأمان.'**
  String get deleteGuestConfirmDesc;

  /// No description provided for @guestDeletedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم حذف الضيف'**
  String get guestDeletedSuccess;

  /// No description provided for @defaultCompanions.
  ///
  /// In ar, this message translates to:
  /// **'المرافقون الافتراضيون'**
  String get defaultCompanions;

  /// No description provided for @defaultCompanionsDesc.
  ///
  /// In ar, this message translates to:
  /// **'العدد المعتاد للمرافقين عند دعوة هذا الضيف'**
  String get defaultCompanionsDesc;

  /// No description provided for @assignGroups.
  ///
  /// In ar, this message translates to:
  /// **'التصنيفات والمجموعات'**
  String get assignGroups;

  /// No description provided for @noGroupsCreatedYet.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مجموعات تم إنشاؤها بعد'**
  String get noGroupsCreatedYet;

  /// No description provided for @eventsCountShort.
  ///
  /// In ar, this message translates to:
  /// **'فعاليات'**
  String get eventsCountShort;

  /// No description provided for @addGuestsToDirectoryHint.
  ///
  /// In ar, this message translates to:
  /// **'أضف جهات الاتصال للدليل العام لتتمكن من دعوتهم لأي فعالية بسهولة'**
  String get addGuestsToDirectoryHint;

  /// No description provided for @exportCsvSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم تصدير ملف الضيوف بنجاح'**
  String get exportCsvSuccess;

  /// No description provided for @addedToGroupSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تمت إضافة الضيوف للمجموعة بنجاح'**
  String get addedToGroupSuccess;

  /// No description provided for @selectedCount.
  ///
  /// In ar, this message translates to:
  /// **'محدد'**
  String get selectedCount;

  /// No description provided for @manageGroupMembers.
  ///
  /// In ar, this message translates to:
  /// **'تحديد ضيوف المجموعة'**
  String get manageGroupMembers;

  /// No description provided for @manageGroupMembersSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'اختر الضيوف لإضافتهم إلى {group}'**
  String manageGroupMembersSubtitle(String group);

  /// No description provided for @saveMembersCount.
  ///
  /// In ar, this message translates to:
  /// **'حفظ ({count})'**
  String saveMembersCount(int count);

  /// No description provided for @groupMembersUpdatedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديث ضيوف المجموعة بنجاح'**
  String get groupMembersUpdatedSuccess;

  /// No description provided for @deselectAll.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء التحديد'**
  String get deselectAll;

  /// No description provided for @selectedOfTotal.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديد {selected} من {total}'**
  String selectedOfTotal(int selected, int total);

  /// No description provided for @noGuestsInDirectory.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد ضيوف في الدليل'**
  String get noGuestsInDirectory;

  /// No description provided for @staffManagement.
  ///
  /// In ar, this message translates to:
  /// **'إدارة الطاقم'**
  String get staffManagement;

  /// No description provided for @addStaff.
  ///
  /// In ar, this message translates to:
  /// **'إضافة منظم'**
  String get addStaff;

  /// No description provided for @inviteStaff.
  ///
  /// In ar, this message translates to:
  /// **'دعوة منظم'**
  String get inviteStaff;

  /// No description provided for @editStaff.
  ///
  /// In ar, this message translates to:
  /// **'تعديل بيانات المنظم'**
  String get editStaff;

  /// No description provided for @staffDetails.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل المنظم'**
  String get staffDetails;

  /// No description provided for @staffMembers.
  ///
  /// In ar, this message translates to:
  /// **'طاقم العمل'**
  String get staffMembers;

  /// No description provided for @staffName.
  ///
  /// In ar, this message translates to:
  /// **'الاسم الكامل'**
  String get staffName;

  /// No description provided for @staffPhone.
  ///
  /// In ar, this message translates to:
  /// **'رقم الهاتف'**
  String get staffPhone;

  /// No description provided for @staffEmail.
  ///
  /// In ar, this message translates to:
  /// **'البريد الإلكتروني'**
  String get staffEmail;

  /// No description provided for @staffStatusActive.
  ///
  /// In ar, this message translates to:
  /// **'نشط'**
  String get staffStatusActive;

  /// No description provided for @staffStatusInvited.
  ///
  /// In ar, this message translates to:
  /// **'تمت الدعوة'**
  String get staffStatusInvited;

  /// No description provided for @staffStatusDisabled.
  ///
  /// In ar, this message translates to:
  /// **'معطل'**
  String get staffStatusDisabled;

  /// No description provided for @staffFilterAll.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get staffFilterAll;

  /// No description provided for @staffFilterActive.
  ///
  /// In ar, this message translates to:
  /// **'النشطون'**
  String get staffFilterActive;

  /// No description provided for @staffFilterInvited.
  ///
  /// In ar, this message translates to:
  /// **'تمت دعوتهم'**
  String get staffFilterInvited;

  /// No description provided for @staffFilterDisabled.
  ///
  /// In ar, this message translates to:
  /// **'المعطلون'**
  String get staffFilterDisabled;

  /// No description provided for @assignedEvents.
  ///
  /// In ar, this message translates to:
  /// **'الفعاليات المعينة'**
  String get assignedEvents;

  /// No description provided for @assignedEventsCount.
  ///
  /// In ar, this message translates to:
  /// **'{count} فعاليات معينة'**
  String assignedEventsCount(int count);

  /// No description provided for @noAssignedEvents.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد فعاليات معينة'**
  String get noAssignedEvents;

  /// No description provided for @noStaffYet.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد منظمون حتى الآن'**
  String get noStaffYet;

  /// No description provided for @noStaffDesc.
  ///
  /// In ar, this message translates to:
  /// **'أضف منظمين ومشرفي بوابات لإدارة تسجيل الحضور ومسح التذاكر'**
  String get noStaffDesc;

  /// No description provided for @searchStaffHint.
  ///
  /// In ar, this message translates to:
  /// **'البحث بالاسم أو رقم الهاتف...'**
  String get searchStaffHint;

  /// No description provided for @resetPassword.
  ///
  /// In ar, this message translates to:
  /// **'إعادة تعيين كلمة المرور'**
  String get resetPassword;

  /// No description provided for @resetPasswordConfirmTitle.
  ///
  /// In ar, this message translates to:
  /// **'إعادة تعيين كلمة المرور؟'**
  String get resetPasswordConfirmTitle;

  /// No description provided for @resetPasswordConfirmDesc.
  ///
  /// In ar, this message translates to:
  /// **'سيتم إنشاء كلمة مرور مؤقتة جديدة وإنهاء جلسات الموظف الحالية.'**
  String get resetPasswordConfirmDesc;

  /// No description provided for @deactivateStaff.
  ///
  /// In ar, this message translates to:
  /// **'تعطيل الحساب'**
  String get deactivateStaff;

  /// No description provided for @activateStaff.
  ///
  /// In ar, this message translates to:
  /// **'تنشيط الحساب'**
  String get activateStaff;

  /// No description provided for @deactivateStaffConfirmTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعطيل حساب الموظف؟'**
  String get deactivateStaffConfirmTitle;

  /// No description provided for @deactivateStaffConfirmDesc.
  ///
  /// In ar, this message translates to:
  /// **'سيتم تسجيل خروج الموظف فوراً ولن يتمكن من مسح التذاكر حتى تتم إعادة تنشيطه.'**
  String get deactivateStaffConfirmDesc;

  /// No description provided for @deleteStaff.
  ///
  /// In ar, this message translates to:
  /// **'حذف الموظف'**
  String get deleteStaff;

  /// No description provided for @deleteStaffConfirmTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف حساب الموظف؟'**
  String get deleteStaffConfirmTitle;

  /// No description provided for @deleteStaffConfirmDesc.
  ///
  /// In ar, this message translates to:
  /// **'هل أنت متأكد من حذف هذا الموظف؟ لا يمكن التراجع عن هذا الإجراء.'**
  String get deleteStaffConfirmDesc;

  /// No description provided for @staffHasHistoryTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن حذف الموظف'**
  String get staffHasHistoryTitle;

  /// No description provided for @staffHasHistoryDesc.
  ///
  /// In ar, this message translates to:
  /// **'هذا الموظف لديه سجلات حضور أو نشاطات سابقة في الفعاليات. يمكنك تعطيل حسابه بدلاً من الحذف.'**
  String get staffHasHistoryDesc;

  /// No description provided for @deactivateInstead.
  ///
  /// In ar, this message translates to:
  /// **'تعطيل الحساب بدلاً من ذلك'**
  String get deactivateInstead;

  /// No description provided for @credentialsTitle.
  ///
  /// In ar, this message translates to:
  /// **'بيانات الدخول للموظف'**
  String get credentialsTitle;

  /// No description provided for @credentialsSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'شارك بيانات الدخول هذه مع الموظف ليتمكن من تسجيل الدخول.'**
  String get credentialsSubtitle;

  /// No description provided for @tempPassword.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور المؤقتة'**
  String get tempPassword;

  /// No description provided for @tempPasswordWarning.
  ///
  /// In ar, this message translates to:
  /// **'تُعرض كلمة المرور المؤقتة لمرة واحدة فقط ولن تظهر مجدداً. يرجى نسخها أو إرسالها الآن.'**
  String get tempPasswordWarning;

  /// No description provided for @copyCredentials.
  ///
  /// In ar, this message translates to:
  /// **'نسخ بيانات الدخول'**
  String get copyCredentials;

  /// No description provided for @credentialsCopied.
  ///
  /// In ar, this message translates to:
  /// **'تم نسخ بيانات الدخول إلى الحافظة'**
  String get credentialsCopied;

  /// No description provided for @sendViaWhatsApp.
  ///
  /// In ar, this message translates to:
  /// **'إرسال عبر واتساب'**
  String get sendViaWhatsApp;

  /// No description provided for @changePasswordTitle.
  ///
  /// In ar, this message translates to:
  /// **'تغيير كلمة المرور'**
  String get changePasswordTitle;

  /// No description provided for @changePasswordSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'يرجى إنشاء كلمة مرور جديدة وآمنة لحسابك للمتابعة.'**
  String get changePasswordSubtitle;

  /// No description provided for @currentPassword.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور الحالية (المؤقتة)'**
  String get currentPassword;

  /// No description provided for @newPassword.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور الجديدة'**
  String get newPassword;

  /// No description provided for @confirmNewPassword.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد كلمة المرور الجديدة'**
  String get confirmNewPassword;

  /// No description provided for @passwordChangedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديث كلمة المرور بنجاح!'**
  String get passwordChangedSuccess;

  /// No description provided for @passwordsDoNotMatch.
  ///
  /// In ar, this message translates to:
  /// **'كلمتا المرور غير متطابقتين'**
  String get passwordsDoNotMatch;

  /// No description provided for @passwordTooShort.
  ///
  /// In ar, this message translates to:
  /// **'يجب ألا تقل كلمة المرور عن 8 خانات'**
  String get passwordTooShort;

  /// No description provided for @selectStaff.
  ///
  /// In ar, this message translates to:
  /// **'تحديد المنظمين'**
  String get selectStaff;

  /// No description provided for @assignStaff.
  ///
  /// In ar, this message translates to:
  /// **'تعيين المنظمين'**
  String get assignStaff;

  /// No description provided for @manageStaff.
  ///
  /// In ar, this message translates to:
  /// **'إدارة المنظمين'**
  String get manageStaff;

  /// No description provided for @staffPickerEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لم يتم العثور على منظمين نشطين'**
  String get staffPickerEmpty;

  /// No description provided for @moreMenuVenuesSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'إدارة القاعات والمواقع والبوابات'**
  String get moreMenuVenuesSubtitle;

  /// No description provided for @moreMenuStaffSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'إدارة منظمي ومشرفي البوابات'**
  String get moreMenuStaffSubtitle;

  /// No description provided for @moreMenuProfileSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'عرض وتعديل بيانات الحساب'**
  String get moreMenuProfileSubtitle;

  /// No description provided for @moreMenuHelpSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'الأسئلة الشائعة والدعم الفني'**
  String get moreMenuHelpSubtitle;

  /// No description provided for @moreMenuAnalyticsSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'التقارير والإحصائيات'**
  String get moreMenuAnalyticsSubtitle;

  /// No description provided for @moreMenuSettingsSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'تفضيلات التطبيق والأمان'**
  String get moreMenuSettingsSubtitle;

  /// No description provided for @assignedGateStaff.
  ///
  /// In ar, this message translates to:
  /// **'طاقم البوابة المعين'**
  String get assignedGateStaff;

  /// No description provided for @noStaffAssignedToEvent.
  ///
  /// In ar, this message translates to:
  /// **'لم يتم تعيين أي منظم لهذه الفعالية'**
  String get noStaffAssignedToEvent;

  /// No description provided for @staffAssignedUpdatedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديث طاقم الفعالية بنجاح'**
  String get staffAssignedUpdatedSuccess;

  /// No description provided for @staffAccessRestricted.
  ///
  /// In ar, this message translates to:
  /// **'صلاحية الوصول مقتصرة على المنظمين وملاك مساحة العمل فقط.'**
  String get staffAccessRestricted;

  /// No description provided for @noMatchingStaffFound.
  ///
  /// In ar, this message translates to:
  /// **'لم يتم العثور على منظمين مطابقين للبحث'**
  String get noMatchingStaffFound;

  /// No description provided for @callAction.
  ///
  /// In ar, this message translates to:
  /// **'اتصال'**
  String get callAction;

  /// No description provided for @whatsAppAction.
  ///
  /// In ar, this message translates to:
  /// **'واتساب'**
  String get whatsAppAction;

  /// No description provided for @whatsAppCallAction.
  ///
  /// In ar, this message translates to:
  /// **'اتصال واتساب'**
  String get whatsAppCallAction;

  /// No description provided for @resetPasswordAction.
  ///
  /// In ar, this message translates to:
  /// **'إعادة تعيين كلمة المرور'**
  String get resetPasswordAction;

  /// No description provided for @invitedPendingLogin.
  ///
  /// In ar, this message translates to:
  /// **'تمت الدعوة (في انتظار أول دخول)'**
  String get invitedPendingLogin;

  /// No description provided for @assignedEventsUpper.
  ///
  /// In ar, this message translates to:
  /// **'الفعاليات المعينة'**
  String get assignedEventsUpper;

  /// No description provided for @accountManagementUpper.
  ///
  /// In ar, this message translates to:
  /// **'إدارة الحساب'**
  String get accountManagementUpper;

  /// No description provided for @noEventsAssignedToStaff.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد فعاليات معينة لهذا المنظم حالياً.'**
  String get noEventsAssignedToStaff;

  /// No description provided for @venuePending.
  ///
  /// In ar, this message translates to:
  /// **'الموقع قيد التحديد'**
  String get venuePending;

  /// No description provided for @deactivateStaffSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الجلسات النشطة ومنع مسح تذاكر الدخول'**
  String get deactivateStaffSubtitle;

  /// No description provided for @activateStaffSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'استعادة إمكانية تسجيل الدخول ومسح التذاكر'**
  String get activateStaffSubtitle;

  /// No description provided for @deleteStaffSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'مسموح فقط في حال لم يسبق للمنظم تسجيل الدخول أو مسح أي تذاكر'**
  String get deleteStaffSubtitle;

  /// No description provided for @resetPasswordConfirmBody.
  ///
  /// In ar, this message translates to:
  /// **'سيتم إنشاء كلمة مرور مؤقتة جديدة من 10 خانات وإنهاء كافة الجلسات النشطة لـ {name}.'**
  String resetPasswordConfirmBody(String name);

  /// No description provided for @deactivateStaffConfirmBody.
  ///
  /// In ar, this message translates to:
  /// **'سيتم تسجيل خروج {name} فوراً ولن يتمكن من مسح التذاكر حتى تتم إعادة تنشيطه.'**
  String deactivateStaffConfirmBody(String name);

  /// No description provided for @activateStaffConfirmBody.
  ///
  /// In ar, this message translates to:
  /// **'سيتم استعادة وصول {name} إلى حسابه والفعاليات المعينة له.'**
  String activateStaffConfirmBody(String name);

  /// No description provided for @deleteStaffConfirmBody.
  ///
  /// In ar, this message translates to:
  /// **'هل أنت متأكد من حذف حساب {name}؟ الحسابات التي لها سجل حضور لا يمكن حذفها ويجب تعطيلها بدلاً من ذلك.'**
  String deleteStaffConfirmBody(String name);

  /// No description provided for @couldNotLaunchPhone.
  ///
  /// In ar, this message translates to:
  /// **'تعذر تشغيل تطبيق الهاتف.'**
  String get couldNotLaunchPhone;

  /// No description provided for @couldNotOpenWhatsApp.
  ///
  /// In ar, this message translates to:
  /// **'تعذر فتح تطبيق واتساب.'**
  String get couldNotOpenWhatsApp;

  /// No description provided for @staffDeactivatedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم تعطيل حساب المنظم'**
  String get staffDeactivatedSuccess;

  /// No description provided for @staffActivatedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم تنشيط حساب المنظم'**
  String get staffActivatedSuccess;

  /// No description provided for @staffDeletedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم حذف المنظم بنجاح'**
  String get staffDeletedSuccess;

  /// No description provided for @staffNotFound.
  ///
  /// In ar, this message translates to:
  /// **'لم يتم العثور على المنظم'**
  String get staffNotFound;

  /// No description provided for @staffInfoUpper.
  ///
  /// In ar, this message translates to:
  /// **'معلومات المنظم'**
  String get staffInfoUpper;

  /// No description provided for @staffNameHint.
  ///
  /// In ar, this message translates to:
  /// **'مثال: أحمد المنصور'**
  String get staffNameHint;

  /// No description provided for @fullNameRequired.
  ///
  /// In ar, this message translates to:
  /// **'الاسم الكامل مطلوب'**
  String get fullNameRequired;

  /// No description provided for @nameMinLength.
  ///
  /// In ar, this message translates to:
  /// **'يجب ألا يقل الاسم عن حرفين'**
  String get nameMinLength;

  /// No description provided for @staffPhoneHint.
  ///
  /// In ar, this message translates to:
  /// **'09xxxxxxxx أو +2189xxxxxxxx'**
  String get staffPhoneHint;

  /// No description provided for @phoneRequired.
  ///
  /// In ar, this message translates to:
  /// **'رقم الهاتف مطلوب'**
  String get phoneRequired;

  /// No description provided for @invalidPhone.
  ///
  /// In ar, this message translates to:
  /// **'يرجى إدخال رقم هاتف صالح'**
  String get invalidPhone;

  /// No description provided for @staffEmailHint.
  ///
  /// In ar, this message translates to:
  /// **'staff@example.com'**
  String get staffEmailHint;

  /// No description provided for @invalidEmail.
  ///
  /// In ar, this message translates to:
  /// **'البريد الإلكتروني غير صالح'**
  String get invalidEmail;

  /// No description provided for @assignToEventsUpper.
  ///
  /// In ar, this message translates to:
  /// **'التعيين للفعاليات'**
  String get assignToEventsUpper;

  /// No description provided for @selectedEventsCount.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديد {count}'**
  String selectedEventsCount(int count);

  /// No description provided for @assignEventsDescription.
  ///
  /// In ar, this message translates to:
  /// **'سيتمكن المنظم فقط من مسح التذاكر وعرض قوائم الحضور للفعاليات المعينة له.'**
  String get assignEventsDescription;

  /// No description provided for @noUpcomingEventsToAssign.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد فعاليات قادمة متاحة للتعيين.'**
  String get noUpcomingEventsToAssign;

  /// No description provided for @saveChangesBtn.
  ///
  /// In ar, this message translates to:
  /// **'حفظ التعديلات'**
  String get saveChangesBtn;

  /// No description provided for @createStaffSubmitBtn.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء الحساب وتوليد بيانات الدخول'**
  String get createStaffSubmitBtn;

  /// No description provided for @staffUpdatedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديث بيانات المنظم بنجاح'**
  String get staffUpdatedSuccess;

  /// No description provided for @shareCredentialsWith.
  ///
  /// In ar, this message translates to:
  /// **'شارك بيانات الدخول هذه مع {name} للبدء في مسح تذاكر البوابة.'**
  String shareCredentialsWith(String name);

  /// No description provided for @loginIdentifierUpper.
  ///
  /// In ar, this message translates to:
  /// **'بيانات تسجيل الدخول'**
  String get loginIdentifierUpper;

  /// No description provided for @tempPasswordUpper.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور المؤقتة'**
  String get tempPasswordUpper;

  /// No description provided for @doneBtn.
  ///
  /// In ar, this message translates to:
  /// **'تم'**
  String get doneBtn;

  /// No description provided for @noActiveStaffToAssign.
  ///
  /// In ar, this message translates to:
  /// **'أضف منظم بوابة لتتمكن من تعيينه للفعاليات.'**
  String get noActiveStaffToAssign;

  /// No description provided for @confirmSelectionCount.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد التحديد ({count})'**
  String confirmSelectionCount(int count);

  /// No description provided for @tempPasswordInputHint.
  ///
  /// In ar, this message translates to:
  /// **'أدخل كلمة المرور المؤقتة المكونة من 10 خانات'**
  String get tempPasswordInputHint;

  /// No description provided for @tempPasswordRequired.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور المؤقتة مطلوبة'**
  String get tempPasswordRequired;

  /// No description provided for @newPasswordInputHint.
  ///
  /// In ar, this message translates to:
  /// **'8 خانات على الأقل تشمل حروفاً وأرقاماً'**
  String get newPasswordInputHint;

  /// No description provided for @newPasswordRequired.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور الجديدة مطلوبة'**
  String get newPasswordRequired;

  /// No description provided for @confirmPasswordInputHint.
  ///
  /// In ar, this message translates to:
  /// **'أعد إدخال كلمة المرور الجديدة'**
  String get confirmPasswordInputHint;

  /// No description provided for @setPasswordAndAccessGate.
  ///
  /// In ar, this message translates to:
  /// **'تعيين كلمة المرور وبدء العمل'**
  String get setPasswordAndAccessGate;

  /// No description provided for @contactSupport.
  ///
  /// In ar, this message translates to:
  /// **'تواصل مع الدعم الفني'**
  String get contactSupport;

  /// No description provided for @contactSupportDesc.
  ///
  /// In ar, this message translates to:
  /// **'هل تحتاج إلى مساعدة؟ فريق الدعم متاح للإجابة على استفساراتك مباشرة.'**
  String get contactSupportDesc;

  /// No description provided for @contactViaWhatsApp.
  ///
  /// In ar, this message translates to:
  /// **'واتساب'**
  String get contactViaWhatsApp;

  /// No description provided for @contactViaPhone.
  ///
  /// In ar, this message translates to:
  /// **'اتصال هاتفي'**
  String get contactViaPhone;

  /// No description provided for @contactViaEmail.
  ///
  /// In ar, this message translates to:
  /// **'البريد الإلكتروني'**
  String get contactViaEmail;

  /// No description provided for @faqSectionTitle.
  ///
  /// In ar, this message translates to:
  /// **'الأسئلة الشائعة'**
  String get faqSectionTitle;

  /// No description provided for @faqOfflineCheckinTitle.
  ///
  /// In ar, this message translates to:
  /// **'كيف يعمل تسجيل الدخول بدون إنترنت؟'**
  String get faqOfflineCheckinTitle;

  /// No description provided for @faqOfflineCheckinDesc.
  ///
  /// In ar, this message translates to:
  /// **'يستخدم تطبيق مراسم قاعدة بيانات محلية SQLite. يمكنك الاستمرار في مسح التذاكر بسلاسة حتى لو انقطع الاتصال بالإنترنت، حيث يتم حفظ السجلات محلياً ومزامنتها تلقائياً عند عودة الاتصال.'**
  String get faqOfflineCheckinDesc;

  /// No description provided for @faqStaffManagementTitle.
  ///
  /// In ar, this message translates to:
  /// **'كيف أدعو وأدير موظفي البوابات؟'**
  String get faqStaffManagementTitle;

  /// No description provided for @faqStaffManagementDesc.
  ///
  /// In ar, this message translates to:
  /// **'من قائمة المزيد، افتح إدارة الموظفين، اضغط على \'+ دعوة موظف\'، أدخل بياناتهم وعينهم للفعاليات، ثم شارك معهم بيانات الدخول المؤقتة. سيُطلب منهم تعيين كلمة مرور دائمة عند أول تسجيل دخول.'**
  String get faqStaffManagementDesc;

  /// No description provided for @faqVenueMapTitle.
  ///
  /// In ar, this message translates to:
  /// **'كيف أضيف القاعات وأحدد مواقع الخريطة؟'**
  String get faqVenueMapTitle;

  /// No description provided for @faqVenueMapDesc.
  ///
  /// In ar, this message translates to:
  /// **'افتح القاعات والمواقع من قائمة المزيد، اضغط \'قاعة جديدة\'، أدخل السعة وبيانات التواصل، وحدد الموقع بدقة على الخريطة التفاعلية أو استخدم زر تحديد الموقع GPS.'**
  String get faqVenueMapDesc;

  /// No description provided for @faqGuestsRsvpTitle.
  ///
  /// In ar, this message translates to:
  /// **'كيف أدير قوائم الضيوف والردود؟'**
  String get faqGuestsRsvpTitle;

  /// No description provided for @faqGuestsRsvpDesc.
  ///
  /// In ar, this message translates to:
  /// **'انتقل إلى تبويب الضيوف لعرض الدليل الشامل. يمكنك إضافة ضيوف وتنظيمهم في مجموعات ومتابعة حالات تأكيد الواتساب والحضور لحظياً.'**
  String get faqGuestsRsvpDesc;

  /// No description provided for @legalAndPolicies.
  ///
  /// In ar, this message translates to:
  /// **'الشروط والسياسات'**
  String get legalAndPolicies;

  /// No description provided for @privacyPolicy.
  ///
  /// In ar, this message translates to:
  /// **'سياسة الخصوصية'**
  String get privacyPolicy;

  /// No description provided for @termsOfService.
  ///
  /// In ar, this message translates to:
  /// **'شروط الخدمة'**
  String get termsOfService;

  /// No description provided for @openExternalLinkError.
  ///
  /// In ar, this message translates to:
  /// **'تعذر فتح الرابط الخارجي'**
  String get openExternalLinkError;

  /// No description provided for @appVersionLabel.
  ///
  /// In ar, this message translates to:
  /// **'منصة مراسم'**
  String get appVersionLabel;

  /// No description provided for @appVersionBuild.
  ///
  /// In ar, this message translates to:
  /// **'الإصدار 1.0.0 (البناء 1)'**
  String get appVersionBuild;

  /// No description provided for @profileTitle.
  ///
  /// In ar, this message translates to:
  /// **'الملف الشخصي'**
  String get profileTitle;

  /// No description provided for @personalInfo.
  ///
  /// In ar, this message translates to:
  /// **'المعلومات الشخصية'**
  String get personalInfo;

  /// No description provided for @organizationDetails.
  ///
  /// In ar, this message translates to:
  /// **'تفاصيل المؤسسة'**
  String get organizationDetails;

  /// No description provided for @roleAndPermissions.
  ///
  /// In ar, this message translates to:
  /// **'الدور والصلاحيات'**
  String get roleAndPermissions;

  /// No description provided for @accountSecurity.
  ///
  /// In ar, this message translates to:
  /// **'أمان الحساب'**
  String get accountSecurity;

  /// No description provided for @changePassword.
  ///
  /// In ar, this message translates to:
  /// **'تغيير كلمة المرور'**
  String get changePassword;

  /// No description provided for @changePasswordDesc.
  ///
  /// In ar, this message translates to:
  /// **'تحديث كلمة مرور حسابك'**
  String get changePasswordDesc;

  /// No description provided for @activeSession.
  ///
  /// In ar, this message translates to:
  /// **'جلسة نشطة'**
  String get activeSession;

  /// No description provided for @activeSessionDesc.
  ///
  /// In ar, this message translates to:
  /// **'تم تسجيل الدخول بأمان برمز JWT'**
  String get activeSessionDesc;

  /// No description provided for @sqliteLocalFirstReady.
  ///
  /// In ar, this message translates to:
  /// **'قاعدة البيانات المحلية جاهزة'**
  String get sqliteLocalFirstReady;

  /// No description provided for @logoutConfirmTitle.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد تسجيل الخروج'**
  String get logoutConfirmTitle;

  /// No description provided for @logoutConfirmMessage.
  ///
  /// In ar, this message translates to:
  /// **'هل أنت متأكد من رغبتك في تسجيل الخروج من تطبيق مراسم؟'**
  String get logoutConfirmMessage;

  /// No description provided for @analyticsTitle.
  ///
  /// In ar, this message translates to:
  /// **'التحليلات والتقارير'**
  String get analyticsTitle;

  /// No description provided for @analyticsOverview.
  ///
  /// In ar, this message translates to:
  /// **'نظرة عامة'**
  String get analyticsOverview;

  /// No description provided for @activeVenuesLabel.
  ///
  /// In ar, this message translates to:
  /// **'القاعات النشطة'**
  String get activeVenuesLabel;

  /// No description provided for @totalInvitedGuests.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي المدعوين'**
  String get totalInvitedGuests;

  /// No description provided for @totalAttendedGuests.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي الحضور'**
  String get totalAttendedGuests;

  /// No description provided for @checkInRate.
  ///
  /// In ar, this message translates to:
  /// **'نسبة الحضور'**
  String get checkInRate;

  /// No description provided for @rsvpDistribution.
  ///
  /// In ar, this message translates to:
  /// **'توزيع الردود'**
  String get rsvpDistribution;

  /// No description provided for @confirmedGuests.
  ///
  /// In ar, this message translates to:
  /// **'مؤكد'**
  String get confirmedGuests;

  /// No description provided for @pendingGuests.
  ///
  /// In ar, this message translates to:
  /// **'قيد الانتظار'**
  String get pendingGuests;

  /// No description provided for @declinedGuests.
  ///
  /// In ar, this message translates to:
  /// **'معتذر'**
  String get declinedGuests;

  /// No description provided for @gateOperations.
  ///
  /// In ar, this message translates to:
  /// **'عمليات البوابات'**
  String get gateOperations;

  /// No description provided for @scannerPerformance.
  ///
  /// In ar, this message translates to:
  /// **'الماسح السريع بدون إنترنت نشط'**
  String get scannerPerformance;

  /// No description provided for @filterAllEvents.
  ///
  /// In ar, this message translates to:
  /// **'جميع الفعاليات'**
  String get filterAllEvents;

  /// No description provided for @analyticsEmptySubtitle.
  ///
  /// In ar, this message translates to:
  /// **'أنشئ فعاليات وادعُ الضيوف لمشاهدة إحصائيات ومؤشرات الحضور.'**
  String get analyticsEmptySubtitle;

  /// No description provided for @bulkDeleteStaffTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف موظفي البوابة المحددين؟'**
  String get bulkDeleteStaffTitle;

  /// No description provided for @bulkDeleteStaffConfirm.
  ///
  /// In ar, this message translates to:
  /// **'هل أنت متأكد من رغبتك في حذف {count} من موظفي البوابة المحددين؟'**
  String bulkDeleteStaffConfirm(int count);

  /// No description provided for @bulkDeleteVenuesTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف القاعات المحددة؟'**
  String get bulkDeleteVenuesTitle;

  /// No description provided for @bulkDeleteVenuesConfirm.
  ///
  /// In ar, this message translates to:
  /// **'هل أنت متأكد من رغبتك في حذف {count} من القاعات المحددة؟ لا يمكن التراجع عن هذا الإجراء.'**
  String bulkDeleteVenuesConfirm(int count);

  /// No description provided for @venuesDeletedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم حذف القاعات المحددة بنجاح'**
  String get venuesDeletedSuccess;

  /// No description provided for @guestsDeletedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم حذف الضيوف المحددين بنجاح'**
  String get guestsDeletedSuccess;

  /// No description provided for @connectivityOffline.
  ///
  /// In ar, this message translates to:
  /// **'أنت غير متصل بالإنترنت. تم حفظ التغييرات محلياً.'**
  String get connectivityOffline;

  /// No description provided for @connectivityReconnecting.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ إعادة الاتصال بالشبكة...'**
  String get connectivityReconnecting;

  /// No description provided for @connectivityOnline.
  ///
  /// In ar, this message translates to:
  /// **'تمت استعادة الاتصال بالإنترنت'**
  String get connectivityOnline;

  /// No description provided for @connectivitySyncing.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ مزامنة التغييرات المعلقة...'**
  String get connectivitySyncing;

  /// No description provided for @noInternetError.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد اتصال بالإنترنت. تحقق من اتصالك وحاول مرة أخرى.'**
  String get noInternetError;

  /// No description provided for @serverUnreachableError.
  ///
  /// In ar, this message translates to:
  /// **'لا نستطيع الوصول إلى السيرفر. الرجاء إعادة المحاولة لاحقاً.'**
  String get serverUnreachableError;

  /// No description provided for @requestTimeoutError.
  ///
  /// In ar, this message translates to:
  /// **'لا نستطيع الوصول إلى السيرفر. الرجاء إعادة المحاولة لاحقاً.'**
  String get requestTimeoutError;

  /// No description provided for @saveGuestBtn.
  ///
  /// In ar, this message translates to:
  /// **'حفظ الضيف'**
  String get saveGuestBtn;

  /// No description provided for @saveAllGuestsBtn.
  ///
  /// In ar, this message translates to:
  /// **'حفظ الكل ({count})'**
  String saveAllGuestsBtn(int count);

  /// No description provided for @guestPhoneAlreadyExists.
  ///
  /// In ar, this message translates to:
  /// **'رقم الهاتف مسجل بالفعل لضيف آخر في الدليل.'**
  String get guestPhoneAlreadyExists;

  /// No description provided for @guestNameRequired.
  ///
  /// In ar, this message translates to:
  /// **'اسم الضيف مطلوب'**
  String get guestNameRequired;

  /// No description provided for @guestPhoneRequired.
  ///
  /// In ar, this message translates to:
  /// **'رقم الهاتف مطلوب'**
  String get guestPhoneRequired;

  /// No description provided for @guestsAddedWithDuplicates.
  ///
  /// In ar, this message translates to:
  /// **'تمت إضافة {created} ضيف (وتم تخطي {duplicates} مكرر)'**
  String guestsAddedWithDuplicates(int created, int duplicates);

  /// No description provided for @noGuestsToAdd.
  ///
  /// In ar, this message translates to:
  /// **'يرجى إدخال بيانات الضيف أو إضافة ضيوف للحفظ'**
  String get noGuestsToAdd;

  /// No description provided for @guestNameHint.
  ///
  /// In ar, this message translates to:
  /// **'الاسم الكامل للضيف'**
  String get guestNameHint;

  /// No description provided for @queuedGuestsCount.
  ///
  /// In ar, this message translates to:
  /// **'الضيوف في القائمة'**
  String get queuedGuestsCount;

  /// No description provided for @changesSavedOffline.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ التغييرات محلياً وستتم مزامنتها عند توفر الإنترنت.'**
  String get changesSavedOffline;

  /// No description provided for @reconnectRequiredTitle.
  ///
  /// In ar, this message translates to:
  /// **'مطلوب التحقق من الجلسة'**
  String get reconnectRequiredTitle;

  /// No description provided for @reconnectRequiredDesc.
  ///
  /// In ar, this message translates to:
  /// **'انتهت فترة السماح لاستخدام التطبيق دون اتصال. يرجى الاتصال بالإنترنت للتحقق من حسابك ومتابعة العمل.'**
  String get reconnectRequiredDesc;

  /// No description provided for @retryVerification.
  ///
  /// In ar, this message translates to:
  /// **'إعادة التحقق'**
  String get retryVerification;

  /// No description provided for @setupRequiredTitle.
  ///
  /// In ar, this message translates to:
  /// **'مطلوب الإعداد الأولي'**
  String get setupRequiredTitle;

  /// No description provided for @setupRequiredDesc.
  ///
  /// In ar, this message translates to:
  /// **'الاتصال بالإنترنت مطلوب لتنزيل بيانات مؤسستك قبل بدء العمل دون اتصال.'**
  String get setupRequiredDesc;

  /// No description provided for @retrySetup.
  ///
  /// In ar, this message translates to:
  /// **'إعادة المحاولة'**
  String get retrySetup;

  /// No description provided for @initialDownloadIncomplete.
  ///
  /// In ar, this message translates to:
  /// **'التنزيل الأولي غير مكتمل. قد تكون بعض البيانات مفقودة.'**
  String get initialDownloadIncomplete;

  /// No description provided for @retryDownload.
  ///
  /// In ar, this message translates to:
  /// **'إعادة التنزيل'**
  String get retryDownload;

  /// No description provided for @actionRequiresInternet.
  ///
  /// In ar, this message translates to:
  /// **'يتطلب هذا الإجراء اتصالاً بالإنترنت: {action}'**
  String actionRequiresInternet(String action);

  /// No description provided for @actionWifiSignInRequired.
  ///
  /// In ar, this message translates to:
  /// **'شبكة الواي فاي تتطلب تسجيل الدخول'**
  String get actionWifiSignInRequired;

  /// No description provided for @actionWifiSignInDesc.
  ///
  /// In ar, this message translates to:
  /// **'أنت متصل بشبكة واي فاي تتطلب تسجيل الدخول. يرجى تسجيل الدخول إلى الشبكة أو التبديل لشبكة أخرى للمتابعة.'**
  String get actionWifiSignInDesc;

  /// No description provided for @openSignInPage.
  ///
  /// In ar, this message translates to:
  /// **'فتح صفحة الدخول'**
  String get openSignInPage;

  /// No description provided for @promptOfflineTitle.
  ///
  /// In ar, this message translates to:
  /// **'العمل دون اتصال'**
  String get promptOfflineTitle;

  /// No description provided for @promptOfflineDesc.
  ///
  /// In ar, this message translates to:
  /// **'أنت غير متصل بالإنترنت حالياً. هل ترغب في حفظ هذا التغيير محلياً ومزامنته لاحقاً، أم الانتظار لحين توفر الاتصال؟'**
  String get promptOfflineDesc;

  /// No description provided for @proceedOffline.
  ///
  /// In ar, this message translates to:
  /// **'المتابعة دون اتصال'**
  String get proceedOffline;

  /// No description provided for @waitForConnection.
  ///
  /// In ar, this message translates to:
  /// **'انتظار الاتصال'**
  String get waitForConnection;

  /// No description provided for @retryConnection.
  ///
  /// In ar, this message translates to:
  /// **'فحص الاتصال'**
  String get retryConnection;

  /// No description provided for @connectionChecking.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ فحص الاتصال...'**
  String get connectionChecking;

  /// No description provided for @connectionStillOffline.
  ///
  /// In ar, this message translates to:
  /// **'لا يزال التطبيق دون اتصال. يرجى التأكد من اتصالك بالإنترنت.'**
  String get connectionStillOffline;

  /// No description provided for @actionCreateEvent.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء فعالية'**
  String get actionCreateEvent;

  /// No description provided for @actionCreateVenue.
  ///
  /// In ar, this message translates to:
  /// **'إضافة قاعة'**
  String get actionCreateVenue;

  /// No description provided for @actionCreateStaff.
  ///
  /// In ar, this message translates to:
  /// **'إضافة موظف'**
  String get actionCreateStaff;

  /// No description provided for @actionCreateTask.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء مهمة'**
  String get actionCreateTask;

  /// No description provided for @actionCreateGuest.
  ///
  /// In ar, this message translates to:
  /// **'إضافة ضيف'**
  String get actionCreateGuest;

  /// No description provided for @actionDelete.
  ///
  /// In ar, this message translates to:
  /// **'حذف'**
  String get actionDelete;

  /// No description provided for @actionSendInvitations.
  ///
  /// In ar, this message translates to:
  /// **'إرسال الدعوات'**
  String get actionSendInvitations;

  /// No description provided for @actionCopyFromEvent.
  ///
  /// In ar, this message translates to:
  /// **'نسخ من فعالية'**
  String get actionCopyFromEvent;

  /// No description provided for @actionExportData.
  ///
  /// In ar, this message translates to:
  /// **'تصدير البيانات'**
  String get actionExportData;

  /// No description provided for @actionChangePassword.
  ///
  /// In ar, this message translates to:
  /// **'تغيير كلمة المرور'**
  String get actionChangePassword;

  /// No description provided for @actionLogoutAll.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الخروج من جميع الأجهزة'**
  String get actionLogoutAll;

  /// No description provided for @actionDeleteAccount.
  ///
  /// In ar, this message translates to:
  /// **'حذف الحساب'**
  String get actionDeleteAccount;

  /// No description provided for @actionResetPassword.
  ///
  /// In ar, this message translates to:
  /// **'إعادة تعيين كلمة المرور'**
  String get actionResetPassword;

  /// No description provided for @actionManualSync.
  ///
  /// In ar, this message translates to:
  /// **'مزامنة يدوية'**
  String get actionManualSync;

  /// No description provided for @actionBulkImport.
  ///
  /// In ar, this message translates to:
  /// **'استيراد مجمّع'**
  String get actionBulkImport;

  /// No description provided for @actionCompleteTask.
  ///
  /// In ar, this message translates to:
  /// **'إكمال المهمة'**
  String get actionCompleteTask;

  /// No description provided for @actionReopenTask.
  ///
  /// In ar, this message translates to:
  /// **'إعادة فتح المهمة'**
  String get actionReopenTask;

  /// No description provided for @actionEditTask.
  ///
  /// In ar, this message translates to:
  /// **'تعديل المهمة'**
  String get actionEditTask;

  /// No description provided for @actionChangeRsvp.
  ///
  /// In ar, this message translates to:
  /// **'تعديل حالة الحضور'**
  String get actionChangeRsvp;

  /// No description provided for @actionAssignTable.
  ///
  /// In ar, this message translates to:
  /// **'تخصيص الطاولة'**
  String get actionAssignTable;

  /// No description provided for @actionEditCompanions.
  ///
  /// In ar, this message translates to:
  /// **'تعديل المرافقين'**
  String get actionEditCompanions;

  /// No description provided for @actionEditGuest.
  ///
  /// In ar, this message translates to:
  /// **'تعديل بيانات الضيف'**
  String get actionEditGuest;

  /// No description provided for @actionGroupMembership.
  ///
  /// In ar, this message translates to:
  /// **'إدارة المجموعات'**
  String get actionGroupMembership;

  /// No description provided for @actionEditEvent.
  ///
  /// In ar, this message translates to:
  /// **'تعديل الفعالية'**
  String get actionEditEvent;

  /// No description provided for @actionCheckInScan.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الحضور'**
  String get actionCheckInScan;

  /// No description provided for @connectivityCaptivePortal.
  ///
  /// In ar, this message translates to:
  /// **'شبكة الواي فاي تتطلب تسجيل الدخول'**
  String get connectivityCaptivePortal;

  /// No description provided for @connectivityBackendUnreachable.
  ///
  /// In ar, this message translates to:
  /// **'الخادم غير متاح حالياً • التطبيق يعمل دون اتصال'**
  String get connectivityBackendUnreachable;

  /// No description provided for @syncAndOfflineTitle.
  ///
  /// In ar, this message translates to:
  /// **'المزامنة والتخزين دون اتصال'**
  String get syncAndOfflineTitle;

  /// No description provided for @syncStatusTitle.
  ///
  /// In ar, this message translates to:
  /// **'حالة المزامنة'**
  String get syncStatusTitle;

  /// No description provided for @pendingOutboxChanges.
  ///
  /// In ar, this message translates to:
  /// **'تغييرات معلقة للمزامنة'**
  String get pendingOutboxChanges;

  /// No description provided for @allChangesSynced.
  ///
  /// In ar, this message translates to:
  /// **'جميع التغييرات متزامنة'**
  String get allChangesSynced;

  /// No description provided for @syncNow.
  ///
  /// In ar, this message translates to:
  /// **'مزامنة الآن'**
  String get syncNow;

  /// No description provided for @lastSyncedAt.
  ///
  /// In ar, this message translates to:
  /// **'آخر مزامنة {time}'**
  String lastSyncedAt(String time);

  /// No description provided for @lastOnlineAt.
  ///
  /// In ar, this message translates to:
  /// **'آخر اتصال {time}'**
  String lastOnlineAt(String time);

  /// No description provided for @databaseStorage.
  ///
  /// In ar, this message translates to:
  /// **'قاعدة البيانات المحلية'**
  String get databaseStorage;

  /// No description provided for @cachedRecords.
  ///
  /// In ar, this message translates to:
  /// **'السجلات المخزنة: {count}'**
  String cachedRecords(int count);

  /// No description provided for @importFromContacts.
  ///
  /// In ar, this message translates to:
  /// **'استيراد من جهات الاتصال'**
  String get importFromContacts;

  /// No description provided for @importFromVcf.
  ///
  /// In ar, this message translates to:
  /// **'استيراد من ملف VCF'**
  String get importFromVcf;

  /// No description provided for @importContactsTitle.
  ///
  /// In ar, this message translates to:
  /// **'استيراد جهات الاتصال'**
  String get importContactsTitle;

  /// No description provided for @chooseImportMethod.
  ///
  /// In ar, this message translates to:
  /// **'اختر طريقة الاستيراد'**
  String get chooseImportMethod;

  /// No description provided for @phoneContactsDesc.
  ///
  /// In ar, this message translates to:
  /// **'اختر جهات اتصال مباشرة من سجل الهاتف'**
  String get phoneContactsDesc;

  /// No description provided for @vcfFileDesc.
  ///
  /// In ar, this message translates to:
  /// **'استيراد جهات اتصال من ملف vCard (.vcf)'**
  String get vcfFileDesc;

  /// No description provided for @contactsPermissionRequired.
  ///
  /// In ar, this message translates to:
  /// **'إذن جهات الاتصال مطلوب'**
  String get contactsPermissionRequired;

  /// No description provided for @contactsPermissionRequiredDesc.
  ///
  /// In ar, this message translates to:
  /// **'يحتاج تطبيق مراسم إلى إذن الوصول إلى جهات الاتصال لاستيرادها. يرجى تفعيل الإذن في إعدادات جهازك.'**
  String get contactsPermissionRequiredDesc;

  /// No description provided for @openSettings.
  ///
  /// In ar, this message translates to:
  /// **'فتح الإعدادات'**
  String get openSettings;

  /// No description provided for @selectPhoneTitle.
  ///
  /// In ar, this message translates to:
  /// **'اختر رقم الهاتف'**
  String get selectPhoneTitle;

  /// No description provided for @selectPhoneDesc.
  ///
  /// In ar, this message translates to:
  /// **'تحتوي جهة الاتصال هذه على أرقام هواتف متعددة. اختر الرقم المراد استيراده:'**
  String get selectPhoneDesc;

  /// No description provided for @selectAll.
  ///
  /// In ar, this message translates to:
  /// **'تحديد الكل'**
  String get selectAll;

  /// No description provided for @validFilter.
  ///
  /// In ar, this message translates to:
  /// **'صالحة'**
  String get validFilter;

  /// No description provided for @duplicatesFilter.
  ///
  /// In ar, this message translates to:
  /// **'مكررة'**
  String get duplicatesFilter;

  /// No description provided for @invalidFilter.
  ///
  /// In ar, this message translates to:
  /// **'غير صالحة'**
  String get invalidFilter;

  /// No description provided for @importSummary.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديد {selected} · {duplicates} مكرر · {invalid} غير صالح'**
  String importSummary(int selected, int duplicates, int invalid);

  /// No description provided for @importGuestsBtn.
  ///
  /// In ar, this message translates to:
  /// **'استيراد {count} ضيف'**
  String importGuestsBtn(int count);

  /// No description provided for @importStaffBtn.
  ///
  /// In ar, this message translates to:
  /// **'استيراد {count} موظف'**
  String importStaffBtn(int count);

  /// No description provided for @duplicateBadge.
  ///
  /// In ar, this message translates to:
  /// **'مكرر'**
  String get duplicateBadge;

  /// No description provided for @missingInfoBadge.
  ///
  /// In ar, this message translates to:
  /// **'معلومات ناقصة'**
  String get missingInfoBadge;

  /// No description provided for @noContactsFound.
  ///
  /// In ar, this message translates to:
  /// **'لم يتم العثور على جهات اتصال'**
  String get noContactsFound;

  /// No description provided for @noContactsFoundDesc.
  ///
  /// In ar, this message translates to:
  /// **'جرب البحث باسم أو رقم آخر.'**
  String get noContactsFoundDesc;

  /// No description provided for @noVcfContactsFound.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد جهات اتصال في الملف'**
  String get noVcfContactsFound;

  /// No description provided for @noVcfContactsFoundDesc.
  ///
  /// In ar, this message translates to:
  /// **'ملف VCF المحدد لا يحتوي على جهات اتصال صالحة.'**
  String get noVcfContactsFoundDesc;

  /// No description provided for @importingContacts.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ استيراد جهات الاتصال...'**
  String get importingContacts;

  /// No description provided for @staffImportSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم استيراد {count} من الموظفين بنجاح'**
  String staffImportSuccess(int count);

  /// No description provided for @guestsImportSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم استيراد {count} من الضيوف بنجاح'**
  String guestsImportSuccess(int count);

  /// No description provided for @calendarView.
  ///
  /// In ar, this message translates to:
  /// **'التقويم'**
  String get calendarView;

  /// No description provided for @listView.
  ///
  /// In ar, this message translates to:
  /// **'القائمة'**
  String get listView;

  /// No description provided for @monthView.
  ///
  /// In ar, this message translates to:
  /// **'شهر'**
  String get monthView;

  /// No description provided for @dayView.
  ///
  /// In ar, this message translates to:
  /// **'يوم'**
  String get dayView;

  /// No description provided for @today.
  ///
  /// In ar, this message translates to:
  /// **'اليوم'**
  String get today;

  /// No description provided for @allVenues.
  ///
  /// In ar, this message translates to:
  /// **'جميع القاعات'**
  String get allVenues;

  /// No description provided for @noEventsOnDay.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد فعاليات في هذا اليوم'**
  String get noEventsOnDay;

  /// No description provided for @scheduleEventHere.
  ///
  /// In ar, this message translates to:
  /// **'جدولة فعالية'**
  String get scheduleEventHere;

  /// No description provided for @openDayTimeline.
  ///
  /// In ar, this message translates to:
  /// **'عرض الجدول الزمني لليوم'**
  String get openDayTimeline;

  /// No description provided for @createEventAtSlot.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء فعالية'**
  String get createEventAtSlot;

  /// No description provided for @slotConflictAlert.
  ///
  /// In ar, this message translates to:
  /// **'القاعة محجوزة بالفعل في هذا الوقت'**
  String get slotConflictAlert;

  /// No description provided for @rangeNotDownloaded.
  ///
  /// In ar, this message translates to:
  /// **'غير متصل: الفترة غير محملة'**
  String get rangeNotDownloaded;

  /// No description provided for @selectTimeSlot.
  ///
  /// In ar, this message translates to:
  /// **'اختر فترة زمنية متاحة'**
  String get selectTimeSlot;

  /// No description provided for @dragToAdjustDuration.
  ///
  /// In ar, this message translates to:
  /// **'اضغط على خيارات المدة لتعديل وقت الفترة'**
  String get dragToAdjustDuration;

  /// No description provided for @calendarOverviewTitle.
  ///
  /// In ar, this message translates to:
  /// **'جدول الفعاليات'**
  String get calendarOverviewTitle;

  /// No description provided for @viewFullCalendar.
  ///
  /// In ar, this message translates to:
  /// **'عرض التقويم'**
  String get viewFullCalendar;

  /// No description provided for @eventsCountThisMonth.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لا توجد فعاليات هذا الشهر} =1{فعالية واحدة هذا الشهر} =2{فعاليتان هذا الشهر} few{{count} فعاليات هذا الشهر} many{{count} فعالية هذا الشهر} other{{count} فعالية هذا الشهر}}'**
  String eventsCountThisMonth(int count);

  /// No description provided for @noUpcomingEventsScheduled.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد فعاليات مجدولة قريباً'**
  String get noUpcomingEventsScheduled;

  /// No description provided for @tapFabToCreateEventOnDay.
  ///
  /// In ar, this message translates to:
  /// **'استخدم زر الإضافة أدناه لإنشاء فعالية في هذا التاريخ'**
  String get tapFabToCreateEventOnDay;

  /// No description provided for @monthStatusEvents.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لا توجد فعاليات} =1{فعالية واحدة} =2{فعاليتان} few{{count} فعاليات} many{{count} فعالية} other{{count} فعالية}}'**
  String monthStatusEvents(int count);

  /// No description provided for @monthStatusUpcoming.
  ///
  /// In ar, this message translates to:
  /// **'{count} قادمة'**
  String monthStatusUpcoming(int count);

  /// No description provided for @monthStatusVenues.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لا توجد قاعات} =1{قاعة واحدة} =2{قاعتان} few{{count} قاعات} many{{count} قاعة} other{{count} قاعة}}'**
  String monthStatusVenues(int count);

  /// No description provided for @filterUnread.
  ///
  /// In ar, this message translates to:
  /// **'غير المقروءة'**
  String get filterUnread;

  /// No description provided for @notificationsTitle.
  ///
  /// In ar, this message translates to:
  /// **'الإشعارات'**
  String get notificationsTitle;

  /// No description provided for @unreadNotificationsCount.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{إشعار واحد غير مقروء} =2{إشعاران غير مقروءين} few{{count} إشعارات غير مقروءة} many{{count} إشعاراً غير مقروء} other{{count} إشعار غير مقروء}}'**
  String unreadNotificationsCount(int count);

  /// No description provided for @markAllReadAction.
  ///
  /// In ar, this message translates to:
  /// **'تحديد الكل كمقروء'**
  String get markAllReadAction;

  /// No description provided for @noUnreadNotificationsTitle.
  ///
  /// In ar, this message translates to:
  /// **'تم الاطلاع على كل شيء!'**
  String get noUnreadNotificationsTitle;

  /// No description provided for @noNotificationsTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد إشعارات حتى الآن'**
  String get noNotificationsTitle;

  /// No description provided for @noUnreadNotificationsDesc.
  ///
  /// In ar, this message translates to:
  /// **'لقد قرأت جميع إشعاراتك.'**
  String get noUnreadNotificationsDesc;

  /// No description provided for @noNotificationsDesc.
  ///
  /// In ar, this message translates to:
  /// **'عند حدوث فعاليات أو تعيين موظفين أو تأكيدات حضور، ستظهر هنا.'**
  String get noNotificationsDesc;

  /// No description provided for @dayToday.
  ///
  /// In ar, this message translates to:
  /// **'اليوم'**
  String get dayToday;

  /// No description provided for @dayYesterday.
  ///
  /// In ar, this message translates to:
  /// **'أمس'**
  String get dayYesterday;

  /// No description provided for @dayOlder.
  ///
  /// In ar, this message translates to:
  /// **'أقدم'**
  String get dayOlder;

  /// No description provided for @notificationStaffAssignedTitle.
  ///
  /// In ar, this message translates to:
  /// **'تكليف بفعالية جديدة'**
  String get notificationStaffAssignedTitle;

  /// No description provided for @notificationEventUpdatedTitle.
  ///
  /// In ar, this message translates to:
  /// **'تحديث تفاصيل الفعالية'**
  String get notificationEventUpdatedTitle;

  /// No description provided for @notificationEventCancelledTitle.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الفعالية'**
  String get notificationEventCancelledTitle;

  /// No description provided for @notificationRsvpDigestTitle.
  ///
  /// In ar, this message translates to:
  /// **'ملخص تأكيدات الحضور'**
  String get notificationRsvpDigestTitle;

  /// No description provided for @notificationStaffAssignedBody.
  ///
  /// In ar, this message translates to:
  /// **'تم تعيينك في الفعالية: {eventTitle}'**
  String notificationStaffAssignedBody(String eventTitle);

  /// No description provided for @notificationEventUpdatedBody.
  ///
  /// In ar, this message translates to:
  /// **'تم تحديث الموعد أو القاعة لفعالية: {eventTitle}'**
  String notificationEventUpdatedBody(String eventTitle);

  /// No description provided for @notificationEventCancelledWithReason.
  ///
  /// In ar, this message translates to:
  /// **'تم إلغاء فعالية {eventTitle}: {reason}'**
  String notificationEventCancelledWithReason(String eventTitle, String reason);

  /// No description provided for @notificationEventCancelledBody.
  ///
  /// In ar, this message translates to:
  /// **'تم إلغاء فعالية {eventTitle}'**
  String notificationEventCancelledBody(String eventTitle);

  /// No description provided for @notificationRsvpDigestBody.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد {confirmed}، اعتذار {declined} لفعالية {eventTitle}'**
  String notificationRsvpDigestBody(
    String eventTitle,
    int confirmed,
    int declined,
  );

  /// No description provided for @timeJustNow.
  ///
  /// In ar, this message translates to:
  /// **'الآن'**
  String get timeJustNow;

  /// No description provided for @timeMinutesAgo.
  ///
  /// In ar, this message translates to:
  /// **'منذ {minutes} د'**
  String timeMinutesAgo(int minutes);

  /// No description provided for @timeHoursAgo.
  ///
  /// In ar, this message translates to:
  /// **'منذ {hours} س'**
  String timeHoursAgo(int hours);

  /// No description provided for @timeYesterday.
  ///
  /// In ar, this message translates to:
  /// **'أمس'**
  String get timeYesterday;

  /// No description provided for @notificationPreferencesTitle.
  ///
  /// In ar, this message translates to:
  /// **'تفضيلات الإشعارات'**
  String get notificationPreferencesTitle;

  /// No description provided for @notificationPreferencesDesc.
  ///
  /// In ar, this message translates to:
  /// **'حدد أنواع الإشعارات التي ترغب في استلامها'**
  String get notificationPreferencesDesc;

  /// No description provided for @prefEventsTitle.
  ///
  /// In ar, this message translates to:
  /// **'الفعاليات والمواعيد'**
  String get prefEventsTitle;

  /// No description provided for @prefEventsDesc.
  ///
  /// In ar, this message translates to:
  /// **'التكليفات وتحديثات المواعيد والإلغاء (حرجة)'**
  String get prefEventsDesc;

  /// No description provided for @prefGateTitle.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل الحضور في البوابة'**
  String get prefGateTitle;

  /// No description provided for @prefGateDesc.
  ///
  /// In ar, this message translates to:
  /// **'تنبيهات السعة وتحذيرات العمليات'**
  String get prefGateDesc;

  /// No description provided for @prefGuestsTitle.
  ///
  /// In ar, this message translates to:
  /// **'تأكيدات حضور الضيوف'**
  String get prefGuestsTitle;

  /// No description provided for @prefGuestsDesc.
  ///
  /// In ar, this message translates to:
  /// **'ملخص دوري لتأكيدات واعتذارات الضيوف'**
  String get prefGuestsDesc;

  /// No description provided for @prefSystemTitle.
  ///
  /// In ar, this message translates to:
  /// **'تنبيهات النظام'**
  String get prefSystemTitle;

  /// No description provided for @prefSystemDesc.
  ///
  /// In ar, this message translates to:
  /// **'صيانة المنصة وتحديثات مساحة العمل'**
  String get prefSystemDesc;

  /// No description provided for @prefCannotMute.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن كتم الإشعارات الحرجة'**
  String get prefCannotMute;

  /// No description provided for @roleSupervisor.
  ///
  /// In ar, this message translates to:
  /// **'مشرف ميداني'**
  String get roleSupervisor;

  /// No description provided for @roleGateScanner.
  ///
  /// In ar, this message translates to:
  /// **'ماسح البوابة'**
  String get roleGateScanner;

  /// No description provided for @roleReception.
  ///
  /// In ar, this message translates to:
  /// **'استقبال'**
  String get roleReception;

  /// No description provided for @roleUsher.
  ///
  /// In ar, this message translates to:
  /// **'مرشد'**
  String get roleUsher;

  /// No description provided for @supervisorDescription.
  ///
  /// In ar, this message translates to:
  /// **'يمكن للمشرف إنشاء فعاليات خاصة به وإدارتها ومتابعة بوابات الدخول والمهام'**
  String get supervisorDescription;

  /// No description provided for @pendingScansWarningTitle.
  ///
  /// In ar, this message translates to:
  /// **'تنبيه: عمليات مسح معلقة'**
  String get pendingScansWarningTitle;

  /// No description provided for @pendingScansWarningDesc.
  ///
  /// In ar, this message translates to:
  /// **'يوجد {count} عمليات مسح لم تُرفع بعد. تسجيل الخروج الآن قد يؤدي لفقدان هذه البيانات.'**
  String pendingScansWarningDesc(int count);

  /// No description provided for @undoCheckIn.
  ///
  /// In ar, this message translates to:
  /// **'تراجع عن الحضور'**
  String get undoCheckIn;

  /// No description provided for @ticketAlreadyScannedTitle.
  ///
  /// In ar, this message translates to:
  /// **'التذكرة مستخدمة مسبقاً!'**
  String get ticketAlreadyScannedTitle;

  /// No description provided for @scanGateInfo.
  ///
  /// In ar, this message translates to:
  /// **'البوابة: {gate}'**
  String scanGateInfo(String gate);

  /// No description provided for @scanStaffInfo.
  ///
  /// In ar, this message translates to:
  /// **'الموظف: {staff}'**
  String scanStaffInfo(String staff);

  /// No description provided for @staffTab.
  ///
  /// In ar, this message translates to:
  /// **'فريق العمل'**
  String get staffTab;

  /// No description provided for @cantMakeIt.
  ///
  /// In ar, this message translates to:
  /// **'اعتذار عن الحضور'**
  String get cantMakeIt;

  /// No description provided for @declineBlockedLiveTitle.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن الاعتذار الآن'**
  String get declineBlockedLiveTitle;

  /// No description provided for @declineBlockedLiveBody.
  ///
  /// In ar, this message translates to:
  /// **'الفعالية جارية حالياً أو انتهت. يرجى التواصل مع منظم الفعالية مباشرة.'**
  String get declineBlockedLiveBody;

  /// No description provided for @contactOrganizer.
  ///
  /// In ar, this message translates to:
  /// **'تواصل مع المنظم'**
  String get contactOrganizer;

  /// No description provided for @readinessChecklist.
  ///
  /// In ar, this message translates to:
  /// **'قائمة الجاهزية'**
  String get readinessChecklist;

  /// No description provided for @cameraAccessReady.
  ///
  /// In ar, this message translates to:
  /// **'ماسح الكاميرا جاهز'**
  String get cameraAccessReady;

  /// No description provided for @cameraAccessPending.
  ///
  /// In ar, this message translates to:
  /// **'إذن الكاميرا مطلوب'**
  String get cameraAccessPending;

  /// No description provided for @guestDataDownloaded.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ {count} ضيف أوفلاين'**
  String guestDataDownloaded(int count);

  /// No description provided for @tablesDataLoaded.
  ///
  /// In ar, this message translates to:
  /// **'تم تحميل {count} طاولة'**
  String tablesDataLoaded(int count);

  /// No description provided for @instructionsReadToggle.
  ///
  /// In ar, this message translates to:
  /// **'اطلعت على تعليمات الوردية وفهمتها'**
  String get instructionsReadToggle;

  /// No description provided for @scanningOpensAtStart.
  ///
  /// In ar, this message translates to:
  /// **'يبدأ مسح التذاكر عند بدء الفعالية'**
  String get scanningOpensAtStart;

  /// No description provided for @supervisorEarlyScan.
  ///
  /// In ar, this message translates to:
  /// **'صلاحية المشرف: بدء المسح الآن'**
  String get supervisorEarlyScan;

  /// No description provided for @arrivalRate15m.
  ///
  /// In ar, this message translates to:
  /// **'الوصول (آخر 15 د)'**
  String get arrivalRate15m;

  /// No description provided for @recentArrivals.
  ///
  /// In ar, this message translates to:
  /// **'آخر الحضور'**
  String get recentArrivals;

  /// No description provided for @noRecentArrivals.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد حضور مسجل بعد'**
  String get noRecentArrivals;

  /// No description provided for @summaryWrapUp.
  ///
  /// In ar, this message translates to:
  /// **'ملخص اختتام الفعالية'**
  String get summaryWrapUp;

  /// No description provided for @totalArrived.
  ///
  /// In ar, this message translates to:
  /// **'إجمالي الحاضرين'**
  String get totalArrived;

  /// No description provided for @noShows.
  ///
  /// In ar, this message translates to:
  /// **'لم يحضروا'**
  String get noShows;

  /// No description provided for @scansByMe.
  ///
  /// In ar, this message translates to:
  /// **'مسوحاتي'**
  String get scansByMe;

  /// No description provided for @tasksDone.
  ///
  /// In ar, this message translates to:
  /// **'المهام المنجزة'**
  String get tasksDone;

  /// No description provided for @tabOverview.
  ///
  /// In ar, this message translates to:
  /// **'نظرة عامة'**
  String get tabOverview;

  /// No description provided for @tabGuests.
  ///
  /// In ar, this message translates to:
  /// **'الضيوف'**
  String get tabGuests;

  /// No description provided for @tabTasks.
  ///
  /// In ar, this message translates to:
  /// **'المهام'**
  String get tabTasks;

  /// No description provided for @tabTeam.
  ///
  /// In ar, this message translates to:
  /// **'فريق العمل'**
  String get tabTeam;

  /// No description provided for @guestFilterAll.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get guestFilterAll;

  /// No description provided for @guestFilterArrived.
  ///
  /// In ar, this message translates to:
  /// **'حضروا'**
  String get guestFilterArrived;

  /// No description provided for @guestFilterNotArrived.
  ///
  /// In ar, this message translates to:
  /// **'لم يحضروا'**
  String get guestFilterNotArrived;

  /// No description provided for @guestFilterConfirmed.
  ///
  /// In ar, this message translates to:
  /// **'مؤكد'**
  String get guestFilterConfirmed;

  /// No description provided for @myGate.
  ///
  /// In ar, this message translates to:
  /// **'بوابتي'**
  String get myGate;

  /// No description provided for @noAssignedTasks.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد مهام مسندة لهذه الفعالية'**
  String get noAssignedTasks;

  /// No description provided for @accessModePassName.
  ///
  /// In ar, this message translates to:
  /// **'بطاقة دخول مشتركة'**
  String get accessModePassName;

  /// No description provided for @accessModeInvitesName.
  ///
  /// In ar, this message translates to:
  /// **'دعوات شخصية'**
  String get accessModeInvitesName;

  /// No description provided for @passEntrySheetTitle.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل دخول عبر باركود الفعالية'**
  String get passEntrySheetTitle;

  /// No description provided for @passEnteredProgress.
  ///
  /// In ar, this message translates to:
  /// **'{entered} / {quota} دخلوا'**
  String passEnteredProgress(int entered, int quota);

  /// No description provided for @passEnteredCount.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{0 دخول} =1{شخص واحد دخل} =2{شخصان دخلا} few{{count} أشخاص دخلوا} many{{count} شخصاً دخلوا} other{{count} شخص دخل}}'**
  String passEnteredCount(int count);

  /// No description provided for @passQuotaAlertTitle.
  ///
  /// In ar, this message translates to:
  /// **'تنبيه: تم بلوغ الحد الاستيعابي'**
  String get passQuotaAlertTitle;

  /// No description provided for @passQuotaAlertBody.
  ///
  /// In ar, this message translates to:
  /// **'العدد الحالي {entered} وصل أو تجاوز الحد ({quota}). يمكنك المتابعة بعد التأكيد.'**
  String passQuotaAlertBody(int entered, int quota);

  /// No description provided for @passRevokedTitle.
  ///
  /// In ar, this message translates to:
  /// **'تم إلغاء هذا الباركود'**
  String get passRevokedTitle;

  /// No description provided for @passRevokedBody.
  ///
  /// In ar, this message translates to:
  /// **'لا يمكن استخدام هذا الباركود للدخول بعد الآن.'**
  String get passRevokedBody;

  /// No description provided for @passReplacedTitle.
  ///
  /// In ar, this message translates to:
  /// **'تم استبدال هذا الباركود'**
  String get passReplacedTitle;

  /// No description provided for @passReplacedBody.
  ///
  /// In ar, this message translates to:
  /// **'يرجى استخدام أحدث نسخة من باركود الفعالية.'**
  String get passReplacedBody;

  /// No description provided for @passOutsideWindowWarning.
  ///
  /// In ar, this message translates to:
  /// **'تنبيه: الوقت الحالي خارج نافذة الصلاحية المعتادة للفعالية.'**
  String get passOutsideWindowWarning;

  /// No description provided for @partySizeLabel.
  ///
  /// In ar, this message translates to:
  /// **'عدد الأشخاص'**
  String get partySizeLabel;

  /// No description provided for @walkInsBtn.
  ///
  /// In ar, this message translates to:
  /// **'دخول يدوي'**
  String get walkInsBtn;

  /// No description provided for @selectPassTitle.
  ///
  /// In ar, this message translates to:
  /// **'اختر باركود الفعالية'**
  String get selectPassTitle;

  /// No description provided for @noActivePassesAvailable.
  ///
  /// In ar, this message translates to:
  /// **'لا توجد بطاقات دخول فعالة لهذه الفعالية'**
  String get noActivePassesAvailable;

  /// No description provided for @confirmEntryBtn.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الدخول'**
  String get confirmEntryBtn;

  /// No description provided for @confirmOverQuotaBtn.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الدخول رغم تجاوز الحد'**
  String get confirmOverQuotaBtn;

  /// No description provided for @passEntrySuccessMsg.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =1{تم تسجيل دخول شخص واحد} =2{تم تسجيل دخول شخصين} few{تم تسجيل دخول {count} أشخاص} many{تم تسجيل دخول {count} شخصاً} other{تم تسجيل دخول {count} شخص}}'**
  String passEntrySuccessMsg(int count);

  /// No description provided for @passWrongEventError.
  ///
  /// In ar, this message translates to:
  /// **'هذا الباركود لا يتبع هذه الفعالية'**
  String get passWrongEventError;

  /// No description provided for @passNotFoundError.
  ///
  /// In ar, this message translates to:
  /// **'لم يتم العثور على باركود الفعالية'**
  String get passNotFoundError;

  /// No description provided for @passDefaultLabel.
  ///
  /// In ar, this message translates to:
  /// **'الباركود العام'**
  String get passDefaultLabel;

  /// No description provided for @actionDesignInvitation.
  ///
  /// In ar, this message translates to:
  /// **'تصميم بطاقة الدعوة'**
  String get actionDesignInvitation;

  /// No description provided for @accessModeSectionTitle.
  ///
  /// In ar, this message translates to:
  /// **'كيف ستدعو ضيوفك؟'**
  String get accessModeSectionTitle;

  /// No description provided for @accessModePassSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'بطاقة بباركود واحد للفعالية تسلّمها للمضيف ليرسلها لضيوفه بنفسه، بدون قائمة أسماء ولا طاولات.'**
  String get accessModePassSubtitle;

  /// No description provided for @accessModePassBestFor.
  ///
  /// In ar, this message translates to:
  /// **'مناسب للأفراح والمناسبات العائلية'**
  String get accessModePassBestFor;

  /// No description provided for @accessModeInvitesSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'تضيف قائمة المدعوين ونرسل لكل ضيف بطاقة وباركود خاصاً عبر واتساب، مع تتبّع الحضور وتوزيع الطاولات.'**
  String get accessModeInvitesSubtitle;

  /// No description provided for @accessModeInvitesBestFor.
  ///
  /// In ar, this message translates to:
  /// **'مناسب للمؤتمرات والفعاليات الرسمية وحفلات الشركات'**
  String get accessModeInvitesBestFor;

  /// No description provided for @switchModeWithGuestsTitle.
  ///
  /// In ar, this message translates to:
  /// **'التبديل إلى بطاقة دخول مشتركة؟'**
  String get switchModeWithGuestsTitle;

  /// No description provided for @switchModeWithGuestsBody.
  ///
  /// In ar, this message translates to:
  /// **'ستُخفى قائمة الضيوف والطاولات دون حذفها، وتعود كما هي عند الرجوع إلى «دعوات شخصية».'**
  String get switchModeWithGuestsBody;

  /// No description provided for @switchModeConfirmBtn.
  ///
  /// In ar, this message translates to:
  /// **'تبديل الطريقة'**
  String get switchModeConfirmBtn;

  /// No description provided for @wizardStepHostPassTitle.
  ///
  /// In ar, this message translates to:
  /// **'المضيف والباركود'**
  String get wizardStepHostPassTitle;

  /// No description provided for @wizardStepHostPassSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'أضف جهات اتصال المضيفين واضبط الحد الاستيعابي وتصميم البطاقة.'**
  String get wizardStepHostPassSubtitle;

  /// No description provided for @hostsSectionTitle.
  ///
  /// In ar, this message translates to:
  /// **'المضيفون (أصحاب الدعوة)'**
  String get hostsSectionTitle;

  /// No description provided for @addHostBtn.
  ///
  /// In ar, this message translates to:
  /// **'إضافة مضيف'**
  String get addHostBtn;

  /// No description provided for @pickHostFromContactsBtn.
  ///
  /// In ar, this message translates to:
  /// **'اختيار من جهات الاتصال'**
  String get pickHostFromContactsBtn;

  /// No description provided for @hostNameLabel.
  ///
  /// In ar, this message translates to:
  /// **'اسم المضيف'**
  String get hostNameLabel;

  /// No description provided for @hostNotesLabel.
  ///
  /// In ar, this message translates to:
  /// **'ملاحظات (اختياري)'**
  String get hostNotesLabel;

  /// No description provided for @passQuotaLabel.
  ///
  /// In ar, this message translates to:
  /// **'الحد الاستيعابي للباركود'**
  String get passQuotaLabel;

  /// No description provided for @passQuotaUnlimitedHint.
  ///
  /// In ar, this message translates to:
  /// **'اتركه فارغاً بدون حد أقصى'**
  String get passQuotaUnlimitedHint;

  /// No description provided for @passQuotaAboveCapacityWarning.
  ///
  /// In ar, this message translates to:
  /// **'تنبيه: الحد الاستيعابي ({quota}) يتجاوز سعة القاعة ({capacity})'**
  String passQuotaAboveCapacityWarning(int quota, int capacity);

  /// No description provided for @advancedPassSettingsTitle.
  ///
  /// In ar, this message translates to:
  /// **'إعدادات متقدمة للباركود'**
  String get advancedPassSettingsTitle;

  /// No description provided for @validityWindowLabel.
  ///
  /// In ar, this message translates to:
  /// **'فترة صلاحية المسح'**
  String get validityWindowLabel;

  /// No description provided for @validFromLabel.
  ///
  /// In ar, this message translates to:
  /// **'يبدأ من'**
  String get validFromLabel;

  /// No description provided for @validUntilLabel.
  ///
  /// In ar, this message translates to:
  /// **'ينتهي في'**
  String get validUntilLabel;

  /// No description provided for @separatePassPerHostLabel.
  ///
  /// In ar, this message translates to:
  /// **'إصدار باركود مستقل لكل مضيف'**
  String get separatePassPerHostLabel;

  /// No description provided for @separatePassPerHostDesc.
  ///
  /// In ar, this message translates to:
  /// **'يتتبع عدد الداخلين من جهة كل مضيف على حدة'**
  String get separatePassPerHostDesc;

  /// No description provided for @designInvitationCardTitle.
  ///
  /// In ar, this message translates to:
  /// **'تصميم بطاقة الدعوة'**
  String get designInvitationCardTitle;

  /// No description provided for @designInvitationCardConfigured.
  ///
  /// In ar, this message translates to:
  /// **'تم اختيار القالب: {template}'**
  String designInvitationCardConfigured(String template);

  /// No description provided for @designInvitationCardUnconfigured.
  ///
  /// In ar, this message translates to:
  /// **'اختر القالب والألوان ونص الرسالة الآن أو لاحقاً'**
  String get designInvitationCardUnconfigured;

  /// No description provided for @noHostAddedWarning.
  ///
  /// In ar, this message translates to:
  /// **'لم تقم بإضافة أي مضيف لإرسال بطاقة الدعوة إليه لاحقاً.'**
  String get noHostAddedWarning;

  /// No description provided for @sendCardToHostBtn.
  ///
  /// In ar, this message translates to:
  /// **'إرسال البطاقة للمضيف'**
  String get sendCardToHostBtn;

  /// No description provided for @openPassTabBtn.
  ///
  /// In ar, this message translates to:
  /// **'عرض الباركود'**
  String get openPassTabBtn;

  /// No description provided for @personalInvitesSendingComingNext.
  ///
  /// In ar, this message translates to:
  /// **'إرسال الدعوات المباشر عبر واتساب قادم في التحديث القادم'**
  String get personalInvitesSendingComingNext;

  /// No description provided for @invitationDesignerTitle.
  ///
  /// In ar, this message translates to:
  /// **'مصمم بطاقة الدعوة'**
  String get invitationDesignerTitle;

  /// No description provided for @designerTabDesign.
  ///
  /// In ar, this message translates to:
  /// **'التصميم والحقول'**
  String get designerTabDesign;

  /// No description provided for @designerTabMessage.
  ///
  /// In ar, this message translates to:
  /// **'رسالة الدعوة'**
  String get designerTabMessage;

  /// No description provided for @categoryLabel.
  ///
  /// In ar, this message translates to:
  /// **'التصنيف'**
  String get categoryLabel;

  /// No description provided for @templateGalleryLabel.
  ///
  /// In ar, this message translates to:
  /// **'القوالب الجاهزة'**
  String get templateGalleryLabel;

  /// No description provided for @paletteLabel.
  ///
  /// In ar, this message translates to:
  /// **'لوحة الألوان'**
  String get paletteLabel;

  /// No description provided for @fieldsSectionLabel.
  ///
  /// In ar, this message translates to:
  /// **'بيانات البطاقة'**
  String get fieldsSectionLabel;

  /// No description provided for @sampleGuestPreviewLabel.
  ///
  /// In ar, this message translates to:
  /// **'معاينة باسم ضيف افتراضي'**
  String get sampleGuestPreviewLabel;

  /// No description provided for @previewThrottleWarning.
  ///
  /// In ar, this message translates to:
  /// **'تم تجاوز حد المعاينة السريعة، يرجى الانتظار بضع ثوانٍ...'**
  String get previewThrottleWarning;

  /// No description provided for @messageLanguageLabel.
  ///
  /// In ar, this message translates to:
  /// **'لغة الرسالة'**
  String get messageLanguageLabel;

  /// No description provided for @insertPlaceholderLabel.
  ///
  /// In ar, this message translates to:
  /// **'إدراج متغير'**
  String get insertPlaceholderLabel;

  /// No description provided for @liveMessagePreviewLabel.
  ///
  /// In ar, this message translates to:
  /// **'معاينة الرسالة النهائية'**
  String get liveMessagePreviewLabel;

  /// No description provided for @saveInvitationDesignBtn.
  ///
  /// In ar, this message translates to:
  /// **'حفظ التصميم'**
  String get saveInvitationDesignBtn;

  /// No description provided for @cardAlreadySentTitle.
  ///
  /// In ar, this message translates to:
  /// **'تم إرسال البطاقة مسبقاً'**
  String get cardAlreadySentTitle;

  /// No description provided for @cardAlreadySentBody.
  ///
  /// In ar, this message translates to:
  /// **'تم إرسال بطاقة الدعوة سابقاً. هل تريد تحديث التصميم والاحتفاظ بالتعديلات الجديدة؟'**
  String get cardAlreadySentBody;

  /// No description provided for @didYouSendCardTitle.
  ///
  /// In ar, this message translates to:
  /// **'هل تم إرسال البطاقة؟'**
  String get didYouSendCardTitle;

  /// No description provided for @didYouSendCardBody.
  ///
  /// In ar, this message translates to:
  /// **'هل قمت بإرسال بطاقة الدعوة إلى المضيف لتأكيد الإرسال وتحديث حالة الفعالية؟'**
  String get didYouSendCardBody;

  /// No description provided for @markAsSentBtn.
  ///
  /// In ar, this message translates to:
  /// **'نعم، تم الإرسال'**
  String get markAsSentBtn;

  /// No description provided for @notSentYetBtn.
  ///
  /// In ar, this message translates to:
  /// **'ليس بعد'**
  String get notSentYetBtn;

  /// No description provided for @passMarkedSentSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم تأكيد إرسال بطاقة الدعوة'**
  String get passMarkedSentSuccess;

  /// No description provided for @tabPass.
  ///
  /// In ar, this message translates to:
  /// **'الباركود'**
  String get tabPass;

  /// No description provided for @invitationQuickAction.
  ///
  /// In ar, this message translates to:
  /// **'الدعوة'**
  String get invitationQuickAction;

  /// No description provided for @editQuotaTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعديل الحد الاستيعابي'**
  String get editQuotaTitle;

  /// No description provided for @editValidityTitle.
  ///
  /// In ar, this message translates to:
  /// **'تعديل فترة الصلاحية'**
  String get editValidityTitle;

  /// No description provided for @rotatePassTitle.
  ///
  /// In ar, this message translates to:
  /// **'تجديد رمز الباركود؟'**
  String get rotatePassTitle;

  /// No description provided for @rotatePassBody.
  ///
  /// In ar, this message translates to:
  /// **'سيتم إيقاف رمز الباركود القديم فوراً وإصدار رمز جديد. سيظهر تنبيه إذا مسح أحد الرمز القديم.'**
  String get rotatePassBody;

  /// No description provided for @rotatePassBtn.
  ///
  /// In ar, this message translates to:
  /// **'تجديد الباركود'**
  String get rotatePassBtn;

  /// No description provided for @revokePassTitle.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الباركود نهائياً؟'**
  String get revokePassTitle;

  /// No description provided for @revokePassBody.
  ///
  /// In ar, this message translates to:
  /// **'لن يتمكن أي ضيف من الدخول باستخدام هذا الباركود بعد الإلغاء.'**
  String get revokePassBody;

  /// No description provided for @revokePassBtn.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الباركود'**
  String get revokePassBtn;

  /// No description provided for @entryStatsTitle.
  ///
  /// In ar, this message translates to:
  /// **'إحصائيات الدخول المباشرة'**
  String get entryStatsTitle;

  /// No description provided for @last15MinRateLabel.
  ///
  /// In ar, this message translates to:
  /// **'آخر 15 دقيقة'**
  String get last15MinRateLabel;

  /// No description provided for @hourlyTimelineLabel.
  ///
  /// In ar, this message translates to:
  /// **'توزيع الدخول بالساعة'**
  String get hourlyTimelineLabel;

  /// No description provided for @passActiveLabel.
  ///
  /// In ar, this message translates to:
  /// **'نشط'**
  String get passActiveLabel;

  /// No description provided for @passRevokedBadge.
  ///
  /// In ar, this message translates to:
  /// **'ملغى'**
  String get passRevokedBadge;

  /// No description provided for @passSentBadge.
  ///
  /// In ar, this message translates to:
  /// **'تم الإرسال'**
  String get passSentBadge;

  /// No description provided for @perPassBreakdownTitle.
  ///
  /// In ar, this message translates to:
  /// **'تفصيل الدخول حسب الباركود'**
  String get perPassBreakdownTitle;

  /// No description provided for @setupChecklistTitle.
  ///
  /// In ar, this message translates to:
  /// **'خطوات جاهزية الفعالية'**
  String get setupChecklistTitle;

  /// No description provided for @checklistCreateEvent.
  ///
  /// In ar, this message translates to:
  /// **'إنشاء الفعالية'**
  String get checklistCreateEvent;

  /// No description provided for @checklistAddHost.
  ///
  /// In ar, this message translates to:
  /// **'إضافة مضيف'**
  String get checklistAddHost;

  /// No description provided for @checklistDesignInvitation.
  ///
  /// In ar, this message translates to:
  /// **'تصميم بطاقة الدعوة'**
  String get checklistDesignInvitation;

  /// No description provided for @checklistSendCard.
  ///
  /// In ar, this message translates to:
  /// **'إرسال البطاقة'**
  String get checklistSendCard;

  /// No description provided for @placeholderEventTitle.
  ///
  /// In ar, this message translates to:
  /// **'اسم الفعالية'**
  String get placeholderEventTitle;

  /// No description provided for @placeholderGuestName.
  ///
  /// In ar, this message translates to:
  /// **'اسم الضيف'**
  String get placeholderGuestName;

  /// No description provided for @placeholderDate.
  ///
  /// In ar, this message translates to:
  /// **'التاريخ'**
  String get placeholderDate;

  /// No description provided for @placeholderTime.
  ///
  /// In ar, this message translates to:
  /// **'الوقت'**
  String get placeholderTime;

  /// No description provided for @placeholderVenueName.
  ///
  /// In ar, this message translates to:
  /// **'القاعة'**
  String get placeholderVenueName;

  /// No description provided for @placeholderAddress.
  ///
  /// In ar, this message translates to:
  /// **'العنوان'**
  String get placeholderAddress;

  /// No description provided for @placeholderLocationLink.
  ///
  /// In ar, this message translates to:
  /// **'رابط الخريطة'**
  String get placeholderLocationLink;

  /// No description provided for @placeholderHostNames.
  ///
  /// In ar, this message translates to:
  /// **'أسماء المضيفين'**
  String get placeholderHostNames;

  /// No description provided for @passRotatedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم تجديد الباركود وإيقاف الرمز السابق'**
  String get passRotatedSuccess;

  /// No description provided for @passRevokedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم إلغاء الباركود نهائياً'**
  String get passRevokedSuccess;

  /// No description provided for @fieldRequiredError.
  ///
  /// In ar, this message translates to:
  /// **'هذا الحقل مطلوب'**
  String get fieldRequiredError;

  /// No description provided for @offlineModeTitle.
  ///
  /// In ar, this message translates to:
  /// **'أنت غير متصل بالإنترنت'**
  String get offlineModeTitle;

  /// No description provided for @offlineModeSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'يرجى الاتصال بالإنترنت لمعاينة وحفظ تصميم بطاقة الدعوة.'**
  String get offlineModeSubtitle;

  /// No description provided for @venueLocationMissingError.
  ///
  /// In ar, this message translates to:
  /// **'لم يتم تحديد موقع القاعة على الخريطة بعد — لن يتم تضمين رابط الخريطة.'**
  String get venueLocationMissingError;

  /// No description provided for @yesLabel.
  ///
  /// In ar, this message translates to:
  /// **'نعم'**
  String get yesLabel;

  /// No description provided for @sendInvitationsBtn.
  ///
  /// In ar, this message translates to:
  /// **'إرسال الدعوات'**
  String get sendInvitationsBtn;

  /// No description provided for @sendInvitationsTitle.
  ///
  /// In ar, this message translates to:
  /// **'إرسال دعوات واتساب'**
  String get sendInvitationsTitle;

  /// No description provided for @sendInvitationsSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'جدولة قوالب الدعوات المخصصة للضيوف عبر قائمة الانتظار.'**
  String get sendInvitationsSubtitle;

  /// No description provided for @sendFilterUnsent.
  ///
  /// In ar, this message translates to:
  /// **'غير المرسلة'**
  String get sendFilterUnsent;

  /// No description provided for @sendFilterFailed.
  ///
  /// In ar, this message translates to:
  /// **'الفاشلة'**
  String get sendFilterFailed;

  /// No description provided for @sendFilterAll.
  ///
  /// In ar, this message translates to:
  /// **'الكل'**
  String get sendFilterAll;

  /// No description provided for @sendInvitationsQueuedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لم يتم جدولة أي دعوة} =1{تمت جدولة دعوة واحدة} =2{تمت جدولة دعوتين} few{تمت جدولة {count} دعوات} many{تمت جدولة {count} دعوة} other{تمت جدولة {count} دعوة}}'**
  String sendInvitationsQueuedSuccess(int count);

  /// No description provided for @whatsappSandboxNotice.
  ///
  /// In ar, this message translates to:
  /// **'وضع التجربة (Placeholder) مفعل — تتم محاكاة الإرسال بأمان حتى ربط WAAPI أو WhatsApp Cloud API.'**
  String get whatsappSandboxNotice;

  /// No description provided for @waStatusNotSent.
  ///
  /// In ar, this message translates to:
  /// **'لم تُرسل'**
  String get waStatusNotSent;

  /// No description provided for @waStatusQueued.
  ///
  /// In ar, this message translates to:
  /// **'قيد الإرسال'**
  String get waStatusQueued;

  /// No description provided for @waStatusSent.
  ///
  /// In ar, this message translates to:
  /// **'تم الإرسال'**
  String get waStatusSent;

  /// No description provided for @waStatusDelivered.
  ///
  /// In ar, this message translates to:
  /// **'تم التوصيل'**
  String get waStatusDelivered;

  /// No description provided for @waStatusFailed.
  ///
  /// In ar, this message translates to:
  /// **'فشل الإرسال'**
  String get waStatusFailed;

  /// No description provided for @resendInvitationBtn.
  ///
  /// In ar, this message translates to:
  /// **'إعادة إرسال الدعوة'**
  String get resendInvitationBtn;

  /// No description provided for @sandboxTestingTitle.
  ///
  /// In ar, this message translates to:
  /// **'محاكاة رد واتساب (للتجربة)'**
  String get sandboxTestingTitle;

  /// No description provided for @simulateAcceptBtn.
  ///
  /// In ar, this message translates to:
  /// **'محاكاة القبول'**
  String get simulateAcceptBtn;

  /// No description provided for @simulateDeclineBtn.
  ///
  /// In ar, this message translates to:
  /// **'محاكاة الاعتذار'**
  String get simulateDeclineBtn;

  /// No description provided for @simulateDeliveredBtn.
  ///
  /// In ar, this message translates to:
  /// **'محاكاة التوصيل'**
  String get simulateDeliveredBtn;

  /// No description provided for @whatsappDeliveryStatsTitle.
  ///
  /// In ar, this message translates to:
  /// **'حالة إرسال الدعوات'**
  String get whatsappDeliveryStatsTitle;

  /// No description provided for @personalInvitesDispatchReady.
  ///
  /// In ar, this message translates to:
  /// **'صمم بطاقة الدعوة وجدول الإرسال عبر واتساب (جاهز للربط مع WAAPI)'**
  String get personalInvitesDispatchReady;

  /// No description provided for @tabInvitations.
  ///
  /// In ar, this message translates to:
  /// **'الدعوات'**
  String get tabInvitations;

  /// No description provided for @waStatusRead.
  ///
  /// In ar, this message translates to:
  /// **'مقروءة'**
  String get waStatusRead;

  /// No description provided for @rsvpAcceptedLabel.
  ///
  /// In ar, this message translates to:
  /// **'موافق'**
  String get rsvpAcceptedLabel;

  /// No description provided for @rsvpDeclinedLabel.
  ///
  /// In ar, this message translates to:
  /// **'معتذر'**
  String get rsvpDeclinedLabel;

  /// No description provided for @rsvpNoReplyLabel.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار الرد'**
  String get rsvpNoReplyLabel;

  /// No description provided for @sendFilterNoReply.
  ///
  /// In ar, this message translates to:
  /// **'بانتظار الرد'**
  String get sendFilterNoReply;

  /// No description provided for @sendFilterSelected.
  ///
  /// In ar, this message translates to:
  /// **'المحددون ({count})'**
  String sendFilterSelected(int count);

  /// No description provided for @readinessChecklistTitle.
  ///
  /// In ar, this message translates to:
  /// **'جاهزية الإرسال'**
  String get readinessChecklistTitle;

  /// No description provided for @estimatedCompletionLabel.
  ///
  /// In ar, this message translates to:
  /// **'الوقت المتوقع: ~{duration}'**
  String estimatedCompletionLabel(String duration);

  /// No description provided for @sampleGuestCardPreviewTitle.
  ///
  /// In ar, this message translates to:
  /// **'معاينة بطاقة الدعوة (عينة)'**
  String get sampleGuestCardPreviewTitle;

  /// No description provided for @sendConsentLabel.
  ///
  /// In ar, this message translates to:
  /// **'أؤكد أن الضيوف وافقوا على استلام دعوات واتساب لهذه الفعالية.'**
  String get sendConsentLabel;

  /// No description provided for @sendConsentRequiredError.
  ///
  /// In ar, this message translates to:
  /// **'يرجى تأكيد موافقة الضيوف قبل الإرسال أو الجدولة.'**
  String get sendConsentRequiredError;

  /// No description provided for @sendNowBtn.
  ///
  /// In ar, this message translates to:
  /// **'إرسال الآن'**
  String get sendNowBtn;

  /// No description provided for @scheduleSendBtn.
  ///
  /// In ar, this message translates to:
  /// **'جدولة'**
  String get scheduleSendBtn;

  /// No description provided for @saveDraftCampaignBtn.
  ///
  /// In ar, this message translates to:
  /// **'حفظ لوقت لاحق'**
  String get saveDraftCampaignBtn;

  /// No description provided for @campaignScheduledSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تمت جدولة الحملة بنجاح'**
  String get campaignScheduledSuccess;

  /// No description provided for @campaignDraftSavedSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم حفظ الحملة كمسودة'**
  String get campaignDraftSavedSuccess;

  /// No description provided for @openSendInvitationsBtn.
  ///
  /// In ar, this message translates to:
  /// **'فتح مركز الدعوات'**
  String get openSendInvitationsBtn;

  /// No description provided for @activeCampaignLabel.
  ///
  /// In ar, this message translates to:
  /// **'الحملة'**
  String get activeCampaignLabel;

  /// No description provided for @campaignStatusSending.
  ///
  /// In ar, this message translates to:
  /// **'جارٍ الإرسال'**
  String get campaignStatusSending;

  /// No description provided for @campaignStatusPaused.
  ///
  /// In ar, this message translates to:
  /// **'متوقفة مؤقتاً'**
  String get campaignStatusPaused;

  /// No description provided for @campaignStatusScheduled.
  ///
  /// In ar, this message translates to:
  /// **'مجدولة'**
  String get campaignStatusScheduled;

  /// No description provided for @campaignStatusDraft.
  ///
  /// In ar, this message translates to:
  /// **'مسودة'**
  String get campaignStatusDraft;

  /// No description provided for @campaignStatusCompleted.
  ///
  /// In ar, this message translates to:
  /// **'مكتملة'**
  String get campaignStatusCompleted;

  /// No description provided for @campaignStatusCancelled.
  ///
  /// In ar, this message translates to:
  /// **'ملغاة'**
  String get campaignStatusCancelled;

  /// No description provided for @campaignStatusFailed.
  ///
  /// In ar, this message translates to:
  /// **'فشلت'**
  String get campaignStatusFailed;

  /// No description provided for @pauseCampaignBtn.
  ///
  /// In ar, this message translates to:
  /// **'إيقاف مؤقت'**
  String get pauseCampaignBtn;

  /// No description provided for @resumeCampaignBtn.
  ///
  /// In ar, this message translates to:
  /// **'استئناف'**
  String get resumeCampaignBtn;

  /// No description provided for @cancelCampaignBtn.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء'**
  String get cancelCampaignBtn;

  /// No description provided for @cancelCampaignConfirmBody.
  ///
  /// In ar, this message translates to:
  /// **'سيتم إلغاء الدعوات المعلقة في قائمة الانتظار وإعادتها إلى لم تُرسل.'**
  String get cancelCampaignConfirmBody;

  /// No description provided for @retryFailedBulkBtn.
  ///
  /// In ar, this message translates to:
  /// **'إعادة الفاشلة ({count})'**
  String retryFailedBulkBtn(int count);

  /// No description provided for @resendNoReplyBulkBtn.
  ///
  /// In ar, this message translates to:
  /// **'تذكير من لم يرد ({count})'**
  String resendNoReplyBulkBtn(int count);

  /// No description provided for @shareManuallyBtn.
  ///
  /// In ar, this message translates to:
  /// **'مشاركة يدوية'**
  String get shareManuallyBtn;

  /// No description provided for @viewGuestCardBtn.
  ///
  /// In ar, this message translates to:
  /// **'عرض البطاقة'**
  String get viewGuestCardBtn;

  /// No description provided for @guestCardTitle.
  ///
  /// In ar, this message translates to:
  /// **'بطاقة {name}'**
  String guestCardTitle(String name);

  /// No description provided for @invitationsCenterEmpty.
  ///
  /// In ar, this message translates to:
  /// **'لا يوجد ضيوف مطابقون لهذا التصنيف.'**
  String get invitationsCenterEmpty;

  /// No description provided for @launchCampaignBtn.
  ///
  /// In ar, this message translates to:
  /// **'تجهيز وإرسال'**
  String get launchCampaignBtn;

  /// No description provided for @declinedGuestAlertTitle.
  ///
  /// In ar, this message translates to:
  /// **'الضيف اعتذر عن الحضور'**
  String get declinedGuestAlertTitle;

  /// No description provided for @declinedGuestAlertBody.
  ///
  /// In ar, this message translates to:
  /// **'سبق أن اعتذر {name} عن هذه الدعوة. هل تؤكد دخوله؟'**
  String declinedGuestAlertBody(String name);

  /// No description provided for @confirmDeclinedEntryBtn.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الدخول'**
  String get confirmDeclinedEntryBtn;

  /// No description provided for @tableBadgeLabel.
  ///
  /// In ar, this message translates to:
  /// **'طاولة {table}'**
  String tableBadgeLabel(String table);

  /// No description provided for @statSent.
  ///
  /// In ar, this message translates to:
  /// **'مُرسلة'**
  String get statSent;

  /// No description provided for @checklistAddGuests.
  ///
  /// In ar, this message translates to:
  /// **'إضافة الضيوف'**
  String get checklistAddGuests;

  /// No description provided for @checklistAssignSeating.
  ///
  /// In ar, this message translates to:
  /// **'توزيع الطاولات'**
  String get checklistAssignSeating;

  /// No description provided for @checklistSendInvites.
  ///
  /// In ar, this message translates to:
  /// **'إرسال الدعوات'**
  String get checklistSendInvites;

  /// No description provided for @deliveryTimelineTitle.
  ///
  /// In ar, this message translates to:
  /// **'سجل توصيل واتساب'**
  String get deliveryTimelineTitle;

  /// No description provided for @deliveredAtLabel.
  ///
  /// In ar, this message translates to:
  /// **'تم التوصيل'**
  String get deliveredAtLabel;

  /// No description provided for @readAtLabel.
  ///
  /// In ar, this message translates to:
  /// **'تمت القراءة'**
  String get readAtLabel;

  /// No description provided for @failedAtLabel.
  ///
  /// In ar, this message translates to:
  /// **'فشل الإرسال'**
  String get failedAtLabel;

  /// No description provided for @rsvpSourceLabel.
  ///
  /// In ar, this message translates to:
  /// **'مصدر الرد'**
  String get rsvpSourceLabel;

  /// No description provided for @rsvpSourceWhatsapp.
  ///
  /// In ar, this message translates to:
  /// **'واتساب'**
  String get rsvpSourceWhatsapp;

  /// No description provided for @rsvpSourceManual.
  ///
  /// In ar, this message translates to:
  /// **'يدوي'**
  String get rsvpSourceManual;

  /// No description provided for @rsvpSourcePublicLink.
  ///
  /// In ar, this message translates to:
  /// **'رابط الدعوة'**
  String get rsvpSourcePublicLink;

  /// No description provided for @doNotMessageLabel.
  ///
  /// In ar, this message translates to:
  /// **'إيقاف رسائل واتساب'**
  String get doNotMessageLabel;

  /// No description provided for @doNotMessageSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'استبعاد هذا الضيف من جميع الدعوات والتذكيرات عبر واتساب'**
  String get doNotMessageSubtitle;

  /// No description provided for @optedOutBadge.
  ///
  /// In ar, this message translates to:
  /// **'متوقف'**
  String get optedOutBadge;

  /// No description provided for @campaignKindInitial.
  ///
  /// In ar, this message translates to:
  /// **'دعوة أولى'**
  String get campaignKindInitial;

  /// No description provided for @campaignKindNoReply.
  ///
  /// In ar, this message translates to:
  /// **'تذكير عدم الرد'**
  String get campaignKindNoReply;

  /// No description provided for @campaignKindDayBefore.
  ///
  /// In ar, this message translates to:
  /// **'تذكير قبل الموعد'**
  String get campaignKindDayBefore;

  /// No description provided for @quietHoursNotice.
  ///
  /// In ar, this message translates to:
  /// **'خارج وقت الإرسال ({window}). سيتم جدولة الإرسال لصباح اليوم التالي تلقائياً.'**
  String quietHoursNotice(String window);

  /// No description provided for @dailyCapNotice.
  ///
  /// In ar, this message translates to:
  /// **'الحصة اليومية: متبقي {remaining} من {cap} اليوم. يتم تأجيل الزيادة تلقائياً للغد.'**
  String dailyCapNotice(int remaining, int cap);

  /// No description provided for @optedOutExcludedNote.
  ///
  /// In ar, this message translates to:
  /// **'تم استبعاد {count} ضيف متوقف عن الاستلام تلقائياً.'**
  String optedOutExcludedNote(int count);

  /// No description provided for @estimatedCostLabel.
  ///
  /// In ar, this message translates to:
  /// **'التكلفة التقديرية للإرسال: {cost}'**
  String estimatedCostLabel(String cost);

  /// No description provided for @wizardVenueDefaultPreviousBadge.
  ///
  /// In ar, this message translates to:
  /// **'من اختيارك السابق'**
  String get wizardVenueDefaultPreviousBadge;

  /// No description provided for @staffImportBatchLimitError.
  ///
  /// In ar, this message translates to:
  /// **'يمكنك استيراد ما يصل إلى {maxCount} حساب موظف في الدفعة الواحدة.'**
  String staffImportBatchLimitError(int maxCount);

  /// No description provided for @sendPassToRecipientWhatsAppBtn.
  ///
  /// In ar, this message translates to:
  /// **'إرسال عبر واتساب لضيف أو مضيف'**
  String get sendPassToRecipientWhatsAppBtn;

  /// No description provided for @sendViaWhatsAppToHostBtn.
  ///
  /// In ar, this message translates to:
  /// **'إرسال واتساب إلى {hostName}'**
  String sendViaWhatsAppToHostBtn(String hostName);

  /// No description provided for @pickWhatsAppRecipientTitle.
  ///
  /// In ar, this message translates to:
  /// **'إرسال عبر واتساب'**
  String get pickWhatsAppRecipientTitle;

  /// No description provided for @pickWhatsAppRecipientSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'اختر مضيفاً أو ضيفاً أو أدخل رقماً'**
  String get pickWhatsAppRecipientSubtitle;

  /// No description provided for @whatsappDirectTextNotice.
  ///
  /// In ar, this message translates to:
  /// **'يفتح محادثة واتساب بتفاصيل الفعالية. استخدم مشاركة البطاقة أعلاه لإرفاق صورة الباركود.'**
  String get whatsappDirectTextNotice;

  /// No description provided for @customRecipientPhoneLabel.
  ///
  /// In ar, this message translates to:
  /// **'أو أدخل رقم الهاتف'**
  String get customRecipientPhoneLabel;

  /// No description provided for @sendWhatsAppNowBtn.
  ///
  /// In ar, this message translates to:
  /// **'فتح واتساب'**
  String get sendWhatsAppNowBtn;

  /// No description provided for @directoryGuestsSectionTitle.
  ///
  /// In ar, this message translates to:
  /// **'الضيوف المسجلون'**
  String get directoryGuestsSectionTitle;

  /// No description provided for @dangerZoneSectionTitle.
  ///
  /// In ar, this message translates to:
  /// **'منطقة الخطر'**
  String get dangerZoneSectionTitle;

  /// No description provided for @deleteMyAccountTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف حسابي'**
  String get deleteMyAccountTitle;

  /// No description provided for @deleteMyAccountSubtitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف مساحة العمل وجميع بياناتها نهائياً'**
  String get deleteMyAccountSubtitle;

  /// No description provided for @deleteAccountScreenTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف الحساب'**
  String get deleteAccountScreenTitle;

  /// No description provided for @deleteAccountWarningTitle.
  ///
  /// In ar, this message translates to:
  /// **'سيتم حذف مساحة عملك بالكامل'**
  String get deleteAccountWarningTitle;

  /// No description provided for @deleteAccountWarningBody.
  ///
  /// In ar, this message translates to:
  /// **'سيتم تسجيل خروج جميع الأجهزة فوراً، وإيقاف مساحة العمل وحذفها نهائياً بعد {graceDays} أيام ما لم تقم بالإلغاء عبر تسجيل الدخول.'**
  String deleteAccountWarningBody(int graceDays);

  /// No description provided for @deleteAccountImmediateWarningBody.
  ///
  /// In ar, this message translates to:
  /// **'سيتم تسجيل خروج جميع الأجهزة فوراً وحذف مساحة العمل نهائياً على الفور. لا يمكن التراجع عن هذا الإجراء.'**
  String get deleteAccountImmediateWarningBody;

  /// No description provided for @deleteAccountImpactTitle.
  ///
  /// In ar, this message translates to:
  /// **'البيانات التي سيتم حذفها نهائياً'**
  String get deleteAccountImpactTitle;

  /// No description provided for @deleteCountEvents.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لا توجد فعاليات} =1{فعالية واحدة} =2{فعاليتان} few{{count} فعاليات} many{{count} فعالية} other{{count} فعالية}}'**
  String deleteCountEvents(int count);

  /// No description provided for @deleteCountGuests.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لا يوجد ضيوف محفوظون} =1{ضيف واحد محفوظ} =2{ضيفان محفوظان} few{{count} ضيوف محفوظين} many{{count} ضيفاً محفوظاً} other{{count} ضيف محفوظ}}'**
  String deleteCountGuests(int count);

  /// No description provided for @deleteCountInvitations.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لا توجد دعوات فعاليات} =1{دعوة واحدة} =2{دعوتان} few{{count} دعوات} many{{count} دعوة} other{{count} دعوة}}'**
  String deleteCountInvitations(int count);

  /// No description provided for @deleteCountVenues.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لا توجد قاعات} =1{قاعة واحدة} =2{قاعتان} few{{count} قاعات} many{{count} قاعة} other{{count} قاعة}}'**
  String deleteCountVenues(int count);

  /// No description provided for @deleteCountStaff.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لا يوجد موظفون} =1{موظف واحد} =2{موظفان} few{{count} موظفين} many{{count} موظفاً} other{{count} موظف}}'**
  String deleteCountStaff(int count);

  /// No description provided for @deleteCountCheckIns.
  ///
  /// In ar, this message translates to:
  /// **'{count, plural, =0{لا توجد سجلات دخول} =1{سجل دخول واحد} =2{سجلا دخول} few{{count} سجلات دخول} many{{count} سجل دخول} other{{count} سجل دخول}}'**
  String deleteCountCheckIns(int count);

  /// No description provided for @deleteAccountLiveEventBlocker.
  ///
  /// In ar, this message translates to:
  /// **'توجد فعالية جارية حالياً. يرجى إنهاء الفعالية المباشرة قبل حذف حسابك.'**
  String get deleteAccountLiveEventBlocker;

  /// No description provided for @exportGuestsCsvFirstBtn.
  ///
  /// In ar, this message translates to:
  /// **'تصدير قائمة الضيوف CSV أولاً'**
  String get exportGuestsCsvFirstBtn;

  /// No description provided for @exportGuestsCsvDone.
  ///
  /// In ar, this message translates to:
  /// **'تم تصدير قائمة الضيوف'**
  String get exportGuestsCsvDone;

  /// No description provided for @deleteAccountVerifyIdentityTitle.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد الهوية'**
  String get deleteAccountVerifyIdentityTitle;

  /// No description provided for @deleteAccountPasswordLabel.
  ///
  /// In ar, this message translates to:
  /// **'كلمة المرور الحالية'**
  String get deleteAccountPasswordLabel;

  /// No description provided for @deleteAccountGoogleVerifyBtn.
  ///
  /// In ar, this message translates to:
  /// **'التحقق عبر Google'**
  String get deleteAccountGoogleVerifyBtn;

  /// No description provided for @deleteAccountGoogleVerified.
  ///
  /// In ar, this message translates to:
  /// **'تم التحقق من حساب Google'**
  String get deleteAccountGoogleVerified;

  /// No description provided for @deleteAccountConfirmWordPrompt.
  ///
  /// In ar, this message translates to:
  /// **'اكتب كلمة {word} للتأكيد'**
  String deleteAccountConfirmWordPrompt(String word);

  /// No description provided for @deleteAccountConfirmWordValue.
  ///
  /// In ar, this message translates to:
  /// **'حذف'**
  String get deleteAccountConfirmWordValue;

  /// No description provided for @deleteAccountUnderstandCheckbox.
  ///
  /// In ar, this message translates to:
  /// **'أدرك أنه سيتم حذف مساحة العمل وجميع البيانات نهائياً.'**
  String get deleteAccountUnderstandCheckbox;

  /// No description provided for @deleteAccountSubmitBtn.
  ///
  /// In ar, this message translates to:
  /// **'حذف حسابي نهائياً'**
  String get deleteAccountSubmitBtn;

  /// No description provided for @deleteAccountConfirmDialogTitle.
  ///
  /// In ar, this message translates to:
  /// **'تأكيد حذف مساحة العمل'**
  String get deleteAccountConfirmDialogTitle;

  /// No description provided for @deleteAccountConfirmDialogBody.
  ///
  /// In ar, this message translates to:
  /// **'سيتم إنهاء جميع الجلسات النشطة فوراً. هل تريد المتابعة؟'**
  String get deleteAccountConfirmDialogBody;

  /// No description provided for @deleteAccountSuccessSnack.
  ///
  /// In ar, this message translates to:
  /// **'تمت جدولة حذف الحساب'**
  String get deleteAccountSuccessSnack;

  /// No description provided for @pendingDeletionScreenTitle.
  ///
  /// In ar, this message translates to:
  /// **'حذف الحساب مجدول'**
  String get pendingDeletionScreenTitle;

  /// No description provided for @pendingDeletionHeadline.
  ///
  /// In ar, this message translates to:
  /// **'مساحة عملك مجدولة للحذف النهائي'**
  String get pendingDeletionHeadline;

  /// No description provided for @pendingDeletionScheduledDate.
  ///
  /// In ar, this message translates to:
  /// **'موعد الحذف النهائي: {date}'**
  String pendingDeletionScheduledDate(String date);

  /// No description provided for @pendingDeletionDescription.
  ///
  /// In ar, this message translates to:
  /// **'أعد التحقق من هويتك لإلغاء طلب الحذف واستعادة الوصول إلى مساحة عملك.'**
  String get pendingDeletionDescription;

  /// No description provided for @cancelDeletionRestoreBtn.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الحذف واستعادة الحساب'**
  String get cancelDeletionRestoreBtn;

  /// No description provided for @cancelDeletionGoogleBtn.
  ///
  /// In ar, this message translates to:
  /// **'إلغاء الحذف عبر Google'**
  String get cancelDeletionGoogleBtn;

  /// No description provided for @backToLoginBtn.
  ///
  /// In ar, this message translates to:
  /// **'العودة لتسجيل الدخول'**
  String get backToLoginBtn;

  /// No description provided for @workspaceUnavailableMessage.
  ///
  /// In ar, this message translates to:
  /// **'مساحة العمل غير متاحة حالياً. يرجى التواصل مع المنظم.'**
  String get workspaceUnavailableMessage;

  /// No description provided for @deletionCancelledSuccess.
  ///
  /// In ar, this message translates to:
  /// **'تم إلغاء حذف مساحة العمل. أهلاً بعودتك!'**
  String get deletionCancelledSuccess;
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
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
