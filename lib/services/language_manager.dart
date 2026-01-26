import 'package:flutter/material.dart';

class LanguageManager {
  // アプリ全体の言語状態を管理
  static final ValueNotifier<Locale> localeNotifier = ValueNotifier(const Locale('ja'));

  static void updateLocale(String langCode) {
    localeNotifier.value = Locale(langCode);
  }

  // AIに渡すための言語名を取得する便利なメソッド
  static String get aiLanguageName {
    switch (localeNotifier.value.languageCode) {
      case 'en': return "English";
      case 'zh': return "Chinese (Simplified)";
      case 'ko': return "Korean";
      default: return "Japanese";
    }
  }
}
