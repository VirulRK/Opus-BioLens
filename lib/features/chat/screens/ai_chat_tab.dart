import 'package:material_ui/material_ui.dart';

import '../state/chat_state.dart';

class AiChatTab extends StatelessWidget {
  final ChatState chatState;
  final bool isViewOnly;

  const AiChatTab({
    super.key,
    required this.chatState,
    this.isViewOnly = false,
  });

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text('AI Chat Module Placeholder'));
  }
}
