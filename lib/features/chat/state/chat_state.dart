import 'package:flutter/foundation.dart';
import 'package:biolens/core/models/chat_model.dart';

import '../data/chat_repository.dart';

class ChatState extends ChangeNotifier {
  final ChatRepository _repository;
  final List<ChatMessageModel> _chatMessages;
  String? _chatContextReport = 'Metabolic & Lipid Panel (14 Oct 2026)';
  bool _isSending = false;
  String? _errorMessage;

  ChatState(this._repository)
    : _chatMessages = List<ChatMessageModel>.from(
        _repository.loadInitialMessages(),
      );

  List<ChatMessageModel> get chatMessages => List.unmodifiable(_chatMessages);
  String? get chatContextReport => _chatContextReport;
  bool get isSending => _isSending;
  String? get errorMessage => _errorMessage;

  void setChatContext(String? context) {
    _chatContextReport = context;
    notifyListeners();
  }

  void sendChatMessage(String text) {
    _chatMessages.add(
      ChatMessageModel(
        isUser: true,
        text: text,
        contextReport: _chatContextReport,
      ),
    );
    _chatMessages.add(
      const ChatMessageModel(
        isUser: false,
        text: 'Based on your BioLens health records:',
        comparisonBullets: [
          'Your latest Fasting Blood Glucose (115 mg/dL) remains above the 99 mg/dL target.',
          'Consistent aerobic activity (30 min brisk walk) enhances insulin receptor sensitivity.',
        ],
        mealTip: 'Incorporate local cinnamon water, moringa leaves, and fresh vegetable curries cooked with tempered spices rather than thick coconut cream.',
        hasDisclaimer: true,
      ),
    );
    notifyListeners();
  }

  /// Async backend-routed AI chat call for live FastAPI / Azure integration.
  Future<void> sendChatMessageAsync(String text) async {
    _isSending = true;
    _errorMessage = null;
    _chatMessages.add(
      ChatMessageModel(
        isUser: true,
        text: text,
        contextReport: _chatContextReport,
      ),
    );
    notifyListeners();

    try {
      final response = await _repository.requestAiReply(
        prompt: text,
        contextReport: _chatContextReport,
      );
      _chatMessages.add(
        ChatMessageModel(
          isUser: false,
          text: response.replyText,
          comparisonBullets: response.comparisonBullets,
          mealTip: response.mealTip,
          hasDisclaimer: response.hasDisclaimer,
        ),
      );
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _isSending = false;
      notifyListeners();
    }
  }
}
