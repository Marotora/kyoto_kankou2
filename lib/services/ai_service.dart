// 例: lib/services/ai_service.dart (新しいファイル)

import 'package:google_generative_ai/google_generative_ai.dart';
import '../secrets.dart'; // Gemini APIキーをインポート

class AIService {
  final model = GenerativeModel(
    model: 'gemini-2.5-flash', // 高速でタスクに適したモデル
    apiKey: geminiApiKey,
  );

  // 観光スポットの説明をAIに生成させる関数
  Future<String> generateSpotSummary(String spotName) async {
    // 重要なのは「簡潔に分かりやすく」という指示（プロンプト）
    final prompt = """
    あなたは京都観光のエキスパートです。以下の観光スポットについて、
    一般観光客に向けて「誰でも」「簡潔に」「分かりやすく」3行以内のテキストで解説してください。
    専門用語は使わず、そのスポットの最も魅力的なポイント、または歴史的背景を必ず含めてください。
    提案内容は、**徒歩で巡る**京都観光を前提としてください。公共交通機関や車の情報は不要です。
    
    観光スポット名: $spotName
    """;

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
