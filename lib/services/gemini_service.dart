import '../models/ai_chat_model.dart';
import 'api_client.dart';

/// Chat dengan Kami AI (Gemini) lewat REST API (`/api/ai/chat`).
class GeminiService {
  static final GeminiService _instance = GeminiService._internal();
  factory GeminiService() => _instance;
  GeminiService._internal();

  final ApiClient _api = ApiClient();

  /// Gemini butuh waktu lebih lama daripada endpoint biasa.
  static const Duration _aiTimeout = Duration(seconds: 60);

  Future<List<AiChatRecord>> getHistory({int limit = 50}) async {
    final res = await _api.get('/ai/chat', query: {'limit': '$limit'});
    final list = (res['data'] as List?) ?? const [];
    return list
        .map((e) => AiChatRecord.fromMap(e as Map<String, dynamic>))
        .toList();
  }

  Future<AiChatRecord> sendMessage(String message) async {
    final res = await _api.post(
      '/ai/chat',
      body: {'message': message},
      timeout: _aiTimeout,
    );
    return AiChatRecord.fromMap(res['data'] as Map<String, dynamic>);
  }

  Future<void> clearHistory() async {
    await _api.delete('/ai/chat');
  }
}
