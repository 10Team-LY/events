// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'فعاليات';

  @override
  String get welcomeBack => 'مرحباً بعودتك';

  @override
  String get loginSubtitle => 'قم بتسجيل الدخول لمتابعة إدارة فعالياتك.';

  @override
  String get emailLabel => 'البريد الإلكتروني';

  @override
  String get emailHint => 'أدخل بريدك الإلكتروني';

  @override
  String get passwordLabel => 'كلمة المرور';

  @override
  String get passwordHint => 'أدخل كلمة المرور';

  @override
  String get forgotPassword => 'هل نسيت كلمة المرور؟';

  @override
  String get or => 'أو';

  @override
  String get continueWithGoogle => 'المتابعة باستخدام Google';

  @override
  String get createAccount => 'إنشاء حساب';

  @override
  String get signIn => 'تسجيل الدخول';

  @override
  String get signingIn => 'جاري تسجيل الدخول...';

  @override
  String get validationRequired => 'هذا الحقل مطلوب';

  @override
  String get validationEmail => 'يرجى إدخال بريد إلكتروني صحيح';

  @override
  String get validationPassword =>
      'يجب أن تتكون كلمة المرور من 6 أحرف على الأقل';

  @override
  String stepXofY(int current, int total) {
    return 'الخطوة $current من $total';
  }

  @override
  String get createYourAccount => 'إنشاء حسابك';

  @override
  String get signupSubtitle => 'ابدأ إدارة فعالياتك مع جيست فلو.';

  @override
  String get workspaceSlug => 'رابط مساحة العمل';

  @override
  String get workspaceSlugHint => 'مثال: شركتي';

  @override
  String get subdomainLabel => 'نطاق فرعي';

  @override
  String get firstNameLabel => 'الاسم الأول';

  @override
  String get firstNameHint => 'مثال: أحمد';

  @override
  String get lastNameLabel => 'اسم العائلة';

  @override
  String get lastNameHint => 'مثال: محمد';

  @override
  String get checkingAvailability => 'جاري التحقق من التوفر...';

  @override
  String get workspaceAvailable => 'مساحة العمل متاحة!';

  @override
  String get workspaceTaken => 'مساحة العمل مأخوذة بالفعل';

  @override
  String get continueBtn => 'متابعة';

  @override
  String get accountDetails => 'تفاصيل الحساب';

  @override
  String get accountDetailsSubtitle => 'قم بإعداد بيانات الدخول الخاصة بك.';

  @override
  String get phoneTab => 'هاتف';

  @override
  String get emailTab => 'بريد';

  @override
  String get phoneLabel => 'رقم الهاتف';

  @override
  String get phoneHint => 'مثال: +1234567890';

  @override
  String get passwordCreateHint => 'إنشاء كلمة مرور';

  @override
  String get sendCode => 'إرسال الرمز';

  @override
  String get sendingCode => 'جاري الإرسال...';

  @override
  String get verifyCode => 'تحقق من الرمز';

  @override
  String verifyCodeSubtitle(String device) {
    return 'أدخل الرمز المكون من 6 أرقام المرسل إلى $device.';
  }

  @override
  String get provisioning => 'جاري إعداد مساحة العمل الخاصة بك...';

  @override
  String get didntReceiveCode => 'لم تتلقَ الرمز؟';

  @override
  String resendIn(int seconds) {
    return 'إعادة الإرسال بعد $secondsث';
  }

  @override
  String get resendCode => 'إعادة إرسال الرمز';

  @override
  String get verifyAndComplete => 'تحقق وإكمال';

  @override
  String get onboarding1Title => 'إدارة الفعاليات بسلاسة';

  @override
  String get onboarding1Desc =>
      'قم بإنشاء وتنظيم ومراقبة فعالياتك في مكان واحد مع أدوات قوية.';

  @override
  String get onboarding2Title => 'تحليلات في الوقت الفعلي';

  @override
  String get onboarding2Desc =>
      'تتبع الحضور ومبيعات التذاكر ومقاييس التفاعل فور حدوثها.';

  @override
  String get onboarding3Title => 'تسجيل دخول سريع بالاستجابة السريعة (QR)';

  @override
  String get onboarding3Desc =>
      'امسح ضيوفك في ثوانٍ باستخدام ماسح الـ QR المدمج والسريع.';

  @override
  String get nextBtn => 'التالي';

  @override
  String get getStartedBtn => 'ابدأ الآن';

  @override
  String get serverError => 'حدث خطأ في الاتصال بالسيرفر';

  @override
  String get loading => 'جاري التحميل...';

  @override
  String get invalidCredentials => 'اسم المستخدم أو كلمة المرور غير صحيحة';

  @override
  String get validationInvalidEmail => 'الرجاء إدخال بريد إلكتروني صحيح';

  @override
  String get usernameLabel => 'اسم المستخدم';

  @override
  String get usernameHint => 'اختر اسم مستخدم';

  @override
  String get validationPasswordLength =>
      'يجب أن تتكون كلمة المرور من 8 أحرف على الأقل';

  @override
  String get confirmPasswordLabel => 'تأكيد كلمة المرور';

  @override
  String get confirmPasswordHint => 'أعد إدخال كلمة المرور';

  @override
  String get validationPasswordMismatch => 'كلمتا المرور غير متطابقتين';

  @override
  String get yourDevice => 'جهازك';

  @override
  String get provisioningWorkspace => 'جاري إعداد مساحة العمل الخاصة بك...';

  @override
  String get googleSignIn => 'المتابعة باستخدام جوجل';

  @override
  String get homeTitle => 'الرئيسية';

  @override
  String get roleLabel => 'الدور';

  @override
  String get tenantLabel => 'مساحة العمل';

  @override
  String get testApiCallBtn => 'اختبار الاتصال';

  @override
  String get logoutTooltip => 'تسجيل الخروج';

  @override
  String get toastSuccess => 'نجاح';

  @override
  String get toastError => 'خطأ';

  @override
  String get toastWarning => 'تحذير';

  @override
  String get toastInfo => 'معلومات';
}
