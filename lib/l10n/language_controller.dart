import 'dart:ui';

import 'package:flutter/foundation.dart';

class LanguageController extends ChangeNotifier {
  Locale _locale = const Locale('en');

  Locale get locale => _locale;

  bool get isUrdu => _locale.languageCode == 'ur';

  void setLocale(Locale locale) {
    if (_locale.languageCode == locale.languageCode) {
      return;
    }
    _locale = locale;
    notifyListeners();
  }

  void setEnglish() => setLocale(const Locale('en'));

  void setUrdu() => setLocale(const Locale('ur'));
}
