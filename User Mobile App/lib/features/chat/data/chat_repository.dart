import 'package:biolens/core/models/ai_analysis_result_model.dart';
import 'package:biolens/core/models/chat_model.dart';
import 'package:biolens/core/network/ai_analysis_service.dart';

abstract interface class ChatRepository {
  List<ChatMessageModel> loadInitialMessages();
  Future<AiChatResponse> requestAiReply({
    required String prompt,
    String? contextReport,
  });
}

class MockChatRepository implements ChatRepository {
  final AiAnalysisService aiService;

  const MockChatRepository({this.aiService = const MockAiAnalysisService()});

  @override
  List<ChatMessageModel> loadInitialMessages() => const [
    ChatMessageModel(
      isUser: true,
      text: 'What changed between my August and October reports, and what Sri Lankan meals can help?',
      contextReport: 'Metabolic & Lipid Panel (14 Oct 2026)',
    ),
    ChatMessageModel(
      isUser: false,
      text: 'Comparing your August 2026 and October 2026 reports:',
      comparisonBullets: [
        'Fasting Glucose: Increased from 108 -> 115 mg/dL (+6.5%).',
        'Triglycerides: Improved from 135 -> 128 mg/dL (Normal).',
      ],
      mealTip: 'Choose red nadu rice, kurakkan, gotukola mallum, and dhal while limiting deep-fried short eats.',
      hasDisclaimer: true,
    ),
  ];

  @override
  Future<AiChatResponse> requestAiReply({
    required String prompt,
    String? contextReport,
  }) {
    return aiService.askAiChat(prompt: prompt, contextReport: contextReport);
  }
}
