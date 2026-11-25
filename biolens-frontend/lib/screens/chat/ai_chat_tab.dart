import 'package:flutter/material.dart';

import '../../models/biolens_models.dart';
import '../../state/app_state.dart';
import '../../theme/biolens_theme.dart';

class AiChatTab extends StatefulWidget {
  final BioLensAppState appState;

  const AiChatTab({super.key, required this.appState});

  @override
  State<AiChatTab> createState() => _AiChatTabState();
}

class _AiChatTabState extends State<AiChatTab> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _handleSend() {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    widget.appState.sendChatMessage(text);
    _messageController.clear();

    Future.delayed(const Duration(milliseconds: 150), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;

    return Column(
      children: [
        // Top Context Banner (Matching 9.png)
        Container(
          margin: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: const Color(0xFFD6F5E7),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: BioLensColors.primary.withValues(alpha: 0.2),
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Row(
                    children: [
                      Icon(
                        Icons.auto_awesome,
                        size: 14,
                        color: BioLensColors.primaryDark,
                      ),
                      SizedBox(width: 6),
                      Text(
                        "BioLens Conversational AI",
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: BioLensColors.primaryDark,
                        ),
                      ),
                    ],
                  ),
                  if (state.chatContextReport != null)
                    InkWell(
                      onTap: () => state.setChatContext(null),
                      borderRadius: BorderRadius.circular(12),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: BioLensColors.border),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.close,
                              size: 12,
                              color: BioLensColors.textMuted,
                            ),
                            SizedBox(width: 4),
                            Text(
                              "Clear Context",
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              const Text(
                "How can I help you understand your health today?",
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: BioLensColors.textPrimary,
                ),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(
                    Icons.attach_file,
                    size: 13,
                    color: BioLensColors.primary,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      state.chatContextReport != null
                          ? "Active Context: ${state.chatContextReport}"
                          : "Using your complete BioLens Health Records",
                      style: const TextStyle(
                        fontSize: 11,
                        color: BioLensColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),

        // Starter Prompt Chips
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              _buildStarterChip("Explain abnormal results", () {
                _messageController.text =
                    "Explain my latest abnormal results in simple terms.";
                _handleSend();
              }),
              const SizedBox(width: 8),
              _buildStarterChip("Sri Lankan meal tips", () {
                _messageController.text =
                    "What Sri Lankan meals can help lower my glucose?";
                _handleSend();
              }),
              const SizedBox(width: 8),
              _buildStarterChip("Doctor visit questions", () {
                _messageController.text =
                    "What questions should I ask my doctor about my HbA1c?";
                _handleSend();
              }),
            ],
          ),
        ),

        // Chat Messages Thread
        Expanded(
          child: ListView.builder(
            controller: _scrollController,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            itemCount: state.chatMessages.length,
            itemBuilder: (context, index) {
              final msg = state.chatMessages[index];
              return _buildChatMessage(msg);
            },
          ),
        ),

        // Bottom Input Area or View-Only Lock Notice
        if (state.isViewOnlyMode)
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            margin: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: BioLensColors.attentionLight,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: BioLensColors.warning.withValues(alpha: 0.4),
              ),
            ),
            child: const Row(
              children: [
                Icon(
                  Icons.lock_outline,
                  size: 18,
                  color: BioLensColors.attention,
                ),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    "🔒 AI Chat is restricted in View-Only mode. Request Privileged Access or switch back to your own account.",
                    style: TextStyle(
                      fontSize: 11,
                      color: BioLensColors.attention,
                      height: 1.3,
                    ),
                  ),
                ),
              ],
            ),
          )
        else
          Container(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(
                top: BorderSide(color: BioLensColors.border, width: 1),
              ),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  Expanded(
                    child: Container(
                      decoration: BoxDecoration(
                        color: BioLensColors.mintBackground,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: BioLensColors.border),
                      ),
                      child: TextField(
                        controller: _messageController,
                        onSubmitted: (_) => _handleSend(),
                        decoration: const InputDecoration(
                          hintText:
                              "Ask about your biomarkers, trends, or meals...",
                          hintStyle: TextStyle(
                            fontSize: 12,
                            color: BioLensColors.textMuted,
                          ),
                          border: InputBorder.none,
                          contentPadding: EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 12,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  InkWell(
                    onTap: _handleSend,
                    borderRadius: BorderRadius.circular(24),
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: BioLensColors.primaryDark,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.arrow_upward_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildStarterChip(String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: BioLensColors.border),
        ),
        child: Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.bold,
            color: BioLensColors.textPrimary,
          ),
        ),
      ),
    );
  }

  Widget _buildChatMessage(ChatMessageModel msg) {
    if (msg.isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(bottom: 12, left: 40),
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: BioLensColors.primaryDark,
            borderRadius: BorderRadius.circular(18)
                .copyWith(bottomRight: const Radius.circular(2)),
          ),
          child: Text(
            msg.text,
            style: const TextStyle(
              fontSize: 13,
              color: Colors.white,
              height: 1.3,
            ),
          ),
        ),
      );
    }

    // AI Response Card
    return Container(
      margin: const EdgeInsets.only(bottom: 14, right: 20),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18)
            .copyWith(topLeft: const Radius.circular(2)),
        border: Border.all(color: BioLensColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: BioLensColors.mintBackground,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: BioLensColors.primary.withValues(alpha: 0.3),
                  ),
                ),
                child: const Text(
                  "Using your BioLens Health Records",
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: BioLensColors.primaryDark,
                  ),
                ),
              ),
              const Text(
                "BioLens AI",
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: BioLensColors.textMuted,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            msg.text,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: BioLensColors.textPrimary,
            ),
          ),
          if (msg.comparisonBullets != null) ...[
            const SizedBox(height: 8),
            ...msg.comparisonBullets!.map(
              (b) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  "• $b",
                  style: const TextStyle(
                    fontSize: 12,
                    color: BioLensColors.textSecondary,
                    height: 1.3,
                  ),
                ),
              ),
            ),
          ],
          if (msg.mealTip != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: BioLensColors.mintBackground,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                "🥗 Sri Lankan Meal Tip: ${msg.mealTip}",
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: BioLensColors.primaryDark,
                  height: 1.3,
                ),
              ),
            ),
          ],
          if (msg.hasDisclaimer) ...[
            const SizedBox(height: 10),
            const Text(
              "ℹ️ AI-generated supplementary guidance; not a clinical diagnosis.",
              style: TextStyle(fontSize: 10, color: BioLensColors.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}
