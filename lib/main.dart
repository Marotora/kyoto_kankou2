// lib/main.dart
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart'; // ロケール保存用
import 'package:flutter_localizations/flutter_localizations.dart'; // i18n標準デリゲート

// ⚠️ プロジェクト名/l10n/ の形式でインポート (生成されたファイルパスに依存)
import 'package:kyoto_tourism_app/l10n/app_localizations.dart'; 

import 'firebase_options.dart';
import 'screens/map_screen.dart';
import 'screens/ar_screen.dart';
import 'screens/settings_screen.dart'; // 設定画面のインポート

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MyKyotoApp());
}

// ------------------------------------------
// 🔥 ロケール管理とFirebase初期化を行うルートウィジェット
// ------------------------------------------
class MyKyotoApp extends StatefulWidget {
  const MyKyotoApp({super.key});

  @override
  State<MyKyotoApp> createState() => _MyKyotoAppState();
}

class _MyKyotoAppState extends State<MyKyotoApp> {
  final Future<FirebaseApp> _initialization = Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  // 1. 現在のロケールを保持する State 変数
  Locale? _locale; 
  bool _initialized = false; // Firebaseとロケールロードの完了フラグ

  @override
  void initState() {
    super.initState();
    _loadSavedLocale(); 
  }

  // 2. shared_preferencesから保存されたロケールをロードする
  Future<void> _loadSavedLocale() async {
    final prefs = await SharedPreferences.getInstance();
    final String? languageCode = prefs.getString('languageCode');
    
    if (languageCode != null) {
      _locale = Locale(languageCode);
    }
    setState(() {
      _initialized = true; // ロード完了
    });
  }

  // 3. ロケールを変更し、shared_preferencesに保存するコールバック関数
  void _changeLanguage(Locale locale) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('languageCode', locale.languageCode);
    setState(() {
      _locale = locale;
    });
  }

  @override
  Widget build(BuildContext context) {
    // FutureBuilderでFirebaseの初期化を待つ
    return FutureBuilder(
      future: _initialization,
      builder: (context, snapshot) {
        // Firebase初期化エラー処理
        if (snapshot.hasError) {
          return const Center(child: Text("Firebaseの初期化に失敗しました"));
        }

        // 完了処理: Firebase初期化とロケールロードの両方が完了したらメインアプリを返す
        if (snapshot.connectionState == ConnectionState.done && _initialized) {
          return MaterialApp(
            title: '京都市観光案内アプリ',
            theme: ThemeData(
              primarySwatch: Colors.teal,
              visualDensity: VisualDensity.adaptivePlatformDensity,
            ),
            locale: _locale, // ✅ Stateで管理されているロケールを使用
            
            // ✅ MainAppWrapper に言語変更用のコールバックを渡す
            home: MainAppWrapper(onLanguageChange: _changeLanguage), 
            
            // i18n の設定
            localizationsDelegates: [
              AppLocalizations.delegate, // あなたのl10nデリゲート
               GlobalMaterialLocalizations.delegate,
               GlobalWidgetsLocalizations.delegate,
               GlobalCupertinoLocalizations.delegate,
            ],
            supportedLocales: const [
              Locale('ja', ''), // 日本語
              Locale('en', ''), // 英語
            ],
          );
        }

        // ロード中
        return const Center(child: CircularProgressIndicator());
      },
    );
  }
}

// ------------------------------------------
// 🗺️ タブバーを持つメインのラッパーウィジェット
// ------------------------------------------
class MainAppWrapper extends StatefulWidget {
  final Function(Locale) onLanguageChange; // ✅ コールバック関数を受け取る

  const MainAppWrapper({required this.onLanguageChange, super.key});

  @override
  State<MainAppWrapper> createState() => _MainAppWrapperState();
}

class _MainAppWrapperState extends State<MainAppWrapper> {
  int _selectedIndex = 0;

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    // 画面のリストを build メソッド内で定義し、コールバックを渡せるようにする
    final List<Widget> _widgetOptions = <Widget>[
      Text(AppLocalizations.of(context)!.homeTitle), // 国際化
      const MapScreen(), 
      const ARScreen(), 
      // ✅ SettingsScreen に言語変更用のコールバックを渡す
      SettingsScreen(onLanguageChange: widget.onLanguageChange), 
    ];
    
    // 国際化テキストを取得
    final l10n = AppLocalizations.of(context)!;
    
    return Scaffold(
      body: Center(
        child: _widgetOptions.elementAt(_selectedIndex),
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: const Icon(Icons.home),
            label: l10n.homeTitle, // ✅ 国際化テキスト
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.map),
            label: l10n.mapTitle, // ✅ 国際化テキスト
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.camera_alt),
            label: l10n.arGuideTitle, // ✅ 国際化テキスト
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.settings),
            label: l10n.settingsTitle, // ✅ 国際化テキスト
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Colors.teal[800],
        unselectedItemColor: Colors.grey,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,
      ),
    );
  }
}
