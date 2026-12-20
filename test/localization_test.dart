import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:cherai_tourism_connect/core/localization/app_localizations.dart';

void main() {
  test('English catalogue is used by default', () {
    const l10n = AppLocalizations(Locale('en'));

    expect(l10n.isMalayalam, isFalse);
    expect(l10n.tr('nav.home'), 'Home');
    expect(l10n.tr('auth.forgotPassword'), 'Forgot Password?');
  });

  test('Malayalam locale returns real Malayalam strings', () {
    const l10n = AppLocalizations(Locale('ml'));

    expect(l10n.isMalayalam, isTrue);
    expect(l10n.tr('nav.home'), 'ഹോം');
    expect(l10n.tr('settings.malayalam'), 'മലയാളം');
    expect(l10n.tr('help.title'), 'സഹായ കേന്ദ്രം');
  });

  test('every English key has a non-empty Malayalam translation', () {
    const ml = AppLocalizations(Locale('ml'));

    for (final key in AppLocalizations.keys) {
      expect(ml.tr(key).trim(), isNotEmpty, reason: key);
    }
  });

  test('unknown keys fall back to the key itself', () {
    const l10n = AppLocalizations(Locale('en'));

    expect(l10n.tr('missing.key'), 'missing.key');
  });

  test('delegate supports English and Malayalam only', () {
    const delegate = AppLocalizations.delegate;

    expect(delegate.isSupported(const Locale('en')), isTrue);
    expect(delegate.isSupported(const Locale('ml')), isTrue);
    expect(delegate.isSupported(const Locale('ta')), isFalse);
  });
}
