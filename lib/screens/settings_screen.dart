// lib/screens/settings_screen.dart (新規作成)

import 'package:flutter/material.dart';
import 'package:kyoto_tourism_app/l10n/app_localizations.dart';

class SettingsScreen extends StatelessWidget {
  final Function(Locale) onLanguageChange;

  const SettingsScreen({required this.onLanguageChange, super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    
    // 現在の言語コードを取得
    final currentLocaleCode = Localizations.localeOf(context).languageCode;
    
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settingsTitle), // ⚙️ 国際化テキストを使用
        backgroundColor: Colors.teal,
      ),
      body: ListView(
        children: [
          // 言語設定セクション
          ListTile(
            title: Text(l10n.languageSetting), // l10n.languageSetting は ARBファイルで定義してください
            trailing: DropdownButton<Locale>(
              value: Locale(currentLocaleCode),
              onChanged: (Locale? newLocale) {
                if (newLocale != null) {
                  onLanguageChange(newLocale); // 選択された言語を main.dart に通知
                }
              },
              items: const [
                // 日本語
                DropdownMenuItem(
                  value: Locale('ja'),
                  child: Text('日本語'),
                ),
                // 英語
                DropdownMenuItem(
                  value: Locale('en'),
                  child: Text('English'),
                ),
              ],
            ),
          ),
          const Divider(),
          // その他の設定項目...
        ],
      ),
    );
  }
}
