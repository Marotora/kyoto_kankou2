// lib/main.dart 決定版
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:kyoto_tourism_app/l10n/app_localizations.dart'; 
import 'package:kyoto_tourism_app/services/language_manager.dart'; // 🌟 必須
import 'firebase_options.dart';
import 'screens/map_screen.dart';
import 'screens/ar_screen.dart';
import 'screens/settings_screen.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:csv/csv.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(const MyKyotoApp());
}

class MyKyotoApp extends StatelessWidget {
  const MyKyotoApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<Locale>(
      valueListenable: LanguageManager.localeNotifier,
      builder: (context, locale, child) {
        return MaterialApp(
          locale: locale,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: const [
          Locale('ja', ''), // 日本語
          Locale('en', ''), // 英語
          Locale('zh', ''), // 中国語 🌟追加
          Locale('ko', ''), // 韓国語 🌟追加
        ],
          theme: ThemeData(primarySwatch: Colors.teal),
          home: const MainAppWrapper(),
        );
      },
    );
  }
}

class MainAppWrapper extends StatefulWidget {
  const MainAppWrapper({super.key});

  @override
  State<MainAppWrapper> createState() => _MainAppWrapperState();
}

class _MainAppWrapperState extends State<MainAppWrapper> {
  int _selectedIndex = 0;

  @override
  Widget build(BuildContext context) {
    final List<Widget> _widgetOptions = <Widget>[
      const Center(child: Text("Home")), // 必要に応じて書き換え
      const MapScreen(), 
      const ARScreen(), 
      const SettingsScreen(), // 🌟 引数なし
    ];
    
    final l10n = AppLocalizations.of(context)!;
    
    return Scaffold(
      body: _widgetOptions[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: (index) => setState(() => _selectedIndex = index),
        type: BottomNavigationBarType.fixed,
        items: [
          BottomNavigationBarItem(icon: const Icon(Icons.home), label: l10n.homeTitle),
          BottomNavigationBarItem(icon: const Icon(Icons.map), label: l10n.mapTitle),
          BottomNavigationBarItem(icon: const Icon(Icons.camera_alt), label: l10n.arGuideTitle),
          BottomNavigationBarItem(icon: const Icon(Icons.settings), label: l10n.settingsTitle),
        ],
      ),
    );
  }
}
