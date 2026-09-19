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
  /// **'فعاليات'**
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
  /// **'ابدأ إدارة فعالياتك مع جيست فلو.'**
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
  /// **'إدارة الفعاليات بسلاسة'**
  String get onboarding1Title;

  /// No description provided for @onboarding1Desc.
  ///
  /// In ar, this message translates to:
  /// **'قم بإنشاء وتنظيم ومراقبة فعالياتك في مكان واحد مع أدوات قوية.'**
  String get onboarding1Desc;

  /// No description provided for @onboarding2Title.
  ///
  /// In ar, this message translates to:
  /// **'تحليلات في الوقت الفعلي'**
  String get onboarding2Title;

  /// No description provided for @onboarding2Desc.
  ///
  /// In ar, this message translates to:
  /// **'تتبع الحضور ومبيعات التذاكر ومقاييس التفاعل فور حدوثها.'**
  String get onboarding2Desc;

  /// No description provided for @onboarding3Title.
  ///
  /// In ar, this message translates to:
  /// **'تسجيل دخول سريع بالاستجابة السريعة (QR)'**
  String get onboarding3Title;

  /// No description provided for @onboarding3Desc.
  ///
  /// In ar, this message translates to:
  /// **'امسح ضيوفك في ثوانٍ باستخدام ماسح الـ QR المدمج والسريع.'**
  String get onboarding3Desc;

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
