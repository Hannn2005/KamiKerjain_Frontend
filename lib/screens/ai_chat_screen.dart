import 'package:flutter/material.dart';
import 'package:flutter_markdown_plus/flutter_markdown_plus.dart';
import '../models/ai_chat_model.dart';
import '../services/api_client.dart';
import '../services/gemini_service.dart';
import '../utils/colors.dart';
import '../utils/helpers.dart';

class AiChatScreen extends StatefulWidget {
  const AiChatScreen({super.key});

  @override
  State<AiChatScreen> createState() => _AiChatScreenState();
}

class _AiChatScreenState extends State<AiChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  List<AiChatMessage> _messages = [];
  bool _isLoading = true;
  bool _isSending = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _loadHistory() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });
    try {
      final records = await GeminiService().getHistory();
      if (!mounted) return;
      setState(() {
        _messages = records.expand((r) => r.toMessages()).toList();
        _isLoading = false;
      });
      _scrollToBottom(animated: false);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _isLoading = false;
      });
    }
  }

  void _scrollToBottom({bool animated = true}) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      final max = _scrollController.position.maxScrollExtent;
      if (animated) {
        _scrollController.animateTo(
          max,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      } else {
        _scrollController.jumpTo(max);
      }
    });
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty || _isSending) return;

    // Tampilkan pesan user lebih dulu, balasan AI menyusul.
    final pending = AiChatMessage(
      id: 'pending_${DateTime.now().millisecondsSinceEpoch}',
      text: text,
      isUser: true,
      time: DateTime.now(),
    );
    _messageController.clear();
    setState(() {
      _messages = [..._messages, pending];
      _isSending = true;
    });
    _scrollToBottom();

    try {
      final record = await GeminiService().sendMessage(text);
      if (!mounted) return;
      setState(() {
        // Ganti bubble sementara dengan data dari server.
        _messages = [
          ..._messages.where((m) => m.id != pending.id),
          ...record.toMessages(),
        ];
        _isSending = false;
      });
      _scrollToBottom();
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _messages = _messages.where((m) => m.id != pending.id).toList();
        _isSending = false;
      });
      // Kembalikan teks agar user bisa kirim ulang.
      _messageController.text = text;
      _messageController.selection = TextSelection.fromPosition(
        TextPosition(offset: text.length),
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: Colors.red),
      );
    }
  }

  Future<void> _confirmClearHistory() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Hapus riwayat chat?'),
        content: const Text('Semua percakapan dengan Kami AI akan dihapus.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Batal'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text(
              'Hapus',
              style: TextStyle(color: AppColors.merahError),
            ),
          ),
        ],
      ),
    );
    if (confirmed != true) return;

    try {
      await GeminiService().clearHistory();
      if (!mounted) return;
      setState(() => _messages = []);
    } on ApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: Colors.red),
      );
    }
  }

  void _selectSuggestion(String text) {
    _messageController.text = text;
    _messageController.selection = TextSelection.fromPosition(
      TextPosition(offset: _messageController.text.length),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.abuMuda,
      appBar: AppBar(
        backgroundColor: AppColors.biruNavy,
        elevation: 0,
        centerTitle: true,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text(
          'KamiKerjain AI Assistant',
          style: TextStyle(
            color: Colors.white,
            fontSize: 20,
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          if (_messages.isNotEmpty)
            IconButton(
              tooltip: 'Hapus riwayat',
              icon: const Icon(Icons.delete_outline),
              onPressed: _isSending ? null : _confirmClearHistory,
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _isLoading
                ? const Center(child: CircularProgressIndicator())
                : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 24),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(_error!, textAlign: TextAlign.center),
                          const SizedBox(height: 8),
                          TextButton(
                            onPressed: _loadHistory,
                            child: const Text('Coba lagi'),
                          ),
                        ],
                      ),
                    ),
                  )
                : _messages.isEmpty
                ? _buildWelcome()
                : _buildMessageList(),
          ),
          _buildInput(),
        ],
      ),
    );
  }

  // =========================
  // WELCOME (belum ada chat)
  // =========================

  Widget _buildWelcome() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 30, 20, 20),
      child: Column(
        children: [
          _buildAiAvatar(size: 72, iconSize: 36, borderWidth: 3),
          const SizedBox(height: 24),
          const Text(
            'KamiKerjain AI Assistant',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              color: AppColors.biruNavy,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'Ada yang bisa saya bantu?',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 14, color: AppColors.abuText),
          ),
          const SizedBox(height: 28),
          const Align(
            alignment: Alignment.centerLeft,
            child: Text(
              'Coba tanyakan sesuatu',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 12),
          _suggestionCard(
            icon: Icons.search,
            title: 'Cari jasa',
            subtitle: 'Bantu saya mencari jasa',
            onTap: () => _selectSuggestion('Bantu saya mencari jasa'),
          ),
          const SizedBox(height: 10),
          _suggestionCard(
            icon: Icons.recommend,
            title: 'Rekomendasi jasa',
            subtitle: 'Berikan rekomendasi jasa',
            onTap: () => _selectSuggestion('Berikan rekomendasi jasa'),
          ),
          const SizedBox(height: 10),
          _suggestionCard(
            icon: Icons.help_outline,
            title: 'Butuh bantuan',
            subtitle: 'Saya membutuhkan bantuan',
            onTap: () => _selectSuggestion('Saya membutuhkan bantuan'),
          ),
        ],
      ),
    );
  }

  // =========================
  // DAFTAR PESAN
  // =========================

  Widget _buildMessageList() {
    final itemCount = _messages.length + (_isSending ? 1 : 0);

    return ListView.builder(
      controller: _scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: itemCount,
      itemBuilder: (context, index) {
        if (index == _messages.length) return _buildTypingIndicator();
        return _buildBubble(_messages[index]);
      },
    );
  }

  Widget _buildAiAvatar({
    double size = 32,
    double iconSize = 17,
    double borderWidth = 2,
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: Colors.white,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.kuningLogo, width: borderWidth),
      ),
      child: Icon(
        Icons.auto_awesome,
        color: AppColors.biruNavy,
        size: iconSize,
      ),
    );
  }

  Widget _buildBubble(AiChatMessage msg) {
    final isMe = msg.isUser;
    final maxWidth = MediaQuery.of(context).size.width * 0.74;

    final bubble = Container(
      constraints: BoxConstraints(maxWidth: maxWidth),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: isMe ? AppColors.biruNavy : Colors.white,
        borderRadius: BorderRadius.circular(16).copyWith(
          bottomRight: isMe ? const Radius.circular(0) : null,
          bottomLeft: !isMe ? const Radius.circular(0) : null,
        ),
        border: isMe ? null : Border.all(color: const Color(0xFFE0E0E0)),
      ),
      child: Column(
        crossAxisAlignment: isMe
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          isMe
              ? SelectableText(
                  msg.text,
                  style: const TextStyle(color: Colors.white, height: 1.4),
                )
              : MarkdownBody(
                  data: msg.text,
                  selectable: true,
                  styleSheet: MarkdownStyleSheet(
                    p: const TextStyle(color: Colors.black87, height: 1.4),
                    strong: const TextStyle(
                      color: Colors.black87,
                      fontWeight: FontWeight.bold,
                    ),
                    listBullet: const TextStyle(color: Colors.black87),
                  ),
                ),
          const SizedBox(height: 4),
          Text(
            formatWaktuChat(msg.time),
            style: TextStyle(
              fontSize: 10,
              color: isMe ? Colors.white70 : AppColors.abuText,
            ),
          ),
        ],
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        mainAxisAlignment: isMe
            ? MainAxisAlignment.end
            : MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          if (!isMe) ...[_buildAiAvatar(), const SizedBox(width: 8)],
          Flexible(child: bubble),
        ],
      ),
    );
  }

  Widget _buildTypingIndicator() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          _buildAiAvatar(),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16)
                  .copyWith(bottomLeft: const Radius.circular(0)),
              border: Border.all(color: const Color(0xFFE0E0E0)),
            ),
            child: const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: AppColors.biruNavy,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // =========================
  // INPUT PESAN
  // =========================

  Widget _buildInput() {
    return Container(
      padding: const EdgeInsets.all(8),
      color: Colors.white,
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _messageController,
                enabled: !_isSending,
                maxLength: 1000,
                textInputAction: TextInputAction.send,
                onSubmitted: (_) => _sendMessage(),
                decoration: InputDecoration(
                  hintText: 'Tulis pesan...',
                  counterText: '',
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(24),
                    borderSide: BorderSide.none,
                  ),
                  filled: true,
                  fillColor: AppColors.abuMuda,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 8,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            CircleAvatar(
              backgroundColor: _isSending
                  ? AppColors.abuText
                  : AppColors.kuningLogo,
              child: IconButton(
                icon: const Icon(Icons.send, color: Colors.white),
                onPressed: _isSending ? null : _sendMessage,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // =========================
  // KARTU SARAN
  // =========================

  Widget _suggestionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: const Color(0xFFE0E0E0)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 5,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 45,
              height: 45,
              decoration: BoxDecoration(
                color: AppColors.kuningLogo,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: AppColors.biruNavy, size: 23),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: Colors.black,
                    ),
                  ),
                  const SizedBox(height: 3),
                  Text(
                    subtitle,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.abuText,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(
              Icons.arrow_forward_ios,
              size: 16,
              color: AppColors.biruNavy,
            ),
          ],
        ),
      ),
    );
  }
}
