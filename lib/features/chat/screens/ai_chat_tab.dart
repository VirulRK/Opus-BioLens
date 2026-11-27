import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/models/models.dart';
import 'package:biolens/core/navigation/app_router.dart';
import 'package:biolens/core/navigation/route_args.dart';

import '../state/chat_state.dart';

import 'package:biolens/core/theme/biolens_theme.dart';

class AiChatTab extends StatefulWidget {
  final ChatState chatState;
  final bool isViewOnly;

  const AiChatTab({
    super.key,
    required this.chatState,
    this.isViewOnly = false,
  });

  @override
  State<AiChatTab> createState() => _AiChatTabState();
}

class _AiChatTabState extends State<AiChatTab> {
  final _messageController = TextEditingController();
  final _scrollController = ScrollController();

  // Attachments state
  final List<LabReportModel> _attachedReports = [];
  final List<Map<String, dynamic>> _attachedMedia =
      []; // { "type": "image"|"file"|"camera", "name": "..." }

  // Attachment menu state
  bool _isMenuOpen = false;
  bool _isPlusHovered = false;
  int? _hoveredMenuIndex;

  @override
  void dispose() {
    _messageController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  void _handleSend() {
    final text = _messageController.text.trim();
    if (text.isEmpty && _attachedReports.isEmpty && _attachedMedia.isEmpty) {
      return;
    }

    String promptText = text;
    if (_attachedReports.isNotEmpty) {
      final reportNames = _attachedReports.map((r) => r.title).join(", ");
      if (promptText.isEmpty) {
        promptText = "Please analyze the attached report(s): $reportNames";
      } else {
        promptText = "$promptText [Attached Reports: $reportNames]";
      }
    }

    if (_attachedMedia.isNotEmpty) {
      final mediaNames = _attachedMedia.map((m) => m['name']).join(", ");
      promptText = "$promptText [Attachments: $mediaNames]";
    }

    widget.chatState.sendChatMessage(promptText);
    _messageController.clear();
    setState(() {
      _attachedReports.clear();
      _attachedMedia.clear();
      _isMenuOpen = false;
    });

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

  Future<void> _openSelectReportScreen() async {
    setState(() => _isMenuOpen = false);

    final initiallySelected = _attachedReports.map((r) => r.id).toList();
    final result = await Navigator.pushNamed<List<LabReportModel>>(
      context,
      AppRoutes.selectReport,
      arguments: SelectReportArgs(initiallySelectedIds: initiallySelected),
    );

    if (result != null && mounted) {
      setState(() {
        _attachedReports.clear();
        _attachedReports.addAll(result);
      });
    }
  }

  void _attachImage() {
    setState(() {
      _isMenuOpen = false;
      _attachedMedia.add({
        "type": "image",
        "name": "Blood_Report_Scan_${_attachedMedia.length + 1}.png",
        "icon": Icons.image_rounded,
      });
    });
  }

  void _attachFile() {
    setState(() {
      _isMenuOpen = false;
      _attachedMedia.add({
        "type": "file",
        "name": "Clinical_Summary_${_attachedMedia.length + 1}.pdf",
        "icon": Icons.picture_as_pdf_rounded,
      });
    });
  }

  void _attachCamera() {
    setState(() {
      _isMenuOpen = false;
      _attachedMedia.add({
        "type": "camera",
        "name": "Photo_Capture_${_attachedMedia.length + 1}.jpg",
        "icon": Icons.camera_alt_rounded,
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.chatState,
      builder: (context, _) {
        final state = widget.chatState;

        return Stack(
          children: [
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Title (Top "Using your complete..." message removed per user instruction)
                const Padding(
                  padding: EdgeInsets.fromLTRB(20, 20, 20, 10),
                  child: Text(
                    "AI Health Assistant",
                    style: TextStyle(
                      fontSize: 32,
                      fontWeight: FontWeight.w900,
                      color: BioLensColors.forest,
                      letterSpacing: -0.6,
                    ),
                  ),
                ),

                // Starter Prompt Chips Row
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 20,
                    vertical: 6,
                  ),
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      _buildStarterChip("Explain abnormal results", () {
                        _messageController.text = "Explain my latest abnormal results in simple terms.";
                        _handleSend();
                      }),
                      const SizedBox(width: 8),
                      _buildStarterChip("Diet suggestions", () {
                        _messageController.text =
                            "What Sri Lankan meals can help lower my glucose?";
                        _handleSend();
                      }),
                      const SizedBox(width: 8),
                      _buildStarterChip("Questions for doctor", () {
                        _messageController.text = "What questions should I ask my doctor about my HbA1c?";
                        _handleSend();
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 6),

                // Chat Thread List
                Expanded(
                  child: ListView.builder(
                    controller: _scrollController,
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 16),
                    itemCount: state.chatMessages.length,
                    itemBuilder: (context, index) {
                      final msg = state.chatMessages[index];
                      return _buildChatMessage(msg);
                    },
                  ),
                ),

                // Bottom Input Area or View-Only Lock Notice
                if (widget.isViewOnly)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    margin: const EdgeInsets.all(20),
                    decoration: ShapeDecoration(
                      color: BioLensColors.attentionLight,
                      shape: BioLensShapes.superellipse(
                        radius: 20,
                        side: BorderSide(
                          color: BioLensColors.warning.withValues(alpha: 0.35),
                          width: 1.2,
                        ),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 22,
                          color: BioLensColors.attention,
                        ),
                        SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            "AI Chat is restricted in View-Only mode. Switch to your account or request Privileged Access.",
                            style: TextStyle(
                              fontSize: 14,
                              color: BioLensColors.attention,
                              height: 1.4,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  _buildChatInputBar(),
              ],
            ),

            // Pop-up Menu Anchored Above the Plus Button
            if (_isMenuOpen) _buildAttachmentPopupMenu(),
          ],
        );
      },
    );
  }

  // --- Search / Chat Input Bar with + Button on Left ---
  Widget _buildChatInputBar() {
    final bool hasAttachments =
        _attachedReports.isNotEmpty || _attachedMedia.isNotEmpty;

    return Container(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: BioLensColors.border, width: 1.2),
        ),
        boxShadow: [
          BoxShadow(
            color: BioLensColors.subtleShadow,
            blurRadius: 10,
            offset: Offset(0, -3),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Attached Items Carousel Chips
            if (hasAttachments) ...[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    ..._attachedReports.map(
                      (report) => _buildAttachedReportChip(report),
                    ),
                    ..._attachedMedia.map(
                      (media) => _buildAttachedMediaChip(media),
                    ),
                  ],
                ),
              ),
            ],

            // Input Row: [+] Button + Search/Input Field + Send Button
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                // Plus Button on the Left with Hover Halo
                MouseRegion(
                  onEnter: (_) => setState(() => _isPlusHovered = true),
                  onExit: (_) => setState(() => _isPlusHovered = false),
                  child: InkWell(
                    onTap: () {
                      setState(() {
                        _isMenuOpen = !_isMenuOpen;
                      });
                    },
                    borderRadius: BorderRadius.circular(24),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 180),
                      width: 48,
                      height: 48,
                      decoration: ShapeDecoration(
                        color: _isMenuOpen
                            ? BioLensColors.forest
                            : (_isPlusHovered
                                  ? BioLensColors.mint
                                  : BioLensColors.scaffoldBackground),
                        shape: BioLensShapes.superellipse(
                          radius: 16,
                          side: BorderSide(
                            color: _isMenuOpen || _isPlusHovered
                                ? BioLensColors.forest
                                : BioLensColors.border,
                            width: 1.4,
                          ),
                        ),
                        shadows: (_isPlusHovered || _isMenuOpen)
                            ? [
                                BoxShadow(
                                  color: BioLensColors.forest.withValues(
                                    alpha: 0.25,
                                  ),
                                  blurRadius: 12,
                                  spreadRadius: 2,
                                ),
                              ]
                            : [],
                      ),
                      child: Icon(
                        _isMenuOpen ? Icons.close_rounded : Icons.add_rounded,
                        color: _isMenuOpen
                            ? Colors.white
                            : BioLensColors.forest,
                        size: 26,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),

                // Prompt / Search Input Bar
                Expanded(
                  child: Container(
                    height: 50,
                    decoration: ShapeDecoration(
                      color: BioLensColors.scaffoldBackground,
                      shape: BioLensShapes.superellipse(
                        radius: 18,
                        side: const BorderSide(
                          color: BioLensColors.border,
                          width: 1.2,
                        ),
                      ),
                    ),
                    child: TextField(
                      controller: _messageController,
                      onSubmitted: (_) => _handleSend(),
                      style: const TextStyle(
                        fontSize: 15,
                        color: BioLensColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                      decoration: const InputDecoration(
                        hintText:
                            "Ask AI about reports, diet, or biomarkers...",
                        hintStyle: TextStyle(
                          fontSize: 14,
                          color: BioLensColors.textMuted,
                          fontWeight: FontWeight.w500,
                        ),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),

                // Send Button
                InkWell(
                  onTap: _handleSend,
                  borderRadius: BorderRadius.circular(24),
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: ShapeDecoration(
                      color: BioLensColors.forest,
                      shape: BioLensShapes.superellipse(radius: 16),
                      shadows: [
                        BoxShadow(
                          color: BioLensColors.forest.withValues(alpha: 0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.send_rounded,
                      color: Colors.white,
                      size: 22,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // --- Pop-up Menu Anchored on the Left Above the Plus Button ---
  Widget _buildAttachmentPopupMenu() {
    return Positioned(
      left: 16,
      bottom: 80,
      child: Material(
        color: Colors.transparent,
        child: Container(
          width: 230,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 8),
          decoration: ShapeDecoration(
            color: Colors.white,
            shape: BioLensShapes.superellipse(
              radius: 22,
              side: const BorderSide(color: BioLensColors.border, width: 1.4),
            ),
            shadows: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.12),
                blurRadius: 20,
                spreadRadius: 2,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildMenuItem(
                index: 0,
                title: "Select Report",
                icon: Icons.description_outlined,
                onTap: _openSelectReportScreen,
              ),
              _buildMenuItem(
                index: 1,
                title: "Image",
                icon: Icons.image_outlined,
                onTap: _attachImage,
              ),
              _buildMenuItem(
                index: 2,
                title: "File",
                icon: Icons.folder_open_outlined,
                onTap: _attachFile,
              ),
              _buildMenuItem(
                index: 3,
                title: "Camera",
                icon: Icons.camera_alt_outlined,
                onTap: _attachCamera,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required int index,
    required String title,
    required IconData icon,
    required VoidCallback onTap,
  }) {
    final bool isHovered = _hoveredMenuIndex == index;

    return MouseRegion(
      onEnter: (_) => setState(() => _hoveredMenuIndex = index),
      onExit: (_) => setState(() => _hoveredMenuIndex = null),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: ShapeDecoration(
            color: isHovered ? BioLensColors.mint : Colors.transparent,
            shape: BioLensShapes.superellipse(radius: 14),
          ),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: ShapeDecoration(
                  color: isHovered ? Colors.white : BioLensColors.mint,
                  shape: BioLensShapes.superellipse(radius: 10),
                ),
                child: Icon(icon, size: 20, color: BioLensColors.forest),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: isHovered ? FontWeight.w800 : FontWeight.w600,
                    color: isHovered
                        ? BioLensColors.forest
                        : BioLensColors.textPrimary,
                  ),
                ),
              ),
              if (isHovered)
                const Icon(
                  Icons.arrow_forward_ios_rounded,
                  size: 13,
                  color: BioLensColors.forest,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAttachedReportChip(LabReportModel report) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: ShapeDecoration(
        color: BioLensColors.mint,
        shape: BioLensShapes.superellipse(
          radius: 14,
          side: BorderSide(color: BioLensColors.forest.withValues(alpha: 0.3)),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(
            Icons.description_rounded,
            size: 16,
            color: BioLensColors.forest,
          ),
          const SizedBox(width: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 150),
            child: Text(
              report.title,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: BioLensColors.forest,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            onTap: () {
              setState(() {
                _attachedReports.remove(report);
              });
            },
            borderRadius: BorderRadius.circular(12),
            child: const Padding(
              padding: EdgeInsets.all(2),
              child: Icon(
                Icons.close_rounded,
                size: 16,
                color: BioLensColors.forest,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAttachedMediaChip(Map<String, dynamic> media) {
    return Container(
      margin: const EdgeInsets.only(right: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: ShapeDecoration(
        color: Colors.white,
        shape: BioLensShapes.superellipse(
          radius: 14,
          side: const BorderSide(color: BioLensColors.border, width: 1.2),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            media['icon'] as IconData,
            size: 16,
            color: BioLensColors.forest,
          ),
          const SizedBox(width: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 140),
            child: Text(
              media['name'] as String,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: BioLensColors.textPrimary,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            onTap: () {
              setState(() {
                _attachedMedia.remove(media);
              });
            },
            borderRadius: BorderRadius.circular(12),
            child: const Padding(
              padding: EdgeInsets.all(2),
              child: Icon(
                Icons.close_rounded,
                size: 16,
                color: BioLensColors.textMuted,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Chat Messages: User Message = WHITE, AI Message = GREEN ---
  Widget _buildChatMessage(ChatMessageModel msg) {
    // 1. User Message: Background Color WHITE
    if (msg.isUser) {
      return Align(
        alignment: Alignment.centerRight,
        child: Container(
          margin: const EdgeInsets.only(bottom: 16, left: 48),
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 14),
          decoration: ShapeDecoration(
            color: Colors.white,
            shape: BioLensShapes.superellipse(
              radius: 20,
              side: const BorderSide(color: BioLensColors.border, width: 1.2),
            ),
            shadows: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.04),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Text(
            msg.text,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: BioLensColors.textPrimary,
              height: 1.35,
            ),
          ),
        ),
      );
    }

    // 2. AI Message: Background Color GREEN
    // Header text "BioLens AI Assistant" and Disclaimer removed per user instruction. Only icon remains.
    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: 20, right: 32),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // AI Icon only (no title text)
            Container(
              width: 32,
              height: 32,
              margin: const EdgeInsets.only(top: 4, right: 10),
              decoration: ShapeDecoration(
                color: BioLensColors.mint,
                shape: BioLensShapes.superellipse(radius: 11),
                shadows: [
                  BoxShadow(
                    color: BioLensColors.forest.withValues(alpha: 0.15),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.auto_awesome,
                size: 16,
                color: BioLensColors.forest,
              ),
            ),

            // AI Green Speech Bubble
            Expanded(
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: ShapeDecoration(
                  color: BioLensColors.forest,
                  shape: BioLensShapes.superellipse(radius: 22),
                  shadows: [
                    BoxShadow(
                      color: BioLensColors.forest.withValues(alpha: 0.28),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Main Message Text in White
                    Text(
                      msg.text,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                        height: 1.4,
                      ),
                    ),

                    // Comparison / Breakdown Bullets
                    if (msg.comparisonBullets != null) ...[
                      const SizedBox(height: 10),
                      ...msg.comparisonBullets!.map(
                        (bullet) => Padding(
                          padding: const EdgeInsets.only(bottom: 6.0),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "• ",
                                style: TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  bullet,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: Colors.white.withValues(alpha: 0.92),
                                    height: 1.35,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],

                    // Meal / Lifestyle Tip Box
                    if (msg.mealTip != null) ...[
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: ShapeDecoration(
                          color: Colors.white.withValues(alpha: 0.16),
                          shape: BioLensShapes.superellipse(radius: 14),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text("💡", style: TextStyle(fontSize: 16)),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                msg.mealTip!,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  color: Colors.white,
                                  fontWeight: FontWeight.w600,
                                  height: 1.4,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStarterChip(String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: ShapeDecoration(
          color: Colors.white,
          shape: BioLensShapes.superellipse(
            radius: 16,
            side: const BorderSide(color: BioLensColors.border, width: 1.2),
          ),
          shadows: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.02),
              blurRadius: 6,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.auto_awesome,
              size: 14,
              color: BioLensColors.forest,
            ),
            const SizedBox(width: 6),
            Text(
              label,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: BioLensColors.forest,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
