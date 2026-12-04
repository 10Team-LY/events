// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Arabic (`ar`).
class AppLocalizationsAr extends AppLocalizations {
  AppLocalizationsAr([String locale = 'ar']) : super(locale);

  @override
  String get appTitle => 'مراسم';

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
  String get signupSubtitle => 'ابدأ إدارة فعالياتك مع مراسم.';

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
  String get onboarding1Title => 'نظّم فعالياتك من مكان واحد';

  @override
  String get onboarding1Desc => 'الصالات والضيوف والدعوات، كلها من هاتفك.';

  @override
  String get onboarding2Title => 'ادعُ ضيوفك عبر واتساب';

  @override
  String get onboarding2Desc =>
      'أرسل دعوات شخصية واستلم التأكيدات مع تذكرة QR.';

  @override
  String get onboarding3Title => 'استقبال سريع حتى بدون إنترنت';

  @override
  String get onboarding3Desc =>
      'امسح رموز QR عند البوابة، وتتم المزامنة عند عودة الاتصال.';

  @override
  String get intro1Title => 'نظّم فعالياتك من مكان واحد';

  @override
  String get intro1Subtitle => 'الصالات والضيوف والدعوات، كلها من هاتفك.';

  @override
  String get intro2Title => 'ادعُ ضيوفك عبر واتساب';

  @override
  String get intro2Subtitle => 'أرسل دعوات شخصية واستلم التأكيدات مع تذكرة QR.';

  @override
  String get intro3Title => 'استقبال سريع حتى بدون إنترنت';

  @override
  String get intro3Subtitle =>
      'امسح رموز QR عند البوابة، وتتم المزامنة عند عودة الاتصال.';

  @override
  String get skip => 'تخطي';

  @override
  String get alreadyHaveAccount => 'لدي حساب بالفعل';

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

  @override
  String get settingsTitle => 'الإعدادات';

  @override
  String get settingsSubtitle => 'تفضيلات التطبيق وإعدادات مساحة العمل';

  @override
  String get appearanceSection => 'المظهر';

  @override
  String get appearanceSubtitle => 'خصص مظهر جيتس فلو على جهازك';

  @override
  String get themeModeLabel => 'نمط السمة';

  @override
  String get lightTheme => 'فاتح';

  @override
  String get darkTheme => 'داكن';

  @override
  String get systemTheme => 'تلقائي';

  @override
  String get languageSection => 'اللغة';

  @override
  String get languageSubtitle => 'اختر لغة العرض المفضلة';

  @override
  String get arabicLanguage => 'العربية';

  @override
  String get englishLanguage => 'English';

  @override
  String get workspaceSection => 'مساحة العمل والحساب';

  @override
  String get aboutSection => 'حول التطبيق';

  @override
  String get versionLabel => 'الإصدار';

  @override
  String get onboardingAddVenueTitle => 'إضافة مكان الفعالية';

  @override
  String get onboardingAddVenueSubtitle =>
      'حدد موقع صالتك أو قاعتك على الخريطة لإنشاء روابط توجيه دقيقة للمدعوين.';

  @override
  String get onboardingCreateEventTitle => 'إنشاء أول فعالية';

  @override
  String get onboardingCreateEventSubtitle =>
      'حدد موعد فعاليتك القادمة واربطها بالقاعة التي قمت بإضافتها.';

  @override
  String get onboardingAddGuestsTitle => 'إضافة المدعوين';

  @override
  String get onboardingAddGuestsSubtitle =>
      'الصق الأسماء وأرقام الهواتف أدناه. يمكنك مراجعة الدعوات وإرسالها لاحقاً.';

  @override
  String get onboardingAddStaffTitle => 'إضافة طاقم البوابة';

  @override
  String get onboardingAddStaffSubtitle =>
      'أنشئ حسابات لمنظمي البوابة. يمكنهم فقط استخدام ماسح الرمز لتسجيل الحضور.';

  @override
  String get onboardingDoneTitle => 'مساحة العمل جاهزة!';

  @override
  String get onboardingDoneSubtitle =>
      'تم إعداد مكان الفعالية بنجاح وأصبح جاهزاً لاستقبال الفعاليات.';

  @override
  String get skipForNow => 'تخطي الآن';

  @override
  String get saveVenueAndContinue => 'حفظ المكان والمتابعة';

  @override
  String get createEventAndContinue => 'إنشاء الفعالية والمتابعة';

  @override
  String get saveGuestsAndContinue => 'حفظ المدعوين والمتابعة';

  @override
  String get addStaffAndFinish => 'إضافة الطاقم والإنهاء';

  @override
  String get goToDashboard => 'الانتقال إلى لوحة التحكم';

  @override
  String get selectLocationOnMap => 'حدد الموقع على الخريطة *';

  @override
  String get useCurrentLocation => 'استخدام الموقع الحالي';

  @override
  String get navHome => 'الرئيسية';

  @override
  String get navEvents => 'الفعاليات';

  @override
  String get navGuests => 'المدعوين';

  @override
  String get navTasks => 'المهام';

  @override
  String get navMore => 'المزيد';

  @override
  String get navProfile => 'الملف الشخصي';

  @override
  String get navHelp => 'المساعدة والدعم';

  @override
  String get navStaff => 'إدارة الطاقم';

  @override
  String get navAnalytics => 'التحليلات';

  @override
  String get navSettings => 'الإعدادات';

  @override
  String get logOut => 'تسجيل الخروج';

  @override
  String get workspace => 'مساحة العمل';

  @override
  String get quickActions => 'الإجراءات السريعة';

  @override
  String get createVenue => 'إضافة مكان';

  @override
  String get createEvent => 'إنشاء فعالية';

  @override
  String get scanTicket => 'مسح التذكرة';

  @override
  String get gateLookup => 'بحث البوابة';

  @override
  String get addTask => 'إضافة مهمة';

  @override
  String get venueInfo => 'بيانات المكان';

  @override
  String get eventLiveNow => '🔴 الفعالية مباشرة الآن • البوابات مفتوحة';

  @override
  String get startsToday => 'تبدأ اليوم';

  @override
  String startsInDays(int days) {
    return 'تبدأ خلال $days أيام';
  }

  @override
  String get eventDashboard => 'لوحة الفعالية';

  @override
  String get postEventWrapUp => 'تقرير ما بعد الفعالية والحضور';

  @override
  String get needsAttention => 'يحتاج إلى انتباه';

  @override
  String get allClear => 'الوضع مستقر';

  @override
  String alertsPending(int count) {
    return '$count تنبيهات معلقة ←';
  }

  @override
  String get noPendingAlerts => 'لا توجد تنبيهات معلقة';

  @override
  String get teamTasks => 'مهام الفريق';

  @override
  String get activeShiftView => 'الوردية النشطة • عرض ←';

  @override
  String get viewDuties => 'عرض المهام ←';

  @override
  String get arrivedBreakdown => 'وصلوا • التفاصيل ←';

  @override
  String get venueTbd => 'المكان قيد التحديد';

  @override
  String get detailsArrow => 'التفاصيل ←';

  @override
  String get step1CreateFirstVenue => 'الخطوة 1: إنشاء المكان الأول';

  @override
  String get step1CreateFirstVenueDesc =>
      'قبل إنشاء فعالياتك، قم بإضافة قاعتك أو مكان مناسبتك الأولى للبدء.';

  @override
  String get createFirstVenueBtn => 'إضافة المكان الأول';

  @override
  String get step2CreateFirstEvent => 'الخطوة 2: إنشاء أول فعالية';

  @override
  String get step2CreateFirstEventDesc =>
      'مكان فعاليتك جاهز! أنشئ فعاليتك الأولى لتنظيم الدعوات وتوزيع الطاولات وتسجيل الدخول.';

  @override
  String get createFirstEventBtn => 'إنشاء الفعالية الأولى';

  @override
  String get noAssignedEventsStaff =>
      'لم يتم تكليفك بأي فعاليات حتى الآن. اسحب للأسفل للتحديث أو تواصل مع المنظم.';

  @override
  String get pullToRefresh => 'اسحب للأسفل للتحديث';

  @override
  String get setupAddGuestsTitle => 'إعداد: إضافة المدعوين';

  @override
  String get setupAddGuestsDesc =>
      'فعاليتك جاهزة! أضف قائمة ضيوفك لبدء تتبع الدعوات وتأكيدات الحضور.';

  @override
  String get addGuestsBtn => 'إضافة مدعوين';

  @override
  String get setupReadyToInviteTitle => 'إعداد: جاهز لإرسال الدعوات';

  @override
  String setupReadyToInviteDesc(int count) {
    return 'لديك $count من المدعوين الجاهزين. راجع التذاكر وأرسل الدعوات.';
  }

  @override
  String get sendInvitesBtn => 'إرسال الدعوات';

  @override
  String get scanTicketTooltip => 'انقر: مسح الرمز QR | اضغط مطولاً: بحث يدوي';

  @override
  String get eventsHeader => 'الفعاليات';

  @override
  String get createEventTooltip => 'إنشاء فعالية';

  @override
  String get noEventsTitle => 'لا توجد فعاليات';

  @override
  String get noEventsDesc =>
      'لم تقم بإنشاء أي فعاليات بعد. ابدأ بإنشاء فعاليتك الأولى.';

  @override
  String get guestsHeader => 'المدعوين';

  @override
  String get exportGuestsTooltip => 'تصدير قائمة المدعوين (المالك)';

  @override
  String get exportingGuestsToast => 'جاري تصدير قائمة المدعوين...';

  @override
  String get tasksHeader => 'المهام والورديات';

  @override
  String get noTasksAssigned => 'لا توجد مهام معينة';

  @override
  String get noTasksAssignedDesc =>
      'جميع المهام مكتملة حالياً. اسحب للأسفل للتحديث عند تعيين مهام جديدة.';

  @override
  String get refreshTasksBtn => 'تحديث المهام';

  @override
  String get scanTicketsHeader => 'مسح التذاكر';

  @override
  String get alignQrCodeInstruction =>
      'وجّه رمز الـ QR داخل الإطار للتحقق من الحضور';

  @override
  String get guestCheckedInTitle => 'تم تسجيل حضور الضيف';

  @override
  String tableLabel(String table) {
    return 'الطاولة: $table';
  }

  @override
  String get allowedCompanionsLabel => 'المرافقون المسموح بهم';

  @override
  String get confirmCheckInBtn => 'تأكيد تسجيل الدخول';

  @override
  String get invalidTicketMsg => 'تذكرة غير صالحة';

  @override
  String get venueNameValidation => 'يرجى إدخال اسم القاعة / المكان';

  @override
  String get cityValidation => 'يرجى إدخال المدينة';

  @override
  String get addressValidation => 'يرجى إدخال عنوان المكان';

  @override
  String get locationValidation => 'يرجى تحديد موقع المكان على الخريطة';

  @override
  String get eventTitleValidation => 'يرجى إدخال عنوان الفعالية';

  @override
  String get staffFieldsValidation =>
      'يرجى إكمال جميع بيانات الطاقم أو النقر على تخطي';

  @override
  String get venueCreatedSuccess => 'تم إنشاء المكان بنجاح!';

  @override
  String get eventScheduledSuccess => 'تم جدولة الفعالية بنجاح!';

  @override
  String guestsAddedSuccess(int count) {
    return 'تمت إضافة $count ضيفاً بنجاح!';
  }

  @override
  String get staffCreatedSuccess => 'تم إنشاء حساب الطاقم بنجاح!';

  @override
  String get assignToCurrentEvent => 'التعيين لهذه الفعالية';

  @override
  String staffCanScanSubtitle(String event) {
    return 'يمكن للمنظم مسح التذاكر فوراً لـ \"$event\"';
  }

  @override
  String get createNewEventTitle => 'إنشاء فعالية جديدة';

  @override
  String get eventTitleLabel => 'عنوان الفعالية *';

  @override
  String get eventTitleHint => 'مثال: الحفل السنوي 2026';

  @override
  String get venueHallLabel => 'المكان / القاعة *';

  @override
  String get addNewVenueAction => '+ إضافة مكان جديد';

  @override
  String get selectDateLabel => 'التاريخ *';

  @override
  String get selectTimeLabel => 'الوقت *';

  @override
  String get createEventSubmitBtn => 'إنشاء الفعالية';

  @override
  String get createVenueTitle => 'إضافة مكان / قاعة';

  @override
  String get venueHallNameLabel => 'اسم المكان / القاعة *';

  @override
  String get venueHallNameHint => 'مثال: قاعة الاحتفالات الكبرى';

  @override
  String get cityLabel => 'المدينة *';

  @override
  String get cityHint => 'مثال: طرابلس';

  @override
  String get capacityLabel => 'السعة (مقاعد)';

  @override
  String get capacityHint => 'مثال: 500';

  @override
  String get streetAddressLabel => 'العنوان التفصيلي *';

  @override
  String get streetAddressHint => 'مثال: طريق الملك فهد، العليا';

  @override
  String get contactPhoneOptional => 'رقم الهاتف للتواصل (اختياري)';

  @override
  String get saveVenueBtn => 'حفظ المكان';

  @override
  String get cancelBtn => 'إلغاء';

  @override
  String get pickVenueLocationTitle => 'تحديد موقع القاعة';

  @override
  String get confirmLocationBtn => 'تأكيد الموقع';

  @override
  String get streetAddressOptionalHint => 'العنوان التفصيلي (اختياري)';

  @override
  String get searchPlacesHint => 'ابحث عن الأماكن أو القاعات أو المعالم...';

  @override
  String get myVenuesHeader => 'قاعاتي';

  @override
  String get placesHeader => 'أماكن مقترحة';

  @override
  String get offlineLocationModeTitle => 'وضع تحديد الموقع غير المتصل';

  @override
  String get offlineLocationModeDesc =>
      'معاينة الخريطة غير متاحة، لكن لا يزال بإمكانك تسجيل إحداثياتك.';

  @override
  String get useCurrentGpsBtn => 'استخدام موقع GPS الحالي';

  @override
  String get latitudeLabel => 'خط العرض *';

  @override
  String get longitudeLabel => 'خط الطول *';

  @override
  String get confirmCoordinatesBtn => 'تأكيد الإحداثيات';

  @override
  String get pasteGoogleMapsLink => 'أو الصق رابط خرائط جوجل...';

  @override
  String get resolveLink => 'استخراج';

  @override
  String get getDirections => 'الاتجاهات:';

  @override
  String get phoneValidation =>
      'صيغة رقم الهاتف غير صحيحة. يجب أن يكون رقم هاتف صالح (مثال: +218927633595 أو 0927633595).';

  @override
  String get capacityValidation => 'يرجى إدخال سعة ضيوف صحيحة (أكبر من 0).';

  @override
  String get venueSelectValidation => 'يرجى اختيار أو إنشاء قاعة أولاً';

  @override
  String get venueCoordinatesValidation =>
      'إحداثيات غير صحيحة (0, 0). يرجى تحديد موقع القاعة على الخريطة.';

  @override
  String venueSaveSuccess(String name) {
    return 'تم حفظ القاعة \"$name\" بنجاح!';
  }

  @override
  String get venueSaveError => 'فشل حفظ القاعة';

  @override
  String get eventCreateError => 'فشل إنشاء الفعالية';

  @override
  String get venuesAndHalls => 'القاعات والمقرات';

  @override
  String get newVenue => 'قاعة جديدة';

  @override
  String get editVenue => 'تعديل القاعة';

  @override
  String get deleteVenue => 'حذف القاعة';

  @override
  String get archiveVenue => 'أرشفة القاعة';

  @override
  String get restoreVenue => 'استعادة للنشاط';

  @override
  String get venueInUseTitle => 'القاعة قيد الاستخدام';

  @override
  String venueInUseDesc(String name, int count) {
    return 'لا يمكن حذف \"$name\" لأنها مرتبطة بـ $count فعالية.\n\nهل ترغب في أرشفتها بدلاً من ذلك؟';
  }

  @override
  String get searchVenuesTooltip => 'بحث في القاعات';

  @override
  String get closeSearchTooltip => 'إغلاق البحث';

  @override
  String get collapseSearchTooltip => 'طي البحث';

  @override
  String get searchVenuesPlaceholder => 'ابحث بالاسم، المدينة، العنوان...';

  @override
  String get allFilter => 'الكل';

  @override
  String get withEventsFilter => 'مع فعاليات';

  @override
  String get noEventsFilter => 'بدون فعاليات';

  @override
  String get activeFilter => 'نشطة';

  @override
  String get archivedFilter => 'مؤرشفة';

  @override
  String get needsPinFilter => 'بحاجة لموقع';

  @override
  String unlocatedVenuesWarning(int count) {
    return '$count قاعة بدون موقع محدد على الخريطة.';
  }

  @override
  String get noVenuesFoundTitle => 'لم يتم العثور على قاعات';

  @override
  String get noVenuesFoundDesc =>
      'جرّب تغيير عبارة البحث أو الفلتر لتجد ما تبحث عنه.';

  @override
  String get clearFiltersBtn => 'مسح الفلاتر';

  @override
  String get createFirstVenue => 'إنشاء أول قاعة';

  @override
  String get createFirstVenueDesc =>
      'ابدأ بإضافة قاعتك أو صالتك الأولى لجدولة الفعاليات.';

  @override
  String get myLocationTooltip => 'موقعي الحالي';

  @override
  String get fitAllVenuesTooltip => 'عرض جميع القاعات';

  @override
  String get zoomInTooltip => 'تكبير';

  @override
  String get zoomOutTooltip => 'تصغير';

  @override
  String get legendLive => 'مباشر الآن';

  @override
  String get legendUpcoming => 'فعالية قادمة';

  @override
  String get legendNoEvents => 'بدون فعاليات';

  @override
  String get legendSelected => 'المحدد';

  @override
  String get legendArchived => 'مؤرشفة';

  @override
  String get venueDetailsTitle => 'تفاصيل القاعة';

  @override
  String get totalEventsLabel => 'إجمالي الفعاليات';

  @override
  String get liveNowLabel => 'مباشر الآن';

  @override
  String get upcomingLabel => 'قادمة';

  @override
  String get capacityMetricLabel => 'السعة';

  @override
  String get liveEventsSection => 'الفعاليات المباشرة';

  @override
  String get upcomingEventsSection => 'الفعاليات القادمة';

  @override
  String get pastEventsSection => 'الفعاليات السابقة';

  @override
  String get noEventsScheduled => 'لا توجد فعاليات مجدولة حالياً';

  @override
  String get createEventHere => 'إنشاء فعالية هنا';

  @override
  String get showMoreBtn => 'عرض المزيد';

  @override
  String get missingLocationNotice => 'هذه القاعة بدون موقع محدد على الخريطة.';

  @override
  String get addLocationBtn => 'إضافة موقع';

  @override
  String get directionsBtn => 'الاتجاهات';

  @override
  String get shareBtn => 'مشاركة';

  @override
  String get editBtn => 'تعديل';

  @override
  String get venueFormBasicInfo => 'المعلومات الأساسية';

  @override
  String get venueFormCapacityContact => 'السعة والتواصل';

  @override
  String get venueFormLocation => 'موقع القاعة';

  @override
  String get venueFormDescription => 'الوصف (اختياري)';

  @override
  String get venueFormDescriptionHint => 'أضف أي تفاصيل أو مرافق إضافية...';

  @override
  String get tapToPickLocation => 'انقر لتحديد الموقع على الخريطة';

  @override
  String get locationSelectedBadge => 'تم تحديد الموقع';

  @override
  String get updateVenueBtn => 'تحديث القاعة';

  @override
  String get venueArchivedToast => 'تم أرشفة القاعة.';

  @override
  String get venueRestoredToast => 'تمت استعادة القاعة للنشاط.';

  @override
  String get venueDeletedToast => 'تم حذف القاعة.';

  @override
  String get dragDownToViewMap => 'اسحب لأسفل لعرض الخريطة';

  @override
  String get dragUpForList => 'اسحب لأعلى لعرض القائمة';

  @override
  String get eventsAtVenue => 'الفعاليات في هذه القاعة';

  @override
  String get finishedLabel => 'منتهية';

  @override
  String get eventsCountLabel => 'عدد الفعاليات المشارك بها:';

  @override
  String get noPinLabel => 'بدون موقع';

  @override
  String get shareDirections => 'مشاركة الاتجاهات';

  @override
  String get scheduleNextEventHere => 'جدول فعاليتك القادمة هنا بنقرة واحدة.';

  @override
  String get optionsTooltip => 'خيارات';

  @override
  String get locationPermissionDenied => 'تم رفض إذن الوصول للموقع';

  @override
  String get movedToCurrentLocation => 'تم الانتقال إلى موقعك الحالي';

  @override
  String get deleteBtn => 'حذف';

  @override
  String get retryBtn => 'إعادة المحاولة';

  @override
  String get legendVenue => 'قاعة';

  @override
  String get deleteVenueConfirm =>
      'هل أنت متأكد من رغبتك في حذف هذه القاعة نهائياً؟ لا يمكن التراجع عن هذا الإجراء.';

  @override
  String get deleteVenueFailed => 'فشل حذف القاعة';

  @override
  String get shareViaWhatsApp => 'مشاركة عبر واتساب';

  @override
  String get copyDirectionsLink => 'نسخ رابط الاتجاهات';

  @override
  String get openInNavApp => 'فتح في تطبيق الملاحة';

  @override
  String get directionsCopiedToast => 'تم نسخ تفاصيل القاعة والاتجاهات!';

  @override
  String get locationServicesDisabled => 'خدمات الموقع معطلة على جهازك.';

  @override
  String get locationPermissionsDenied => 'تم رفض أذونات الموقع.';

  @override
  String get locationPermissionsPermanentlyDenied =>
      'تم رفض أذونات الموقع بشكل دائم. يرجى تفعيلها من إعدادات النظام.';

  @override
  String couldNotDetermineGps(String error) {
    return 'تعذر تحديد موقع GPS: $error';
  }

  @override
  String get offlineLocationTitle => 'موقع غير متصل';

  @override
  String get tryMapBtn => 'تجربة الخريطة';

  @override
  String get switchToOfflineModeTooltip => 'التبديل إلى الوضع غير المتصل';

  @override
  String get searchVenuesOrPlaces => 'ابحث عن قاعات أو أماكن أو عناوين...';

  @override
  String get myVenuesSection => 'قاعاتي';

  @override
  String get placesAndAddressesSection => 'الأماكن والعناوين';

  @override
  String get startTypingToSearch => 'ابدأ بالكتابة للبحث عن قاعات أو أماكن';

  @override
  String get noMatchingPlacesFound => 'لم يتم العثور على قاعات أو أماكن مطابقة';

  @override
  String get newEventBtn => 'فعالية جديدة';

  @override
  String get statusUpcoming => 'قادمة';

  @override
  String get statusLive => 'جارية الآن';

  @override
  String get statusFinished => 'منتهية';

  @override
  String get statusCancelled => 'ملغاة';

  @override
  String get searchEventsHint => 'ابحث عن الفعاليات بالاسم أو القاعة...';

  @override
  String get clearFilter => 'مسح التصفية';

  @override
  String get noFilteredEvents => 'لم يتم العثور على فعاليات تطابق هذا الفلتر.';

  @override
  String expectedGuestsFormat(int actual, int expected) {
    return '$actual / $expected متوقع';
  }

  @override
  String guestsSimpleCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ضيف',
      few: '$count ضيوف',
      two: 'ضيفان',
      one: 'ضيف واحد',
      zero: '0 ضيف',
    );
    return '$_temp0';
  }

  @override
  String get editEventAction => 'تعديل';

  @override
  String get duplicateEventAction => 'تكرار الفعالية';

  @override
  String get cancelEventAction => 'إلغاء الفعالية';

  @override
  String get deleteEventAction => 'حذف الفعالية';

  @override
  String get addGuestsAction => 'إضافة ضيوف';

  @override
  String get confirmCancelEventTitle => 'إلغاء الفعالية؟';

  @override
  String get confirmCancelEventDesc =>
      'سيتم تعيين حالة الفعالية كملغاة مع الاحتفاظ بجميع بيانات الضيوف والدعوات.';

  @override
  String get cancelReasonLabel => 'سبب الإلغاء (اختياري)';

  @override
  String get cancelEventConfirmBtn => 'نعم، إلغاء الفعالية';

  @override
  String get confirmDeleteEventTitle => 'حذف الفعالية؟';

  @override
  String get confirmDeleteEventDesc =>
      'هل أنت متأكد من رغبتك في حذف هذه الفعالية نهائياً؟ لا يمكن التراجع عن هذا الإجراء.';

  @override
  String eventDetailsChangedWarning(int count) {
    return 'تمت دعوة $count ضيف بالفعل. لن يؤدي تغيير التاريخ أو الوقت أو القاعة إلى إشعارهم تلقائياً.';
  }

  @override
  String get continueAndUpdateBtn => 'متابعة وحفظ';

  @override
  String get guestsNeedUpdate => 'الضيوف بحاجة لتحديث';

  @override
  String get eventDetailsHeader => 'تفاصيل الفعالية';

  @override
  String get overviewTab => 'نظرة عامة';

  @override
  String get totalGuestsKpi => 'إجمالي المدعوين';

  @override
  String get confirmedKpi => 'مؤكد';

  @override
  String get declinedKpi => 'معتذر';

  @override
  String get noReplyKpi => 'بانتظار الرد';

  @override
  String get checkedInKpi => 'حضروا';

  @override
  String get sendInvitationsPlaceholder => 'إرسال الدعوات';

  @override
  String get comingNextBadge => 'قريباً';

  @override
  String get shareDirectionsBtn => 'مشاركة الموقع';

  @override
  String get filterAll => 'الكل';

  @override
  String get filterAccepted => 'مقبول';

  @override
  String get filterDeclined => 'معتذر';

  @override
  String get filterNoReply => 'لم يرد';

  @override
  String get searchGuestsHint => 'ابحث بالاسم أو رقم الهاتف...';

  @override
  String get callGuestTooltip => 'اتصال';

  @override
  String get whatsAppGuestTooltip => 'واتساب';

  @override
  String get whatsAppCallGuestTooltip => 'اتصال واتساب';

  @override
  String get setRsvpManually => 'تحديد الحضور يدوياً';

  @override
  String get addGuestsSheetTitle => 'إضافة ضيوف';

  @override
  String get pickFromContacts => 'اختيار من جهات الاتصال';

  @override
  String get pasteList => 'لصق قائمة ضيوف';

  @override
  String get quickAdd => 'إضافة سريعة';

  @override
  String get pasteListHint =>
      'الصق سطور: الاسم الهاتف +المرافقين\nمثال: أحمد 0501234567 +1';

  @override
  String get validateAndPreview => 'تدقيق ومعاينة';

  @override
  String get addAnotherBtn => 'إضافة ضيف آخر';

  @override
  String get noGuestsYet => 'لا يوجد ضيوف حتى الآن';

  @override
  String get noGuestsYetDesc =>
      'أضف ضيوفك من جهات الاتصال، أو الصق قائمة، أو أضفهم واحداً تلو الآخر.';

  @override
  String get offlineBanner => 'وضع عدم الاتصال · عرض البيانات المحفوظة';

  @override
  String get onlineOnlyAction => 'هذا الإجراء يتطلب اتصالاً بالإنترنت.';

  @override
  String get expectedGuestsLabel => 'الضيوف المتوقعون (اختياري)';

  @override
  String get expectedGuestsHelper => 'يمكنك تخطي هذا وإضافة الضيوف لاحقاً';

  @override
  String get duplicateSuffix => '(نسخة)';

  @override
  String get guestsTitle => 'الضيوف';

  @override
  String get allEventsOption => 'جميع الفعاليات';

  @override
  String get selectEventPrompt => 'يرجى تحديد فعالية لإضافة الضيوف إليها';

  @override
  String get filterCheckedIn => 'حضروا';

  @override
  String get needsAttentionTitle => 'بحاجة لاهتمام';

  @override
  String unassignedConfirmedAlert(int count) {
    return '$count مؤكد بدون طاولة';
  }

  @override
  String noReply3dAlert(int count) {
    return '$count لم يرد منذ 3 أيام أو أكثر';
  }

  @override
  String failedInvitesAlert(int count) {
    return '$count تعذر تسليم الدعوة عبر واتساب';
  }

  @override
  String invalidPhoneAlert(int count) {
    return '$count أرقام هواتف غير صحيحة';
  }

  @override
  String peopleTotalsSummary(int invited, int confirmed) {
    return 'المدعوون $invited · المؤكدون $confirmed';
  }

  @override
  String get filtersTitle => 'التصفية والترتيب';

  @override
  String get rsvpStatusLabel => 'حالة الحضور';

  @override
  String get inviteStatusLabel => 'حالة الدعوة';

  @override
  String get tableFilterLabel => 'الطاولة';

  @override
  String get companionsFilterLabel => 'المرافقون';

  @override
  String get checkInStatusLabel => 'حالة تسجيل الدخول';

  @override
  String get issuesLabel => 'تنبيهات';

  @override
  String get sortOrderLabel => 'الترتيب حسب';

  @override
  String get applyFiltersBtn => 'تطبيق التصفية';

  @override
  String get resetFiltersBtn => 'إعادة ضبط';

  @override
  String get allTables => 'جميع الطاولات';

  @override
  String get assignedOnly => 'موزع على طاولة';

  @override
  String get unassignedOnly => 'بدون طاولة';

  @override
  String get withCompanions => 'مع مرافقين';

  @override
  String get withoutCompanions => 'بدون مرافقين';

  @override
  String get checkedInOnly => 'سجلوا حضورهم فقط';

  @override
  String get notCheckedInOnly => 'لم يسجلوا حضورهم';

  @override
  String get sortNameAsc => 'الاسم (أ - ي)';

  @override
  String get sortNameDesc => 'الاسم (ي - أ)';

  @override
  String get sortNewest => 'الأحدث إضافة';

  @override
  String get sortOldest => 'الأقدم إضافة';

  @override
  String get sortTableNumber => 'رقم الطاولة';

  @override
  String selectedCountLabel(int count) {
    return 'تم تحديد $count';
  }

  @override
  String get selectAllBtn => 'تحديد الكل';

  @override
  String get deselectAllBtn => 'إلغاء التحديد';

  @override
  String get assignTableAction => 'تعيين طاولة';

  @override
  String get bulkDeleteTitle => 'حذف الضيوف المحددين؟';

  @override
  String bulkDeleteConfirm(int count) {
    return 'هل أنت متأكد من رغبتك في حذف $count ضيف محدد؟ لا يمكن التراجع عن هذا الإجراء.';
  }

  @override
  String get sendReminderAction => 'إرسال تذكير';

  @override
  String get exportCsvAction => 'تصدير إلى CSV';

  @override
  String get tablesTitle => 'الطاولات';

  @override
  String get manageTablesBtn => 'إدارة الطاولات';

  @override
  String get generateTablesTitle => 'إنشاء طاولات تسلسلياً';

  @override
  String get addTableBtn => 'إضافة طاولة';

  @override
  String get editTableBtn => 'تعديل الطاولة';

  @override
  String get deleteTableBtn => 'حذف الطاولة';

  @override
  String get tableNumberLabel => 'اسم / رقم الطاولة';

  @override
  String get seatedCountLabel => 'المقاعد المشغولة';

  @override
  String availableSeatsLabel(int count) {
    return 'متبقي $count مقاعد';
  }

  @override
  String get tableFullBadge => 'مكتملة';

  @override
  String get generateTablesPrefix => 'البادئة (مثال: طاولة، VIP)';

  @override
  String get generateTablesCount => 'عدد الطاولات المراد إنشاؤها';

  @override
  String get generateTablesStartNumber => 'رقم البداية';

  @override
  String get tableHasGuestsConflict =>
      'لا يمكن حذف طاولة تحتوي على ضيوف. يرجى نقلهم أولاً.';

  @override
  String get tableAssignedSuccess => 'تم تعيين الطاولة بنجاح';

  @override
  String get unassignedTable => 'بدون طاولة';

  @override
  String get copyFromEventTitle => 'نسخ ضيوف من فعالية';

  @override
  String get sourceEventLabel => 'الفعالية المصدر';

  @override
  String get targetEventLabel => 'الفعالية الهدف';

  @override
  String get includeCompanionsLabel => 'تضمين المرافقين المسموح بهم';

  @override
  String copyGuestsSuccess(int copied, int skipped) {
    return 'تم نسخ $copied ضيف (تم تخطي $skipped رقم مكرر)';
  }

  @override
  String get guestDetailsTitle => 'تفاصيل الضيف';

  @override
  String get companionsCountLabel => 'المرافقون';

  @override
  String get tableAssignedLabel => 'الطاولة المخصصة';

  @override
  String get changeTableBtn => 'تغيير الطاولة';

  @override
  String get timelineTitle => 'سجل النشاط';

  @override
  String get addedAtLabel => 'تمت الإضافة';

  @override
  String get invitedAtLabel => 'أُرسلت الدعوة';

  @override
  String get repliedAtLabel => 'تم الرد على الدعوة';

  @override
  String get checkedInAtLabel => 'تم تسجيل الحضور';

  @override
  String deleteGuestConfirm(String name) {
    return 'هل تريد إزالة $name من هذه الفعالية؟';
  }

  @override
  String get tableCapacityExceeded =>
      'سعة الطاولة لا تتسع لهذا العدد من الضيوف والمرافقين';

  @override
  String get exportingCsv => 'جارٍ تصدير الملف...';

  @override
  String get groupsTitle => 'المجموعات والتصنيفات';

  @override
  String get addGroup => 'إضافة مجموعة';

  @override
  String get createGroup => 'إنشاء مجموعة جديدة';

  @override
  String get editGroup => 'تعديل المجموعة';

  @override
  String get groupName => 'اسم المجموعة *';

  @override
  String get colorTag => 'لون التصنيف';

  @override
  String get noGroupsYet => 'لا توجد مجموعات بعد';

  @override
  String get noGroupsDesc =>
      'قم بتنظيم ضيوفك في مجموعات مثل VIP، العائلة، الإعلام';

  @override
  String get membersCount => 'أعضاء';

  @override
  String get groupCreatedSuccess => 'تم إنشاء المجموعة بنجاح';

  @override
  String get groupUpdatedSuccess => 'تم تحديث المجموعة';

  @override
  String get groupDeletedSuccess => 'تم حذف المجموعة';

  @override
  String get deleteGroupConfirmTitle => 'حذف المجموعة؟';

  @override
  String get deleteGroupConfirmDesc =>
      'حذف المجموعة لن يحذف الضيوف الموجودين بداخلها. سيتم فقط إزالة تصنيفهم من هذه المجموعة.';

  @override
  String get selectGuestsTitle => 'إضافة ضيوف للفعالية';

  @override
  String get selectGuestsSubtitle =>
      'اختر من الدليل أو المجموعات أو فعالية سابقة';

  @override
  String get newContact => 'جهة جديدة';

  @override
  String get directoryGuestsTab => 'من الدليل';

  @override
  String get groupsTab => 'المجموعات';

  @override
  String get previousEventTab => 'فعالية سابقة';

  @override
  String get alreadyInEvent => 'مضاف مسبقاً';

  @override
  String get onlyConfirmedGuests => 'الضيوف المؤكدون فقط';

  @override
  String get onlyConfirmedDesc => 'استيراد من أكدوا حضورهم فقط في تلك الفعالية';

  @override
  String get addSelectedToEvent => 'إضافة للفعالية';

  @override
  String get dedupeAutoNote => 'يتم تخطي المضافين مسبقاً تلقائياً';

  @override
  String get noOtherEvents => 'لا توجد فعاليات سابقة للاستيراد منها';

  @override
  String get guestUpdatedSuccess => 'تم تحديث بيانات الضيف';

  @override
  String get deleteGuestConfirmTitle => 'حذف الضيف من الدليل؟';

  @override
  String get deleteGuestConfirmDesc =>
      'سيتم حذف جهة الاتصال من الدليل العام. سجلات حضوره في الفعاليات السابقة ستبقى محفوظة بأمان.';

  @override
  String get guestDeletedSuccess => 'تم حذف الضيف';

  @override
  String get defaultCompanions => 'المرافقون الافتراضيون';

  @override
  String get defaultCompanionsDesc =>
      'العدد المعتاد للمرافقين عند دعوة هذا الضيف';

  @override
  String get assignGroups => 'التصنيفات والمجموعات';

  @override
  String get noGroupsCreatedYet => 'لا توجد مجموعات تم إنشاؤها بعد';

  @override
  String get eventsCountShort => 'فعاليات';

  @override
  String get addGuestsToDirectoryHint =>
      'أضف جهات الاتصال للدليل العام لتتمكن من دعوتهم لأي فعالية بسهولة';

  @override
  String get exportCsvSuccess => 'تم تصدير ملف الضيوف بنجاح';

  @override
  String get addedToGroupSuccess => 'تمت إضافة الضيوف للمجموعة بنجاح';

  @override
  String get selectedCount => 'محدد';

  @override
  String get manageGroupMembers => 'تحديد ضيوف المجموعة';

  @override
  String manageGroupMembersSubtitle(String group) {
    return 'اختر الضيوف لإضافتهم إلى $group';
  }

  @override
  String saveMembersCount(int count) {
    return 'حفظ ($count)';
  }

  @override
  String get groupMembersUpdatedSuccess => 'تم تحديث ضيوف المجموعة بنجاح';

  @override
  String get deselectAll => 'إلغاء التحديد';

  @override
  String selectedOfTotal(int selected, int total) {
    return 'تم تحديد $selected من $total';
  }

  @override
  String get noGuestsInDirectory => 'لا يوجد ضيوف في الدليل';

  @override
  String get staffManagement => 'إدارة الطاقم';

  @override
  String get addStaff => 'إضافة منظم';

  @override
  String get inviteStaff => 'دعوة منظم';

  @override
  String get editStaff => 'تعديل بيانات المنظم';

  @override
  String get staffDetails => 'تفاصيل المنظم';

  @override
  String get staffMembers => 'طاقم العمل';

  @override
  String get staffName => 'الاسم الكامل';

  @override
  String get staffPhone => 'رقم الهاتف';

  @override
  String get staffEmail => 'البريد الإلكتروني';

  @override
  String get staffStatusActive => 'نشط';

  @override
  String get staffStatusInvited => 'تمت الدعوة';

  @override
  String get staffStatusDisabled => 'معطل';

  @override
  String get staffFilterAll => 'الكل';

  @override
  String get staffFilterActive => 'النشطون';

  @override
  String get staffFilterInvited => 'تمت دعوتهم';

  @override
  String get staffFilterDisabled => 'المعطلون';

  @override
  String get assignedEvents => 'الفعاليات المعينة';

  @override
  String assignedEventsCount(int count) {
    return '$count فعاليات معينة';
  }

  @override
  String get noAssignedEvents => 'لا توجد فعاليات معينة';

  @override
  String get noStaffYet => 'لا يوجد منظمون حتى الآن';

  @override
  String get noStaffDesc =>
      'أضف منظمين ومشرفي بوابات لإدارة تسجيل الحضور ومسح التذاكر';

  @override
  String get searchStaffHint => 'البحث بالاسم أو رقم الهاتف...';

  @override
  String get resetPassword => 'إعادة تعيين كلمة المرور';

  @override
  String get resetPasswordConfirmTitle => 'إعادة تعيين كلمة المرور؟';

  @override
  String get resetPasswordConfirmDesc =>
      'سيتم إنشاء كلمة مرور مؤقتة جديدة وإنهاء جلسات الموظف الحالية.';

  @override
  String get deactivateStaff => 'تعطيل الحساب';

  @override
  String get activateStaff => 'تنشيط الحساب';

  @override
  String get deactivateStaffConfirmTitle => 'تعطيل حساب الموظف؟';

  @override
  String get deactivateStaffConfirmDesc =>
      'سيتم تسجيل خروج الموظف فوراً ولن يتمكن من مسح التذاكر حتى تتم إعادة تنشيطه.';

  @override
  String get deleteStaff => 'حذف الموظف';

  @override
  String get deleteStaffConfirmTitle => 'حذف حساب الموظف؟';

  @override
  String get deleteStaffConfirmDesc =>
      'هل أنت متأكد من حذف هذا الموظف؟ لا يمكن التراجع عن هذا الإجراء.';

  @override
  String get staffHasHistoryTitle => 'لا يمكن حذف الموظف';

  @override
  String get staffHasHistoryDesc =>
      'هذا الموظف لديه سجلات حضور أو نشاطات سابقة في الفعاليات. يمكنك تعطيل حسابه بدلاً من الحذف.';

  @override
  String get deactivateInstead => 'تعطيل الحساب بدلاً من ذلك';

  @override
  String get credentialsTitle => 'بيانات الدخول للموظف';

  @override
  String get credentialsSubtitle =>
      'شارك بيانات الدخول هذه مع الموظف ليتمكن من تسجيل الدخول.';

  @override
  String get tempPassword => 'كلمة المرور المؤقتة';

  @override
  String get tempPasswordWarning =>
      'تُعرض كلمة المرور المؤقتة لمرة واحدة فقط ولن تظهر مجدداً. يرجى نسخها أو إرسالها الآن.';

  @override
  String get copyCredentials => 'نسخ بيانات الدخول';

  @override
  String get credentialsCopied => 'تم نسخ بيانات الدخول إلى الحافظة';

  @override
  String get sendViaWhatsApp => 'إرسال عبر واتساب';

  @override
  String get changePasswordTitle => 'تغيير كلمة المرور';

  @override
  String get changePasswordSubtitle =>
      'يرجى إنشاء كلمة مرور جديدة وآمنة لحسابك للمتابعة.';

  @override
  String get currentPassword => 'كلمة المرور الحالية (المؤقتة)';

  @override
  String get newPassword => 'كلمة المرور الجديدة';

  @override
  String get confirmNewPassword => 'تأكيد كلمة المرور الجديدة';

  @override
  String get passwordChangedSuccess => 'تم تحديث كلمة المرور بنجاح!';

  @override
  String get passwordsDoNotMatch => 'كلمتا المرور غير متطابقتين';

  @override
  String get passwordTooShort => 'يجب ألا تقل كلمة المرور عن 8 خانات';

  @override
  String get selectStaff => 'تحديد المنظمين';

  @override
  String get assignStaff => 'تعيين المنظمين';

  @override
  String get manageStaff => 'إدارة المنظمين';

  @override
  String get staffPickerEmpty => 'لم يتم العثور على منظمين نشطين';

  @override
  String get moreMenuVenuesSubtitle => 'إدارة القاعات والمواقع والبوابات';

  @override
  String get moreMenuStaffSubtitle => 'إدارة منظمي ومشرفي البوابات';

  @override
  String get moreMenuProfileSubtitle => 'عرض وتعديل بيانات الحساب';

  @override
  String get moreMenuHelpSubtitle => 'الأسئلة الشائعة والدعم الفني';

  @override
  String get moreMenuAnalyticsSubtitle => 'التقارير والإحصائيات';

  @override
  String get moreMenuSettingsSubtitle => 'تفضيلات التطبيق والأمان';

  @override
  String get assignedGateStaff => 'طاقم البوابة المعين';

  @override
  String get noStaffAssignedToEvent => 'لم يتم تعيين أي منظم لهذه الفعالية';

  @override
  String get staffAssignedUpdatedSuccess => 'تم تحديث طاقم الفعالية بنجاح';

  @override
  String get staffAccessRestricted =>
      'صلاحية الوصول مقتصرة على المنظمين وملاك مساحة العمل فقط.';

  @override
  String get noMatchingStaffFound => 'لم يتم العثور على منظمين مطابقين للبحث';

  @override
  String get callAction => 'اتصال';

  @override
  String get whatsAppAction => 'واتساب';

  @override
  String get whatsAppCallAction => 'اتصال واتساب';

  @override
  String get resetPasswordAction => 'إعادة تعيين كلمة المرور';

  @override
  String get invitedPendingLogin => 'تمت الدعوة (في انتظار أول دخول)';

  @override
  String get assignedEventsUpper => 'الفعاليات المعينة';

  @override
  String get accountManagementUpper => 'إدارة الحساب';

  @override
  String get noEventsAssignedToStaff =>
      'لا توجد فعاليات معينة لهذا المنظم حالياً.';

  @override
  String get venuePending => 'الموقع قيد التحديد';

  @override
  String get deactivateStaffSubtitle =>
      'إلغاء الجلسات النشطة ومنع مسح تذاكر الدخول';

  @override
  String get activateStaffSubtitle =>
      'استعادة إمكانية تسجيل الدخول ومسح التذاكر';

  @override
  String get deleteStaffSubtitle =>
      'مسموح فقط في حال لم يسبق للمنظم تسجيل الدخول أو مسح أي تذاكر';

  @override
  String resetPasswordConfirmBody(String name) {
    return 'سيتم إنشاء كلمة مرور مؤقتة جديدة من 10 خانات وإنهاء كافة الجلسات النشطة لـ $name.';
  }

  @override
  String deactivateStaffConfirmBody(String name) {
    return 'سيتم تسجيل خروج $name فوراً ولن يتمكن من مسح التذاكر حتى تتم إعادة تنشيطه.';
  }

  @override
  String activateStaffConfirmBody(String name) {
    return 'سيتم استعادة وصول $name إلى حسابه والفعاليات المعينة له.';
  }

  @override
  String deleteStaffConfirmBody(String name) {
    return 'هل أنت متأكد من حذف حساب $name؟ الحسابات التي لها سجل حضور لا يمكن حذفها ويجب تعطيلها بدلاً من ذلك.';
  }

  @override
  String get couldNotLaunchPhone => 'تعذر تشغيل تطبيق الهاتف.';

  @override
  String get couldNotOpenWhatsApp => 'تعذر فتح تطبيق واتساب.';

  @override
  String get staffDeactivatedSuccess => 'تم تعطيل حساب المنظم';

  @override
  String get staffActivatedSuccess => 'تم تنشيط حساب المنظم';

  @override
  String get staffDeletedSuccess => 'تم حذف المنظم بنجاح';

  @override
  String get staffNotFound => 'لم يتم العثور على المنظم';

  @override
  String get staffInfoUpper => 'معلومات المنظم';

  @override
  String get staffNameHint => 'مثال: أحمد المنصور';

  @override
  String get fullNameRequired => 'الاسم الكامل مطلوب';

  @override
  String get nameMinLength => 'يجب ألا يقل الاسم عن حرفين';

  @override
  String get staffPhoneHint => '09xxxxxxxx أو +2189xxxxxxxx';

  @override
  String get phoneRequired => 'رقم الهاتف مطلوب';

  @override
  String get invalidPhone => 'يرجى إدخال رقم هاتف صالح';

  @override
  String get staffEmailHint => 'staff@example.com';

  @override
  String get invalidEmail => 'البريد الإلكتروني غير صالح';

  @override
  String get assignToEventsUpper => 'التعيين للفعاليات';

  @override
  String selectedEventsCount(int count) {
    return 'تم تحديد $count';
  }

  @override
  String get assignEventsDescription =>
      'سيتمكن المنظم فقط من مسح التذاكر وعرض قوائم الحضور للفعاليات المعينة له.';

  @override
  String get noUpcomingEventsToAssign => 'لا توجد فعاليات قادمة متاحة للتعيين.';

  @override
  String get saveChangesBtn => 'حفظ التعديلات';

  @override
  String get createStaffSubmitBtn => 'إنشاء الحساب وتوليد بيانات الدخول';

  @override
  String get staffUpdatedSuccess => 'تم تحديث بيانات المنظم بنجاح';

  @override
  String shareCredentialsWith(String name) {
    return 'شارك بيانات الدخول هذه مع $name للبدء في مسح تذاكر البوابة.';
  }

  @override
  String get loginIdentifierUpper => 'بيانات تسجيل الدخول';

  @override
  String get tempPasswordUpper => 'كلمة المرور المؤقتة';

  @override
  String get doneBtn => 'تم';

  @override
  String get noActiveStaffToAssign =>
      'أضف منظم بوابة لتتمكن من تعيينه للفعاليات.';

  @override
  String confirmSelectionCount(int count) {
    return 'تأكيد التحديد ($count)';
  }

  @override
  String get tempPasswordInputHint =>
      'أدخل كلمة المرور المؤقتة المكونة من 10 خانات';

  @override
  String get tempPasswordRequired => 'كلمة المرور المؤقتة مطلوبة';

  @override
  String get newPasswordInputHint => '8 خانات على الأقل تشمل حروفاً وأرقاماً';

  @override
  String get newPasswordRequired => 'كلمة المرور الجديدة مطلوبة';

  @override
  String get confirmPasswordInputHint => 'أعد إدخال كلمة المرور الجديدة';

  @override
  String get setPasswordAndAccessGate => 'تعيين كلمة المرور وبدء العمل';

  @override
  String get contactSupport => 'تواصل مع الدعم الفني';

  @override
  String get contactSupportDesc =>
      'هل تحتاج إلى مساعدة؟ فريق الدعم متاح للإجابة على استفساراتك مباشرة.';

  @override
  String get contactViaWhatsApp => 'واتساب';

  @override
  String get contactViaPhone => 'اتصال هاتفي';

  @override
  String get contactViaEmail => 'البريد الإلكتروني';

  @override
  String get faqSectionTitle => 'الأسئلة الشائعة';

  @override
  String get faqOfflineCheckinTitle => 'كيف يعمل تسجيل الدخول بدون إنترنت؟';

  @override
  String get faqOfflineCheckinDesc =>
      'يستخدم تطبيق مراسم قاعدة بيانات محلية SQLite. يمكنك الاستمرار في مسح التذاكر بسلاسة حتى لو انقطع الاتصال بالإنترنت، حيث يتم حفظ السجلات محلياً ومزامنتها تلقائياً عند عودة الاتصال.';

  @override
  String get faqStaffManagementTitle => 'كيف أدعو وأدير موظفي البوابات؟';

  @override
  String get faqStaffManagementDesc =>
      'من قائمة المزيد، افتح إدارة الموظفين، اضغط على \'+ دعوة موظف\'، أدخل بياناتهم وعينهم للفعاليات، ثم شارك معهم بيانات الدخول المؤقتة. سيُطلب منهم تعيين كلمة مرور دائمة عند أول تسجيل دخول.';

  @override
  String get faqVenueMapTitle => 'كيف أضيف القاعات وأحدد مواقع الخريطة؟';

  @override
  String get faqVenueMapDesc =>
      'افتح القاعات والمواقع من قائمة المزيد، اضغط \'قاعة جديدة\'، أدخل السعة وبيانات التواصل، وحدد الموقع بدقة على الخريطة التفاعلية أو استخدم زر تحديد الموقع GPS.';

  @override
  String get faqGuestsRsvpTitle => 'كيف أدير قوائم الضيوف والردود؟';

  @override
  String get faqGuestsRsvpDesc =>
      'انتقل إلى تبويب الضيوف لعرض الدليل الشامل. يمكنك إضافة ضيوف وتنظيمهم في مجموعات ومتابعة حالات تأكيد الواتساب والحضور لحظياً.';

  @override
  String get legalAndPolicies => 'الشروط والسياسات';

  @override
  String get privacyPolicy => 'سياسة الخصوصية';

  @override
  String get termsOfService => 'شروط الخدمة';

  @override
  String get openExternalLinkError => 'تعذر فتح الرابط الخارجي';

  @override
  String get appVersionLabel => 'منصة مراسم';

  @override
  String get appVersionBuild => 'الإصدار 1.0.0 (البناء 1)';

  @override
  String get profileTitle => 'الملف الشخصي';

  @override
  String get personalInfo => 'المعلومات الشخصية';

  @override
  String get organizationDetails => 'تفاصيل المؤسسة';

  @override
  String get roleAndPermissions => 'الدور والصلاحيات';

  @override
  String get accountSecurity => 'أمان الحساب';

  @override
  String get changePassword => 'تغيير كلمة المرور';

  @override
  String get changePasswordDesc => 'تحديث كلمة مرور حسابك';

  @override
  String get activeSession => 'جلسة نشطة';

  @override
  String get activeSessionDesc => 'تم تسجيل الدخول بأمان برمز JWT';

  @override
  String get sqliteLocalFirstReady => 'قاعدة البيانات المحلية جاهزة';

  @override
  String get logoutConfirmTitle => 'تأكيد تسجيل الخروج';

  @override
  String get logoutConfirmMessage =>
      'هل أنت متأكد من رغبتك في تسجيل الخروج من تطبيق مراسم؟';

  @override
  String get analyticsTitle => 'التحليلات والتقارير';

  @override
  String get analyticsOverview => 'نظرة عامة';

  @override
  String get activeVenuesLabel => 'القاعات النشطة';

  @override
  String get totalInvitedGuests => 'إجمالي المدعوين';

  @override
  String get totalAttendedGuests => 'إجمالي الحضور';

  @override
  String get checkInRate => 'نسبة الحضور';

  @override
  String get rsvpDistribution => 'توزيع الردود';

  @override
  String get confirmedGuests => 'مؤكد';

  @override
  String get pendingGuests => 'قيد الانتظار';

  @override
  String get declinedGuests => 'معتذر';

  @override
  String get gateOperations => 'عمليات البوابات';

  @override
  String get scannerPerformance => 'الماسح السريع بدون إنترنت نشط';

  @override
  String get filterAllEvents => 'جميع الفعاليات';

  @override
  String get analyticsEmptySubtitle =>
      'أنشئ فعاليات وادعُ الضيوف لمشاهدة إحصائيات ومؤشرات الحضور.';

  @override
  String get bulkDeleteStaffTitle => 'حذف موظفي البوابة المحددين؟';

  @override
  String bulkDeleteStaffConfirm(int count) {
    return 'هل أنت متأكد من رغبتك في حذف $count من موظفي البوابة المحددين؟';
  }

  @override
  String get bulkDeleteVenuesTitle => 'حذف القاعات المحددة؟';

  @override
  String bulkDeleteVenuesConfirm(int count) {
    return 'هل أنت متأكد من رغبتك في حذف $count من القاعات المحددة؟ لا يمكن التراجع عن هذا الإجراء.';
  }

  @override
  String get venuesDeletedSuccess => 'تم حذف القاعات المحددة بنجاح';

  @override
  String get guestsDeletedSuccess => 'تم حذف الضيوف المحددين بنجاح';

  @override
  String get connectivityOffline =>
      'أنت غير متصل بالإنترنت. تم حفظ التغييرات محلياً.';

  @override
  String get connectivityReconnecting => 'جارٍ إعادة الاتصال بالشبكة...';

  @override
  String get connectivityOnline => 'تمت استعادة الاتصال بالإنترنت';

  @override
  String get connectivitySyncing => 'جارٍ مزامنة التغييرات المعلقة...';

  @override
  String get noInternetError =>
      'لا يوجد اتصال بالإنترنت. تحقق من اتصالك وحاول مرة أخرى.';

  @override
  String get serverUnreachableError =>
      'لا نستطيع الوصول إلى السيرفر. الرجاء إعادة المحاولة لاحقاً.';

  @override
  String get requestTimeoutError =>
      'لا نستطيع الوصول إلى السيرفر. الرجاء إعادة المحاولة لاحقاً.';

  @override
  String get saveGuestBtn => 'حفظ الضيف';

  @override
  String saveAllGuestsBtn(int count) {
    return 'حفظ الكل ($count)';
  }

  @override
  String get guestPhoneAlreadyExists =>
      'رقم الهاتف مسجل بالفعل لضيف آخر في الدليل.';

  @override
  String get guestNameRequired => 'اسم الضيف مطلوب';

  @override
  String get guestPhoneRequired => 'رقم الهاتف مطلوب';

  @override
  String guestsAddedWithDuplicates(int created, int duplicates) {
    return 'تمت إضافة $created ضيف (وتم تخطي $duplicates مكرر)';
  }

  @override
  String get noGuestsToAdd => 'يرجى إدخال بيانات الضيف أو إضافة ضيوف للحفظ';

  @override
  String get guestNameHint => 'الاسم الكامل للضيف';

  @override
  String get queuedGuestsCount => 'الضيوف في القائمة';

  @override
  String get changesSavedOffline =>
      'تم حفظ التغييرات محلياً وستتم مزامنتها عند توفر الإنترنت.';

  @override
  String get reconnectRequiredTitle => 'مطلوب التحقق من الجلسة';

  @override
  String get reconnectRequiredDesc =>
      'انتهت فترة السماح لاستخدام التطبيق دون اتصال. يرجى الاتصال بالإنترنت للتحقق من حسابك ومتابعة العمل.';

  @override
  String get retryVerification => 'إعادة التحقق';

  @override
  String get setupRequiredTitle => 'مطلوب الإعداد الأولي';

  @override
  String get setupRequiredDesc =>
      'الاتصال بالإنترنت مطلوب لتنزيل بيانات مؤسستك قبل بدء العمل دون اتصال.';

  @override
  String get retrySetup => 'إعادة المحاولة';

  @override
  String get initialDownloadIncomplete =>
      'التنزيل الأولي غير مكتمل. قد تكون بعض البيانات مفقودة.';

  @override
  String get retryDownload => 'إعادة التنزيل';

  @override
  String actionRequiresInternet(String action) {
    return 'يتطلب هذا الإجراء اتصالاً بالإنترنت: $action';
  }

  @override
  String get actionWifiSignInRequired => 'شبكة الواي فاي تتطلب تسجيل الدخول';

  @override
  String get actionWifiSignInDesc =>
      'أنت متصل بشبكة واي فاي تتطلب تسجيل الدخول. يرجى تسجيل الدخول إلى الشبكة أو التبديل لشبكة أخرى للمتابعة.';

  @override
  String get openSignInPage => 'فتح صفحة الدخول';

  @override
  String get promptOfflineTitle => 'العمل دون اتصال';

  @override
  String get promptOfflineDesc =>
      'أنت غير متصل بالإنترنت حالياً. هل ترغب في حفظ هذا التغيير محلياً ومزامنته لاحقاً، أم الانتظار لحين توفر الاتصال؟';

  @override
  String get proceedOffline => 'المتابعة دون اتصال';

  @override
  String get waitForConnection => 'انتظار الاتصال';

  @override
  String get retryConnection => 'فحص الاتصال';

  @override
  String get connectionChecking => 'جارٍ فحص الاتصال...';

  @override
  String get connectionStillOffline =>
      'لا يزال التطبيق دون اتصال. يرجى التأكد من اتصالك بالإنترنت.';

  @override
  String get actionCreateEvent => 'إنشاء فعالية';

  @override
  String get actionCreateVenue => 'إضافة قاعة';

  @override
  String get actionCreateStaff => 'إضافة موظف';

  @override
  String get actionCreateTask => 'إنشاء مهمة';

  @override
  String get actionCreateGuest => 'إضافة ضيف';

  @override
  String get actionDelete => 'حذف';

  @override
  String get actionSendInvitations => 'إرسال الدعوات';

  @override
  String get actionCopyFromEvent => 'نسخ من فعالية';

  @override
  String get actionExportData => 'تصدير البيانات';

  @override
  String get actionChangePassword => 'تغيير كلمة المرور';

  @override
  String get actionLogoutAll => 'تسجيل الخروج من جميع الأجهزة';

  @override
  String get actionDeleteAccount => 'حذف الحساب';

  @override
  String get actionResetPassword => 'إعادة تعيين كلمة المرور';

  @override
  String get actionManualSync => 'مزامنة يدوية';

  @override
  String get actionBulkImport => 'استيراد مجمّع';

  @override
  String get actionCompleteTask => 'إكمال المهمة';

  @override
  String get actionReopenTask => 'إعادة فتح المهمة';

  @override
  String get actionEditTask => 'تعديل المهمة';

  @override
  String get actionChangeRsvp => 'تعديل حالة الحضور';

  @override
  String get actionAssignTable => 'تخصيص الطاولة';

  @override
  String get actionEditCompanions => 'تعديل المرافقين';

  @override
  String get actionEditGuest => 'تعديل بيانات الضيف';

  @override
  String get actionGroupMembership => 'إدارة المجموعات';

  @override
  String get actionEditEvent => 'تعديل الفعالية';

  @override
  String get actionCheckInScan => 'تسجيل الحضور';

  @override
  String get connectivityCaptivePortal => 'شبكة الواي فاي تتطلب تسجيل الدخول';

  @override
  String get connectivityBackendUnreachable =>
      'الخادم غير متاح حالياً • التطبيق يعمل دون اتصال';

  @override
  String get syncAndOfflineTitle => 'المزامنة والتخزين دون اتصال';

  @override
  String get syncStatusTitle => 'حالة المزامنة';

  @override
  String get pendingOutboxChanges => 'تغييرات معلقة للمزامنة';

  @override
  String get allChangesSynced => 'جميع التغييرات متزامنة';

  @override
  String get syncNow => 'مزامنة الآن';

  @override
  String lastSyncedAt(String time) {
    return 'آخر مزامنة $time';
  }

  @override
  String lastOnlineAt(String time) {
    return 'آخر اتصال $time';
  }

  @override
  String get databaseStorage => 'قاعدة البيانات المحلية';

  @override
  String cachedRecords(int count) {
    return 'السجلات المخزنة: $count';
  }

  @override
  String get importFromContacts => 'استيراد من جهات الاتصال';

  @override
  String get importFromVcf => 'استيراد من ملف VCF';

  @override
  String get importContactsTitle => 'استيراد جهات الاتصال';

  @override
  String get chooseImportMethod => 'اختر طريقة الاستيراد';

  @override
  String get phoneContactsDesc => 'اختر جهات اتصال مباشرة من سجل الهاتف';

  @override
  String get vcfFileDesc => 'استيراد جهات اتصال من ملف vCard (.vcf)';

  @override
  String get contactsPermissionRequired => 'إذن جهات الاتصال مطلوب';

  @override
  String get contactsPermissionRequiredDesc =>
      'يحتاج تطبيق مراسم إلى إذن الوصول إلى جهات الاتصال لاستيرادها. يرجى تفعيل الإذن في إعدادات جهازك.';

  @override
  String get openSettings => 'فتح الإعدادات';

  @override
  String get selectPhoneTitle => 'اختر رقم الهاتف';

  @override
  String get selectPhoneDesc =>
      'تحتوي جهة الاتصال هذه على أرقام هواتف متعددة. اختر الرقم المراد استيراده:';

  @override
  String get selectAll => 'تحديد الكل';

  @override
  String get validFilter => 'صالحة';

  @override
  String get duplicatesFilter => 'مكررة';

  @override
  String get invalidFilter => 'غير صالحة';

  @override
  String importSummary(int selected, int duplicates, int invalid) {
    return 'تم تحديد $selected · $duplicates مكرر · $invalid غير صالح';
  }

  @override
  String importGuestsBtn(int count) {
    return 'استيراد $count ضيف';
  }

  @override
  String importStaffBtn(int count) {
    return 'استيراد $count موظف';
  }

  @override
  String get duplicateBadge => 'مكرر';

  @override
  String get missingInfoBadge => 'معلومات ناقصة';

  @override
  String get noContactsFound => 'لم يتم العثور على جهات اتصال';

  @override
  String get noContactsFoundDesc => 'جرب البحث باسم أو رقم آخر.';

  @override
  String get noVcfContactsFound => 'لا توجد جهات اتصال في الملف';

  @override
  String get noVcfContactsFoundDesc =>
      'ملف VCF المحدد لا يحتوي على جهات اتصال صالحة.';

  @override
  String get importingContacts => 'جارٍ استيراد جهات الاتصال...';

  @override
  String staffImportSuccess(int count) {
    return 'تم استيراد $count من الموظفين بنجاح';
  }

  @override
  String guestsImportSuccess(int count) {
    return 'تم استيراد $count من الضيوف بنجاح';
  }

  @override
  String get calendarView => 'التقويم';

  @override
  String get listView => 'القائمة';

  @override
  String get monthView => 'شهر';

  @override
  String get dayView => 'يوم';

  @override
  String get today => 'اليوم';

  @override
  String get allVenues => 'جميع القاعات';

  @override
  String get noEventsOnDay => 'لا توجد فعاليات في هذا اليوم';

  @override
  String get scheduleEventHere => 'جدولة فعالية';

  @override
  String get openDayTimeline => 'عرض الجدول الزمني لليوم';

  @override
  String get createEventAtSlot => 'إنشاء فعالية';

  @override
  String get slotConflictAlert => 'القاعة محجوزة بالفعل في هذا الوقت';

  @override
  String get rangeNotDownloaded => 'غير متصل: الفترة غير محملة';

  @override
  String get selectTimeSlot => 'اختر فترة زمنية متاحة';

  @override
  String get dragToAdjustDuration => 'اضغط على خيارات المدة لتعديل وقت الفترة';

  @override
  String get calendarOverviewTitle => 'جدول الفعاليات';

  @override
  String get viewFullCalendar => 'عرض التقويم';

  @override
  String eventsCountThisMonth(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count فعالية هذا الشهر',
      many: '$count فعالية هذا الشهر',
      few: '$count فعاليات هذا الشهر',
      two: 'فعاليتان هذا الشهر',
      one: 'فعالية واحدة هذا الشهر',
      zero: 'لا توجد فعاليات هذا الشهر',
    );
    return '$_temp0';
  }

  @override
  String get noUpcomingEventsScheduled => 'لا توجد فعاليات مجدولة قريباً';

  @override
  String get tapFabToCreateEventOnDay =>
      'استخدم زر الإضافة أدناه لإنشاء فعالية في هذا التاريخ';

  @override
  String monthStatusEvents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count فعالية',
      many: '$count فعالية',
      few: '$count فعاليات',
      two: 'فعاليتان',
      one: 'فعالية واحدة',
      zero: 'لا توجد فعاليات',
    );
    return '$_temp0';
  }

  @override
  String monthStatusUpcoming(int count) {
    return '$count قادمة';
  }

  @override
  String monthStatusVenues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count قاعة',
      many: '$count قاعة',
      few: '$count قاعات',
      two: 'قاعتان',
      one: 'قاعة واحدة',
      zero: 'لا توجد قاعات',
    );
    return '$_temp0';
  }

  @override
  String get filterUnread => 'غير المقروءة';

  @override
  String get notificationsTitle => 'الإشعارات';

  @override
  String unreadNotificationsCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count إشعار غير مقروء',
      many: '$count إشعاراً غير مقروء',
      few: '$count إشعارات غير مقروءة',
      two: 'إشعاران غير مقروءين',
      one: 'إشعار واحد غير مقروء',
    );
    return '$_temp0';
  }

  @override
  String get markAllReadAction => 'تحديد الكل كمقروء';

  @override
  String get noUnreadNotificationsTitle => 'تم الاطلاع على كل شيء!';

  @override
  String get noNotificationsTitle => 'لا توجد إشعارات حتى الآن';

  @override
  String get noUnreadNotificationsDesc => 'لقد قرأت جميع إشعاراتك.';

  @override
  String get noNotificationsDesc =>
      'عند حدوث فعاليات أو تعيين موظفين أو تأكيدات حضور، ستظهر هنا.';

  @override
  String get dayToday => 'اليوم';

  @override
  String get dayYesterday => 'أمس';

  @override
  String get dayOlder => 'أقدم';

  @override
  String get notificationStaffAssignedTitle => 'تكليف بفعالية جديدة';

  @override
  String get notificationEventUpdatedTitle => 'تحديث تفاصيل الفعالية';

  @override
  String get notificationEventCancelledTitle => 'إلغاء الفعالية';

  @override
  String get notificationRsvpDigestTitle => 'ملخص تأكيدات الحضور';

  @override
  String notificationStaffAssignedBody(String eventTitle) {
    return 'تم تعيينك في الفعالية: $eventTitle';
  }

  @override
  String notificationEventUpdatedBody(String eventTitle) {
    return 'تم تحديث الموعد أو القاعة لفعالية: $eventTitle';
  }

  @override
  String notificationEventCancelledWithReason(
    String eventTitle,
    String reason,
  ) {
    return 'تم إلغاء فعالية $eventTitle: $reason';
  }

  @override
  String notificationEventCancelledBody(String eventTitle) {
    return 'تم إلغاء فعالية $eventTitle';
  }

  @override
  String notificationRsvpDigestBody(
    String eventTitle,
    int confirmed,
    int declined,
  ) {
    return 'تأكيد $confirmed، اعتذار $declined لفعالية $eventTitle';
  }

  @override
  String get timeJustNow => 'الآن';

  @override
  String timeMinutesAgo(int minutes) {
    return 'منذ $minutes د';
  }

  @override
  String timeHoursAgo(int hours) {
    return 'منذ $hours س';
  }

  @override
  String get timeYesterday => 'أمس';

  @override
  String get notificationPreferencesTitle => 'تفضيلات الإشعارات';

  @override
  String get notificationPreferencesDesc =>
      'حدد أنواع الإشعارات التي ترغب في استلامها';

  @override
  String get prefEventsTitle => 'الفعاليات والمواعيد';

  @override
  String get prefEventsDesc => 'التكليفات وتحديثات المواعيد والإلغاء (حرجة)';

  @override
  String get prefGateTitle => 'تسجيل الحضور في البوابة';

  @override
  String get prefGateDesc => 'تنبيهات السعة وتحذيرات العمليات';

  @override
  String get prefGuestsTitle => 'تأكيدات حضور الضيوف';

  @override
  String get prefGuestsDesc => 'ملخص دوري لتأكيدات واعتذارات الضيوف';

  @override
  String get prefSystemTitle => 'تنبيهات النظام';

  @override
  String get prefSystemDesc => 'صيانة المنصة وتحديثات مساحة العمل';

  @override
  String get prefCannotMute => 'لا يمكن كتم الإشعارات الحرجة';

  @override
  String get roleSupervisor => 'مشرف ميداني';

  @override
  String get roleGateScanner => 'ماسح البوابة';

  @override
  String get roleReception => 'استقبال';

  @override
  String get roleUsher => 'مرشد';

  @override
  String get supervisorDescription =>
      'يمكن للمشرف إنشاء فعاليات خاصة به وإدارتها ومتابعة بوابات الدخول والمهام';

  @override
  String get pendingScansWarningTitle => 'تنبيه: عمليات مسح معلقة';

  @override
  String pendingScansWarningDesc(int count) {
    return 'يوجد $count عمليات مسح لم تُرفع بعد. تسجيل الخروج الآن قد يؤدي لفقدان هذه البيانات.';
  }

  @override
  String get undoCheckIn => 'تراجع عن الحضور';

  @override
  String get ticketAlreadyScannedTitle => 'التذكرة مستخدمة مسبقاً!';

  @override
  String scanGateInfo(String gate) {
    return 'البوابة: $gate';
  }

  @override
  String scanStaffInfo(String staff) {
    return 'الموظف: $staff';
  }

  @override
  String get staffTab => 'فريق العمل';

  @override
  String get cantMakeIt => 'اعتذار عن الحضور';

  @override
  String get declineBlockedLiveTitle => 'لا يمكن الاعتذار الآن';

  @override
  String get declineBlockedLiveBody =>
      'الفعالية جارية حالياً أو انتهت. يرجى التواصل مع منظم الفعالية مباشرة.';

  @override
  String get contactOrganizer => 'تواصل مع المنظم';

  @override
  String get readinessChecklist => 'قائمة الجاهزية';

  @override
  String get cameraAccessReady => 'ماسح الكاميرا جاهز';

  @override
  String get cameraAccessPending => 'إذن الكاميرا مطلوب';

  @override
  String guestDataDownloaded(int count) {
    return 'تم حفظ $count ضيف أوفلاين';
  }

  @override
  String tablesDataLoaded(int count) {
    return 'تم تحميل $count طاولة';
  }

  @override
  String get instructionsReadToggle => 'اطلعت على تعليمات الوردية وفهمتها';

  @override
  String get scanningOpensAtStart => 'يبدأ مسح التذاكر عند بدء الفعالية';

  @override
  String get supervisorEarlyScan => 'صلاحية المشرف: بدء المسح الآن';

  @override
  String get arrivalRate15m => 'الوصول (آخر 15 د)';

  @override
  String get recentArrivals => 'آخر الحضور';

  @override
  String get noRecentArrivals => 'لا يوجد حضور مسجل بعد';

  @override
  String get summaryWrapUp => 'ملخص اختتام الفعالية';

  @override
  String get totalArrived => 'إجمالي الحاضرين';

  @override
  String get noShows => 'لم يحضروا';

  @override
  String get scansByMe => 'مسوحاتي';

  @override
  String get tasksDone => 'المهام المنجزة';

  @override
  String get tabOverview => 'نظرة عامة';

  @override
  String get tabGuests => 'الضيوف';

  @override
  String get tabTasks => 'المهام';

  @override
  String get tabTeam => 'فريق العمل';

  @override
  String get guestFilterAll => 'الكل';

  @override
  String get guestFilterArrived => 'حضروا';

  @override
  String get guestFilterNotArrived => 'لم يحضروا';

  @override
  String get guestFilterConfirmed => 'مؤكد';

  @override
  String get myGate => 'بوابتي';

  @override
  String get noAssignedTasks => 'لا توجد مهام مسندة لهذه الفعالية';

  @override
  String get accessModePassName => 'بطاقة دخول مشتركة';

  @override
  String get accessModeInvitesName => 'دعوات شخصية';

  @override
  String get passEntrySheetTitle => 'تسجيل دخول عبر باركود الفعالية';

  @override
  String passEnteredProgress(int entered, int quota) {
    return '$entered / $quota دخلوا';
  }

  @override
  String passEnteredCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count شخص دخل',
      many: '$count شخصاً دخلوا',
      few: '$count أشخاص دخلوا',
      two: 'شخصان دخلا',
      one: 'شخص واحد دخل',
      zero: '0 دخول',
    );
    return '$_temp0';
  }

  @override
  String get passQuotaAlertTitle => 'تنبيه: تم بلوغ الحد الاستيعابي';

  @override
  String passQuotaAlertBody(int entered, int quota) {
    return 'العدد الحالي $entered وصل أو تجاوز الحد ($quota). يمكنك المتابعة بعد التأكيد.';
  }

  @override
  String get passRevokedTitle => 'تم إلغاء هذا الباركود';

  @override
  String get passRevokedBody => 'لا يمكن استخدام هذا الباركود للدخول بعد الآن.';

  @override
  String get passReplacedTitle => 'تم استبدال هذا الباركود';

  @override
  String get passReplacedBody => 'يرجى استخدام أحدث نسخة من باركود الفعالية.';

  @override
  String get passOutsideWindowWarning =>
      'تنبيه: الوقت الحالي خارج نافذة الصلاحية المعتادة للفعالية.';

  @override
  String get partySizeLabel => 'عدد الأشخاص';

  @override
  String get walkInsBtn => 'دخول يدوي';

  @override
  String get selectPassTitle => 'اختر باركود الفعالية';

  @override
  String get noActivePassesAvailable =>
      'لا توجد بطاقات دخول فعالة لهذه الفعالية';

  @override
  String get confirmEntryBtn => 'تأكيد الدخول';

  @override
  String get confirmOverQuotaBtn => 'تأكيد الدخول رغم تجاوز الحد';

  @override
  String passEntrySuccessMsg(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تم تسجيل دخول $count شخص',
      many: 'تم تسجيل دخول $count شخصاً',
      few: 'تم تسجيل دخول $count أشخاص',
      two: 'تم تسجيل دخول شخصين',
      one: 'تم تسجيل دخول شخص واحد',
    );
    return '$_temp0';
  }

  @override
  String get passWrongEventError => 'هذا الباركود لا يتبع هذه الفعالية';

  @override
  String get passNotFoundError => 'لم يتم العثور على باركود الفعالية';

  @override
  String get passDefaultLabel => 'الباركود العام';

  @override
  String get actionDesignInvitation => 'تصميم بطاقة الدعوة';

  @override
  String get accessModeSectionTitle => 'كيف ستدعو ضيوفك؟';

  @override
  String get accessModePassSubtitle =>
      'بطاقة بباركود واحد للفعالية تسلّمها للمضيف ليرسلها لضيوفه بنفسه، بدون قائمة أسماء ولا طاولات.';

  @override
  String get accessModePassBestFor => 'مناسب للأفراح والمناسبات العائلية';

  @override
  String get accessModeInvitesSubtitle =>
      'تضيف قائمة المدعوين ونرسل لكل ضيف بطاقة وباركود خاصاً عبر واتساب، مع تتبّع الحضور وتوزيع الطاولات.';

  @override
  String get accessModeInvitesBestFor =>
      'مناسب للمؤتمرات والفعاليات الرسمية وحفلات الشركات';

  @override
  String get switchModeWithGuestsTitle => 'التبديل إلى بطاقة دخول مشتركة؟';

  @override
  String get switchModeWithGuestsBody =>
      'ستُخفى قائمة الضيوف والطاولات دون حذفها، وتعود كما هي عند الرجوع إلى «دعوات شخصية».';

  @override
  String get switchModeConfirmBtn => 'تبديل الطريقة';

  @override
  String get wizardStepHostPassTitle => 'المضيف والباركود';

  @override
  String get wizardStepHostPassSubtitle =>
      'أضف جهات اتصال المضيفين واضبط الحد الاستيعابي وتصميم البطاقة.';

  @override
  String get hostsSectionTitle => 'المضيفون (أصحاب الدعوة)';

  @override
  String get addHostBtn => 'إضافة مضيف';

  @override
  String get pickHostFromContactsBtn => 'اختيار من جهات الاتصال';

  @override
  String get hostNameLabel => 'اسم المضيف';

  @override
  String get hostNotesLabel => 'ملاحظات (اختياري)';

  @override
  String get passQuotaLabel => 'الحد الاستيعابي للباركود';

  @override
  String get passQuotaUnlimitedHint => 'اتركه فارغاً بدون حد أقصى';

  @override
  String passQuotaAboveCapacityWarning(int quota, int capacity) {
    return 'تنبيه: الحد الاستيعابي ($quota) يتجاوز سعة القاعة ($capacity)';
  }

  @override
  String get advancedPassSettingsTitle => 'إعدادات متقدمة للباركود';

  @override
  String get validityWindowLabel => 'فترة صلاحية المسح';

  @override
  String get validFromLabel => 'يبدأ من';

  @override
  String get validUntilLabel => 'ينتهي في';

  @override
  String get separatePassPerHostLabel => 'إصدار باركود مستقل لكل مضيف';

  @override
  String get separatePassPerHostDesc =>
      'يتتبع عدد الداخلين من جهة كل مضيف على حدة';

  @override
  String get designInvitationCardTitle => 'تصميم بطاقة الدعوة';

  @override
  String designInvitationCardConfigured(String template) {
    return 'تم اختيار القالب: $template';
  }

  @override
  String get designInvitationCardUnconfigured =>
      'اختر القالب والألوان ونص الرسالة الآن أو لاحقاً';

  @override
  String get noHostAddedWarning =>
      'لم تقم بإضافة أي مضيف لإرسال بطاقة الدعوة إليه لاحقاً.';

  @override
  String get sendCardToHostBtn => 'إرسال البطاقة للمضيف';

  @override
  String get openPassTabBtn => 'عرض الباركود';

  @override
  String get personalInvitesSendingComingNext =>
      'إرسال الدعوات المباشر عبر واتساب قادم في التحديث القادم';

  @override
  String get invitationDesignerTitle => 'مصمم بطاقة الدعوة';

  @override
  String get designerTabDesign => 'التصميم والحقول';

  @override
  String get designerTabMessage => 'رسالة الدعوة';

  @override
  String get categoryLabel => 'التصنيف';

  @override
  String get templateGalleryLabel => 'القوالب الجاهزة';

  @override
  String get paletteLabel => 'لوحة الألوان';

  @override
  String get fieldsSectionLabel => 'بيانات البطاقة';

  @override
  String get sampleGuestPreviewLabel => 'معاينة باسم ضيف افتراضي';

  @override
  String get previewThrottleWarning =>
      'تم تجاوز حد المعاينة السريعة، يرجى الانتظار بضع ثوانٍ...';

  @override
  String get messageLanguageLabel => 'لغة الرسالة';

  @override
  String get insertPlaceholderLabel => 'إدراج متغير';

  @override
  String get liveMessagePreviewLabel => 'معاينة الرسالة النهائية';

  @override
  String get saveInvitationDesignBtn => 'حفظ التصميم';

  @override
  String get cardAlreadySentTitle => 'تم إرسال البطاقة مسبقاً';

  @override
  String get cardAlreadySentBody =>
      'تم إرسال بطاقة الدعوة سابقاً. هل تريد تحديث التصميم والاحتفاظ بالتعديلات الجديدة؟';

  @override
  String get didYouSendCardTitle => 'هل تم إرسال البطاقة؟';

  @override
  String get didYouSendCardBody =>
      'هل قمت بإرسال بطاقة الدعوة إلى المضيف لتأكيد الإرسال وتحديث حالة الفعالية؟';

  @override
  String get markAsSentBtn => 'نعم، تم الإرسال';

  @override
  String get notSentYetBtn => 'ليس بعد';

  @override
  String get passMarkedSentSuccess => 'تم تأكيد إرسال بطاقة الدعوة';

  @override
  String get tabPass => 'الباركود';

  @override
  String get invitationQuickAction => 'الدعوة';

  @override
  String get editQuotaTitle => 'تعديل الحد الاستيعابي';

  @override
  String get editValidityTitle => 'تعديل فترة الصلاحية';

  @override
  String get rotatePassTitle => 'تجديد رمز الباركود؟';

  @override
  String get rotatePassBody =>
      'سيتم إيقاف رمز الباركود القديم فوراً وإصدار رمز جديد. سيظهر تنبيه إذا مسح أحد الرمز القديم.';

  @override
  String get rotatePassBtn => 'تجديد الباركود';

  @override
  String get revokePassTitle => 'إلغاء الباركود نهائياً؟';

  @override
  String get revokePassBody =>
      'لن يتمكن أي ضيف من الدخول باستخدام هذا الباركود بعد الإلغاء.';

  @override
  String get revokePassBtn => 'إلغاء الباركود';

  @override
  String get entryStatsTitle => 'إحصائيات الدخول المباشرة';

  @override
  String get last15MinRateLabel => 'آخر 15 دقيقة';

  @override
  String get hourlyTimelineLabel => 'توزيع الدخول بالساعة';

  @override
  String get passActiveLabel => 'نشط';

  @override
  String get passRevokedBadge => 'ملغى';

  @override
  String get passSentBadge => 'تم الإرسال';

  @override
  String get perPassBreakdownTitle => 'تفصيل الدخول حسب الباركود';

  @override
  String get setupChecklistTitle => 'خطوات جاهزية الفعالية';

  @override
  String get checklistCreateEvent => 'إنشاء الفعالية';

  @override
  String get checklistAddHost => 'إضافة مضيف';

  @override
  String get checklistDesignInvitation => 'تصميم بطاقة الدعوة';

  @override
  String get checklistSendCard => 'إرسال البطاقة';

  @override
  String get placeholderEventTitle => 'اسم الفعالية';

  @override
  String get placeholderGuestName => 'اسم الضيف';

  @override
  String get placeholderDate => 'التاريخ';

  @override
  String get placeholderTime => 'الوقت';

  @override
  String get placeholderVenueName => 'القاعة';

  @override
  String get placeholderAddress => 'العنوان';

  @override
  String get placeholderLocationLink => 'رابط الخريطة';

  @override
  String get placeholderHostNames => 'أسماء المضيفين';

  @override
  String get passRotatedSuccess => 'تم تجديد الباركود وإيقاف الرمز السابق';

  @override
  String get passRevokedSuccess => 'تم إلغاء الباركود نهائياً';

  @override
  String get fieldRequiredError => 'هذا الحقل مطلوب';

  @override
  String get offlineModeTitle => 'أنت غير متصل بالإنترنت';

  @override
  String get offlineModeSubtitle =>
      'يرجى الاتصال بالإنترنت لمعاينة وحفظ تصميم بطاقة الدعوة.';

  @override
  String get venueLocationMissingError =>
      'لم يتم تحديد موقع القاعة على الخريطة بعد — لن يتم تضمين رابط الخريطة.';

  @override
  String get yesLabel => 'نعم';

  @override
  String get sendInvitationsBtn => 'إرسال الدعوات';

  @override
  String get sendInvitationsTitle => 'إرسال دعوات واتساب';

  @override
  String get sendInvitationsSubtitle =>
      'جدولة قوالب الدعوات المخصصة للضيوف عبر قائمة الانتظار.';

  @override
  String get sendFilterUnsent => 'غير المرسلة';

  @override
  String get sendFilterFailed => 'الفاشلة';

  @override
  String get sendFilterAll => 'الكل';

  @override
  String sendInvitationsQueuedSuccess(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'تمت جدولة $count دعوة',
      many: 'تمت جدولة $count دعوة',
      few: 'تمت جدولة $count دعوات',
      two: 'تمت جدولة دعوتين',
      one: 'تمت جدولة دعوة واحدة',
      zero: 'لم يتم جدولة أي دعوة',
    );
    return '$_temp0';
  }

  @override
  String get whatsappSandboxNotice =>
      'وضع التجربة (Placeholder) مفعل — تتم محاكاة الإرسال بأمان حتى ربط WAAPI أو WhatsApp Cloud API.';

  @override
  String get waStatusNotSent => 'لم تُرسل';

  @override
  String get waStatusQueued => 'قيد الإرسال';

  @override
  String get waStatusSent => 'تم الإرسال';

  @override
  String get waStatusDelivered => 'تم التوصيل';

  @override
  String get waStatusFailed => 'فشل الإرسال';

  @override
  String get resendInvitationBtn => 'إعادة إرسال الدعوة';

  @override
  String get sandboxTestingTitle => 'محاكاة رد واتساب (للتجربة)';

  @override
  String get simulateAcceptBtn => 'محاكاة القبول';

  @override
  String get simulateDeclineBtn => 'محاكاة الاعتذار';

  @override
  String get simulateDeliveredBtn => 'محاكاة التوصيل';

  @override
  String get whatsappDeliveryStatsTitle => 'حالة إرسال الدعوات';

  @override
  String get personalInvitesDispatchReady =>
      'صمم بطاقة الدعوة وجدول الإرسال عبر واتساب (جاهز للربط مع WAAPI)';

  @override
  String get tabInvitations => 'الدعوات';

  @override
  String get waStatusRead => 'مقروءة';

  @override
  String get rsvpAcceptedLabel => 'موافق';

  @override
  String get rsvpDeclinedLabel => 'معتذر';

  @override
  String get rsvpNoReplyLabel => 'بانتظار الرد';

  @override
  String get sendFilterNoReply => 'بانتظار الرد';

  @override
  String sendFilterSelected(int count) {
    return 'المحددون ($count)';
  }

  @override
  String get readinessChecklistTitle => 'جاهزية الإرسال';

  @override
  String estimatedCompletionLabel(String duration) {
    return 'الوقت المتوقع: ~$duration';
  }

  @override
  String get sampleGuestCardPreviewTitle => 'معاينة بطاقة الدعوة (عينة)';

  @override
  String get sendConsentLabel =>
      'أؤكد أن الضيوف وافقوا على استلام دعوات واتساب لهذه الفعالية.';

  @override
  String get sendConsentRequiredError =>
      'يرجى تأكيد موافقة الضيوف قبل الإرسال أو الجدولة.';

  @override
  String get sendNowBtn => 'إرسال الآن';

  @override
  String get scheduleSendBtn => 'جدولة';

  @override
  String get saveDraftCampaignBtn => 'حفظ لوقت لاحق';

  @override
  String get campaignScheduledSuccess => 'تمت جدولة الحملة بنجاح';

  @override
  String get campaignDraftSavedSuccess => 'تم حفظ الحملة كمسودة';

  @override
  String get openSendInvitationsBtn => 'فتح مركز الدعوات';

  @override
  String get activeCampaignLabel => 'الحملة';

  @override
  String get campaignStatusSending => 'جارٍ الإرسال';

  @override
  String get campaignStatusPaused => 'متوقفة مؤقتاً';

  @override
  String get campaignStatusScheduled => 'مجدولة';

  @override
  String get campaignStatusDraft => 'مسودة';

  @override
  String get campaignStatusCompleted => 'مكتملة';

  @override
  String get campaignStatusCancelled => 'ملغاة';

  @override
  String get campaignStatusFailed => 'فشلت';

  @override
  String get pauseCampaignBtn => 'إيقاف مؤقت';

  @override
  String get resumeCampaignBtn => 'استئناف';

  @override
  String get cancelCampaignBtn => 'إلغاء';

  @override
  String get cancelCampaignConfirmBody =>
      'سيتم إلغاء الدعوات المعلقة في قائمة الانتظار وإعادتها إلى لم تُرسل.';

  @override
  String retryFailedBulkBtn(int count) {
    return 'إعادة الفاشلة ($count)';
  }

  @override
  String resendNoReplyBulkBtn(int count) {
    return 'تذكير من لم يرد ($count)';
  }

  @override
  String get shareManuallyBtn => 'مشاركة يدوية';

  @override
  String get viewGuestCardBtn => 'عرض البطاقة';

  @override
  String guestCardTitle(String name) {
    return 'بطاقة $name';
  }

  @override
  String get invitationsCenterEmpty => 'لا يوجد ضيوف مطابقون لهذا التصنيف.';

  @override
  String get launchCampaignBtn => 'تجهيز وإرسال';

  @override
  String get declinedGuestAlertTitle => 'الضيف اعتذر عن الحضور';

  @override
  String declinedGuestAlertBody(String name) {
    return 'سبق أن اعتذر $name عن هذه الدعوة. هل تؤكد دخوله؟';
  }

  @override
  String get confirmDeclinedEntryBtn => 'تأكيد الدخول';

  @override
  String tableBadgeLabel(String table) {
    return 'طاولة $table';
  }

  @override
  String get statSent => 'مُرسلة';

  @override
  String get checklistAddGuests => 'إضافة الضيوف';

  @override
  String get checklistAssignSeating => 'توزيع الطاولات';

  @override
  String get checklistSendInvites => 'إرسال الدعوات';

  @override
  String get deliveryTimelineTitle => 'سجل توصيل واتساب';

  @override
  String get deliveredAtLabel => 'تم التوصيل';

  @override
  String get readAtLabel => 'تمت القراءة';

  @override
  String get failedAtLabel => 'فشل الإرسال';

  @override
  String get rsvpSourceLabel => 'مصدر الرد';

  @override
  String get rsvpSourceWhatsapp => 'واتساب';

  @override
  String get rsvpSourceManual => 'يدوي';

  @override
  String get rsvpSourcePublicLink => 'رابط الدعوة';

  @override
  String get doNotMessageLabel => 'إيقاف رسائل واتساب';

  @override
  String get doNotMessageSubtitle =>
      'استبعاد هذا الضيف من جميع الدعوات والتذكيرات عبر واتساب';

  @override
  String get optedOutBadge => 'متوقف';

  @override
  String get campaignKindInitial => 'دعوة أولى';

  @override
  String get campaignKindNoReply => 'تذكير عدم الرد';

  @override
  String get campaignKindDayBefore => 'تذكير قبل الموعد';

  @override
  String quietHoursNotice(String window) {
    return 'خارج وقت الإرسال ($window). سيتم جدولة الإرسال لصباح اليوم التالي تلقائياً.';
  }

  @override
  String dailyCapNotice(int remaining, int cap) {
    return 'الحصة اليومية: متبقي $remaining من $cap اليوم. يتم تأجيل الزيادة تلقائياً للغد.';
  }

  @override
  String optedOutExcludedNote(int count) {
    return 'تم استبعاد $count ضيف متوقف عن الاستلام تلقائياً.';
  }

  @override
  String estimatedCostLabel(String cost) {
    return 'التكلفة التقديرية للإرسال: $cost';
  }

  @override
  String get wizardVenueDefaultPreviousBadge => 'من اختيارك السابق';

  @override
  String staffImportBatchLimitError(int maxCount) {
    return 'يمكنك استيراد ما يصل إلى $maxCount حساب موظف في الدفعة الواحدة.';
  }

  @override
  String get sendPassToRecipientWhatsAppBtn => 'إرسال عبر واتساب لضيف أو مضيف';

  @override
  String sendViaWhatsAppToHostBtn(String hostName) {
    return 'إرسال واتساب إلى $hostName';
  }

  @override
  String get pickWhatsAppRecipientTitle => 'إرسال عبر واتساب';

  @override
  String get pickWhatsAppRecipientSubtitle =>
      'اختر مضيفاً أو ضيفاً أو أدخل رقماً';

  @override
  String get whatsappDirectTextNotice =>
      'يفتح محادثة واتساب بتفاصيل الفعالية. استخدم مشاركة البطاقة أعلاه لإرفاق صورة الباركود.';

  @override
  String get customRecipientPhoneLabel => 'أو أدخل رقم الهاتف';

  @override
  String get sendWhatsAppNowBtn => 'فتح واتساب';

  @override
  String get directoryGuestsSectionTitle => 'الضيوف المسجلون';

  @override
  String get dangerZoneSectionTitle => 'منطقة الخطر';

  @override
  String get deleteMyAccountTitle => 'حذف حسابي';

  @override
  String get deleteMyAccountSubtitle =>
      'حذف مساحة العمل وجميع بياناتها نهائياً';

  @override
  String get deleteAccountScreenTitle => 'حذف الحساب';

  @override
  String get deleteAccountWarningTitle => 'سيتم حذف مساحة عملك بالكامل';

  @override
  String deleteAccountWarningBody(int graceDays) {
    return 'سيتم تسجيل خروج جميع الأجهزة فوراً، وإيقاف مساحة العمل وحذفها نهائياً بعد $graceDays أيام ما لم تقم بالإلغاء عبر تسجيل الدخول.';
  }

  @override
  String get deleteAccountImmediateWarningBody =>
      'سيتم تسجيل خروج جميع الأجهزة فوراً وحذف مساحة العمل نهائياً على الفور. لا يمكن التراجع عن هذا الإجراء.';

  @override
  String get deleteAccountImpactTitle => 'البيانات التي سيتم حذفها نهائياً';

  @override
  String deleteCountEvents(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count فعالية',
      many: '$count فعالية',
      few: '$count فعاليات',
      two: 'فعاليتان',
      one: 'فعالية واحدة',
      zero: 'لا توجد فعاليات',
    );
    return '$_temp0';
  }

  @override
  String deleteCountGuests(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count ضيف محفوظ',
      many: '$count ضيفاً محفوظاً',
      few: '$count ضيوف محفوظين',
      two: 'ضيفان محفوظان',
      one: 'ضيف واحد محفوظ',
      zero: 'لا يوجد ضيوف محفوظون',
    );
    return '$_temp0';
  }

  @override
  String deleteCountInvitations(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count دعوة',
      many: '$count دعوة',
      few: '$count دعوات',
      two: 'دعوتان',
      one: 'دعوة واحدة',
      zero: 'لا توجد دعوات فعاليات',
    );
    return '$_temp0';
  }

  @override
  String deleteCountVenues(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count قاعة',
      many: '$count قاعة',
      few: '$count قاعات',
      two: 'قاعتان',
      one: 'قاعة واحدة',
      zero: 'لا توجد قاعات',
    );
    return '$_temp0';
  }

  @override
  String deleteCountStaff(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count موظف',
      many: '$count موظفاً',
      few: '$count موظفين',
      two: 'موظفان',
      one: 'موظف واحد',
      zero: 'لا يوجد موظفون',
    );
    return '$_temp0';
  }

  @override
  String deleteCountCheckIns(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count سجل دخول',
      many: '$count سجل دخول',
      few: '$count سجلات دخول',
      two: 'سجلا دخول',
      one: 'سجل دخول واحد',
      zero: 'لا توجد سجلات دخول',
    );
    return '$_temp0';
  }

  @override
  String get deleteAccountLiveEventBlocker =>
      'توجد فعالية جارية حالياً. يرجى إنهاء الفعالية المباشرة قبل حذف حسابك.';

  @override
  String get exportGuestsCsvFirstBtn => 'تصدير قائمة الضيوف CSV أولاً';

  @override
  String get exportGuestsCsvDone => 'تم تصدير قائمة الضيوف';

  @override
  String get deleteAccountVerifyIdentityTitle => 'تأكيد الهوية';

  @override
  String get deleteAccountPasswordLabel => 'كلمة المرور الحالية';

  @override
  String get deleteAccountGoogleVerifyBtn => 'التحقق عبر Google';

  @override
  String get deleteAccountGoogleVerified => 'تم التحقق من حساب Google';

  @override
  String deleteAccountConfirmWordPrompt(String word) {
    return 'اكتب كلمة $word للتأكيد';
  }

  @override
  String get deleteAccountConfirmWordValue => 'حذف';

  @override
  String get deleteAccountUnderstandCheckbox =>
      'أدرك أنه سيتم حذف مساحة العمل وجميع البيانات نهائياً.';

  @override
  String get deleteAccountSubmitBtn => 'حذف حسابي نهائياً';

  @override
  String get deleteAccountConfirmDialogTitle => 'تأكيد حذف مساحة العمل';

  @override
  String get deleteAccountConfirmDialogBody =>
      'سيتم إنهاء جميع الجلسات النشطة فوراً. هل تريد المتابعة؟';

  @override
  String get deleteAccountSuccessSnack => 'تمت جدولة حذف الحساب';

  @override
  String get pendingDeletionScreenTitle => 'حذف الحساب مجدول';

  @override
  String get pendingDeletionHeadline => 'مساحة عملك مجدولة للحذف النهائي';

  @override
  String pendingDeletionScheduledDate(String date) {
    return 'موعد الحذف النهائي: $date';
  }

  @override
  String get pendingDeletionDescription =>
      'أعد التحقق من هويتك لإلغاء طلب الحذف واستعادة الوصول إلى مساحة عملك.';

  @override
  String get cancelDeletionRestoreBtn => 'إلغاء الحذف واستعادة الحساب';

  @override
  String get cancelDeletionGoogleBtn => 'إلغاء الحذف عبر Google';

  @override
  String get backToLoginBtn => 'العودة لتسجيل الدخول';

  @override
  String get workspaceUnavailableMessage =>
      'مساحة العمل غير متاحة حالياً. يرجى التواصل مع المنظم.';

  @override
  String get deletionCancelledSuccess =>
      'تم إلغاء حذف مساحة العمل. أهلاً بعودتك!';
}
