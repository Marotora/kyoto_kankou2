// lib/screens/settings_screen.dart

import 'package:flutter/material.dart';
import 'package:kyoto_tourism_app/l10n/app_localizations.dart';
// 🌟 以下のインポートを必ず追加してください
import 'package:kyoto_tourism_app/services/language_manager.dart'; 

class SettingsScreen extends StatelessWidget {
  // 🌟 main.dart側でValueListenableBuilderを使うなら、このコールバックは削除してもOKです
  // const SettingsScreen({required this.onLanguageChange, super.key});
  
  const SettingsScreen({super.key}); // シンプルなコンストラクタに変更

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    
    return Scaffold(
      appBar: AppBar(
        title: Text(l10n.settingsTitle),
        backgroundColor: Colors.teal,
      ),
      body: ListView(
        children: [
          ListTile(
            title: const Text('Language / 言語'),
            trailing: DropdownButton<String>(
              // 現在表示中の言語コードを反映
              value: Localizations.localeOf(context).languageCode,
              items: const [
                DropdownMenuItem(value: 'ja', child: Text('日本語')),
                DropdownMenuItem(value: 'en', child: Text('English')),
                DropdownMenuItem(value: 'zh', child: Text('中文')),
                DropdownMenuItem(value: 'ko', child: Text('한국어')),
              ],
              onChanged: (String? newValue) {
                if (newValue != null) {
                  // 🌟 LanguageManagerを通じてアプリ全体の言語を更新
                  LanguageManager.updateLocale(newValue);
                }
              },
            ),
          ),
          const Divider(),
        ],
      ),
    );
  }
}
