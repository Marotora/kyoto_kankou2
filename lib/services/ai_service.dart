// 例: lib/services/ai_service.dart (新しいファイル)
import 'package:kyoto_tourism_app/services/language_manager.dart';
import 'package:google_generative_ai/google_generative_ai.dart';
import '../secrets.dart'; // Gemini APIキーをインポート


class AIService {
  final model = GenerativeModel(
    model: 'gemini-2.5-flash', // 高速でタスクに適したモデル
    apiKey: geminiApiKey,
  );

  // 観光スポットの説明をAIに生成させる関数
  Future<String> generateSpotSummary(String spotName, String language) async {
  
  // プロンプト内で language 変数を使用するように変更
  final prompt = """
  あなたは京都観光のエキスパートです。
  観光スポット「$spotName」について、$language で簡潔に解説してください。

  制約事項:
  - 観光客が歩きながら読むので、**3文以内の非常に簡潔な内容**にしてください。
  - その場所の最大の魅力（歴史や見どころ）を強調してください。
  - 箇条書きや長い挨拶は不要です。
  """;

  // ... (Gemini APIの呼び出し)


    try {
      final response = await model.generateContent([
        Content.text(prompt),
      ]);
      
      // 改行や不要な空白を除去して返す
      return response.text?.trim() ?? "解説を生成できませんでした。";
      
    } catch (e) {
      print("Gemini API エラー: $e");
      return "AIによる解説の取得中にエラーが発生しました。";
    }
  }
}
