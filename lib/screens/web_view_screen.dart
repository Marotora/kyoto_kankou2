import 'package:flutter/material.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart' as wv;
import 'package:flutter/services.dart' show rootBundle;
import 'dart:convert';
import 'dart:async';

class WebViewScreen extends StatefulWidget {
  final String assetPath; // assets/style.html のようなパスを受け取る

  const WebViewScreen({required this.assetPath, super.key});

  @override
  State<WebViewScreen> createState() => _WebViewScreenState();
}

class _WebViewScreenState extends State<WebViewScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;

  // lib/screens/web_view_screen.dart の _WebViewScreenState クラス内

// lib/screens/web_view_screen.dart の _WebViewScreenState クラス内

@override
void initState() {
  super.initState();

  // 1. WebViewController の初期化
  final controller = WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..setBackgroundColor(const Color(0x00000000))
    ..setNavigationDelegate(
      NavigationDelegate(
        onPageFinished: (String url) {
          setState(() {
            _isLoading = false;
          });
        },
      ),
    );

  // 2. Geolocation 権限の許可設定 (Androidのみ)
  final platformController = controller.platform;

  // if (platformController is AndroidWebViewController) {
  //   // ★★★ 修正箇所: wv. をつけて型と値を明示的に指定する ★★★
  //   platformController.setPermissionsRequestHandlers(
  //     <wv.PermissionResourceType, wv.PermissionRequestHandler>{
  //       // Geolocationが要求された場合、常に許可を返す
  //       wv.PermissionResourceType.geolocation: (request) async {
  //         request.grant();
  //       },
  //     },
  //   );
  // }
  
  // 3. コントローラーを State 変数に格納し、HTMLをロード
  _controller = controller;
  _loadLocalHtml();
}

  // ローカルのHTMLファイルを読み込み、Webビューにロードする
  Future<void> _loadLocalHtml() async {
    // 1. アセットからHTMLの内容を文字列として取得
    final htmlContent = await rootBundle.loadString(widget.assetPath);
    
    // 2. HTMLの内容をBase64エンコードし、Webビューにロード
    // Base64エンコードすることで、Webビューがローカルファイルを正しく解釈できます。
    final encodedHtml = base64Encode(const Utf8Codec().encode(htmlContent));
    _controller.loadRequest(Uri.parse('data:text/html;base64,$encodedHtml'));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('観光地マップ'),
        backgroundColor: Colors.teal,
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(), // 読み込み中のインジケータ
            ),
        ],
      ),
    );
  }
}
