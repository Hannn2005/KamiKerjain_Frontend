/// Satu bubble pesan di layar Kami AI.
class AiChatMessage {
  final String id;
  final String text;
  final bool isUser;
  final DateTime time;

  AiChatMessage({
    required this.id,
    required this.text,
    required this.isUser,
    required this.time,
  });
}

/// Satu baris tabel `ai_chats` dari backend: pertanyaan user + balasan AI.
class AiChatRecord {
  final String id;
  final String sender;
  final String response;
  final DateTime createdAt;

  AiChatRecord({
    required this.id,
    required this.sender,
    required this.response,
    required this.createdAt,
  });

  factory AiChatRecord.fromMap(Map<String, dynamic> map) {
    return AiChatRecord(
      id: map['id'] ?? '',
      sender: map['sender'] ?? '',
      response: map['response'] ?? '',
      createdAt: DateTime.parse(map['createdAt']).toLocal(),
    );
  }

  /// Pecah jadi dua bubble: pesan user lalu balasan AI.
  List<AiChatMessage> toMessages() {
    return [
      AiChatMessage(id: '${id}_user', text: sender, isUser: true, time: createdAt),
      AiChatMessage(id: '${id}_ai', text: response, isUser: false, time: createdAt),
    ];
  }
}
