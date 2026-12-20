import 'package:material_ui/material_ui.dart';

/// Lightweight in-app localization.
///
/// The app only ships two languages, so a typed key/value catalogue is simpler
/// than generated ARB files while still giving real Malayalam translations at
/// runtime (including for Material widgets through `flutter_localizations`).
class AppLocalizations {
  const AppLocalizations(this.locale);

  final Locale locale;

  static const supportedLocales = <Locale>[
    Locale('en'),
    Locale('ml'),
  ];

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        const AppLocalizations(Locale('en'));
  }

  bool get isMalayalam => locale.languageCode == 'ml';

  /// All translation keys, useful for completeness tests.
  static Iterable<String> get keys => _english.keys;

  String tr(String key) {
    final catalogue = isMalayalam ? _malayalam : _english;
    return catalogue[key] ?? _english[key] ?? key;
  }

  static const Map<String, String> _english = {
    'app.name': 'Cherai Tourism Connect',
    'app.tagline': 'One Community. One Identity. One Voice.',
    'common.retry': 'Retry',
    'common.cancel': 'Cancel',
    'common.save': 'Save Changes',
    'common.search': 'Search',
    'common.refresh': 'Refresh',
    'common.submit': 'Submit',
    'common.sending': 'Sending…',
    'nav.home': 'Home',
    'nav.events': 'Events',
    'nav.belong': 'BELONG',
    'nav.notices': 'Notices',
    'nav.more': 'More',
    'auth.login': 'Login',
    'auth.signIn': 'Sign In',
    'auth.mobile': 'Mobile Number',
    'auth.password': 'Password',
    'auth.rememberMe': 'Keep me signed in',
    'auth.forgotPassword': 'Forgot Password?',
    'auth.activateAccount': 'Activate Account',
    'auth.firstTimeLogin': 'First Time Login',
    'auth.sendOtp': 'Send OTP',
    'auth.otp': 'OTP',
    'auth.newPassword': 'New Password',
    'auth.confirmPassword': 'Confirm Password',
    'auth.resetPassword': 'Reset Password',
    'auth.logout': 'Logout',
    'dashboard.welcome': 'Welcome',
    'more.title': 'More',
    'more.notices': 'Notices',
    'more.documents': 'Documents',
    'more.voice': 'Voice of Cherai',
    'more.helpDesk': 'Help Desk',
    'more.directory': 'Directory',
    'more.profile': 'My Profile',
    'more.contacts': 'Important Contacts',
    'more.gallery': 'Gallery',
    'more.settings': 'Settings',
    'settings.title': 'Settings',
    'settings.language': 'Language',
    'settings.english': 'English',
    'settings.malayalam': 'Malayalam',
    'settings.notifications': 'Push Notifications',
    'settings.notificationsSubtitle': 'Receive notices and event alerts',
    'settings.biometric': 'Biometric Login',
    'settings.biometricSubtitle': 'Use fingerprint or face unlock',
    'settings.keepSignedIn': 'Keep Me Signed In',
    'settings.keepSignedInSubtitle': 'Stay signed in on this device',
    'settings.about': 'About',
    'settings.aboutSubtitle': 'Cherai Tourism Connect v1.0.0',
    'settings.saved': 'Settings saved',
    'directory.title': 'Member Directory',
    'directory.searchHint': 'Search members, properties or roles...',
    'help.title': 'Help Desk & Support',
    'help.subject': 'Subject',
    'help.message': 'Describe your issue',
    'help.category': 'Category',
    'help.submit': 'Submit Ticket',
    'help.sent': 'Support ticket submitted. Our team will contact you.',
    'gallery.title': 'Gallery',
    'forbidden.title': 'Access Restricted',
    'forbidden.message':
        'Your role does not have permission to open this section.',
    'forbidden.backHome': 'Back to Dashboard',
  };

  static const Map<String, String> _malayalam = {
    'app.name': 'ചേരായ് ടൂറിസം കണക്ട്',
    'app.tagline': 'ഒരു സമൂഹം. ഒരു അടയാളം. ഒരു ശബ്ദം.',
    'common.retry': 'വീണ്ടും ശ്രമിക്കുക',
    'common.cancel': 'റദ്ദാക്കുക',
    'common.save': 'മാറ്റങ്ങൾ സേവ് ചെയ്യുക',
    'common.search': 'തിരയുക',
    'common.refresh': 'പുതുക്കുക',
    'common.submit': 'സമർപ്പിക്കുക',
    'common.sending': 'അയക്കുന്നു…',
    'nav.home': 'ഹോം',
    'nav.events': 'പരിപാടികൾ',
    'nav.belong': 'ബിലോംഗ്',
    'nav.notices': 'അറിയിപ്പുകൾ',
    'nav.more': 'കൂടുതൽ',
    'auth.login': 'ലോഗിൻ',
    'auth.signIn': 'സൈൻ ഇൻ',
    'auth.mobile': 'മൊബൈൽ നമ്പർ',
    'auth.password': 'പാസ്‌വേഡ്',
    'auth.rememberMe': 'ഓർമ്മയിൽ സൂക്ഷിക്കുക',
    'auth.forgotPassword': 'പാസ്‌വേഡ് മറന്നോ?',
    'auth.activateAccount': 'അക്കൗണ്ട് സജീവമാക്കുക',
    'auth.firstTimeLogin': 'ആദ്യ ലോഗിൻ',
    'auth.sendOtp': 'OTP അയക്കുക',
    'auth.otp': 'OTP',
    'auth.newPassword': 'പുതിയ പാസ്‌വേഡ്',
    'auth.confirmPassword': 'പാസ്‌വേഡ് സ്ഥിരീകരിക്കുക',
    'auth.resetPassword': 'പാസ്‌വേഡ് പുനഃസ്ഥാപിക്കുക',
    'auth.logout': 'ലോഗ് ഔട്ട്',
    'dashboard.welcome': 'സ്വാഗതം',
    'more.title': 'കൂടുതൽ',
    'more.notices': 'അറിയിപ്പുകൾ',
    'more.documents': 'രേഖകൾ',
    'more.voice': 'വോയ്സ് ഓഫ് ചേരായ്',
    'more.helpDesk': 'സഹായ കേന്ദ്രം',
    'more.directory': 'ഡയറക്ടറി',
    'more.profile': 'എന്റെ പ്രൊഫൈൽ',
    'more.contacts': 'പ്രധാന കോൺടാക്റ്റുകൾ',
    'more.gallery': 'ഗാലറി',
    'more.settings': 'ക്രമീകരണങ്ങൾ',
    'settings.title': 'ക്രമീകരണങ്ങൾ',
    'settings.language': 'ഭാഷ',
    'settings.english': 'ഇംഗ്ലീഷ്',
    'settings.malayalam': 'മലയാളം',
    'settings.notifications': 'പുഷ് നോട്ടിഫിക്കേഷനുകൾ',
    'settings.notificationsSubtitle': 'അറിയിപ്പുകളും പരിപാടി മുന്നറിയിപ്പുകളും ലഭിക്കുക',
    'settings.biometric': 'ബയോമെട്രിക് ലോഗിൻ',
    'settings.biometricSubtitle': 'ഫിംഗർപ്രിന്റ് അല്ലെങ്കിൽ ഫേസ് അൺലോക്ക് ഉപയോഗിക്കുക',
    'settings.keepSignedIn': 'സൈൻ ഇൻ നിലനിർത്തുക',
    'settings.keepSignedInSubtitle': 'ഈ ഉപകരണത്തിൽ സൈൻ ഇൻ ചെയ്തിരിക്കുക',
    'settings.about': 'വിവരങ്ങൾ',
    'settings.aboutSubtitle': 'ചേരായ് ടൂറിസം കണക്ട് v1.0.0',
    'settings.saved': 'ക്രമീകരണങ്ങൾ സേവ് ചെയ്തു',
    'directory.title': 'അംഗ ഡയറക്ടറി',
    'directory.searchHint': 'അംഗങ്ങൾ, പ്രോപ്പർട്ടികൾ അല്ലെങ്കിൽ റോളുകൾ തിരയുക...',
    'help.title': 'സഹായ കേന്ദ്രം',
    'help.subject': 'വിഷയം',
    'help.message': 'നിങ്ങളുടെ പ്രശ്നം വിവരിക്കുക',
    'help.category': 'വിഭാഗം',
    'help.submit': 'ടിക്കറ്റ് സമർപ്പിക്കുക',
    'help.sent': 'സഹായ ടിക്കറ്റ് സമർപ്പിച്ചു. ഞങ്ങളുടെ ടീം നിങ്ങളെ ബന്ധപ്പെടും.',
    'gallery.title': 'ഗാലറി',
    'forbidden.title': 'പ്രവേശനം നിരോധിച്ചു',
    'forbidden.message':
        'ഈ വിഭാഗം തുറക്കാൻ നിങ്ങളുടെ റോളിന് അനുമതിയില്ല.',
    'forbidden.backHome': 'ഡാഷ്ബോർഡിലേക്ക് മടങ്ങുക',
  };
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) {
    return AppLocalizations.supportedLocales
        .any((supported) => supported.languageCode == locale.languageCode);
  }

  @override
  Future<AppLocalizations> load(Locale locale) async {
    return AppLocalizations(locale);
  }

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}
