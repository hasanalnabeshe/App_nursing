import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

const String _prefsKeyLocale = 'app_locale_code';

/// German is the default locale for the app, per product requirements.
const Locale defaultLocale = Locale('de');

const List<Locale> supportedLocales = [
  Locale('de'),
  Locale('en'),
  Locale('ar'),
];

/// Holds the user's chosen locale and persists it across app launches.
/// Falls back to [defaultLocale] (German) on first run.
class LocaleNotifier extends Notifier<Locale> {
  @override
  Locale build() {
    _restore();
    return defaultLocale;
  }

  Future<void> _restore() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefsKeyLocale);
    if (saved != null &&
        supportedLocales.any((locale) => locale.languageCode == saved)) {
      state = Locale(saved);
    }
  }

  Future<void> setLocale(Locale locale) async {
    state = locale;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_prefsKeyLocale, locale.languageCode);
  }
}

final localeProvider = NotifierProvider<LocaleNotifier, Locale>(
  LocaleNotifier.new,
);

bool isRtl(Locale locale) => locale.languageCode == 'ar';
