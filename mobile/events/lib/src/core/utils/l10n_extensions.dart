import 'package:flutter/widgets.dart';

import '../../../l10n/app_localizations.dart';

/// Extension providing ergonomic [AppLocalizations] access directly on [BuildContext].
/// Defined outside the generated l10n files so it is never overwritten by flutter gen-l10n.
extension AppLocalizationsX on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this)!;
}

/// Introductions & value propositions getters on [AppLocalizations].
extension IntroLocalizationsX on AppLocalizations {
  String get intro1Title =>
      localeName.startsWith('ar') ? 'نظّم فعالياتك من مكان واحد' : 'Run every event from one place';

  String get intro1Subtitle =>
      localeName.startsWith('ar')
          ? 'الصالات والضيوف والدعوات، كلها من هاتفك.'
          : 'Venues, guests and invitations, all from your phone.';

  String get intro2Title =>
      localeName.startsWith('ar') ? 'ادعُ ضيوفك عبر واتساب' : 'Invite guests on WhatsApp';

  String get intro2Subtitle =>
      localeName.startsWith('ar')
          ? 'أرسل دعوات شخصية واستلم التأكيدات مع تذكرة QR.'
          : 'Send personal invitations and get RSVPs with a QR ticket.';

  String get intro3Title =>
      localeName.startsWith('ar') ? 'استقبال سريع حتى بدون إنترنت' : 'Fast check-in, even offline';

  String get intro3Subtitle =>
      localeName.startsWith('ar')
          ? 'امسح رموز QR عند البوابة، وتتم المزامنة عند عودة الاتصال.'
          : 'Scan QR codes at the gate. Everything syncs when you\'re back online.';

  String get skip => localeName.startsWith('ar') ? 'تخطي' : 'Skip';

  String get alreadyHaveAccount =>
      localeName.startsWith('ar') ? 'لدي حساب بالفعل' : 'I already have an account';
}

