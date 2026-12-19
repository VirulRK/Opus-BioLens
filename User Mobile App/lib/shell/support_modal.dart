import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/models/models.dart';
import 'package:biolens/core/state/app_state.dart';
import 'package:biolens/core/theme/biolens_theme.dart';

class CustomerSupportModal extends StatefulWidget {
  final BioLensAppState appState;

  const CustomerSupportModal({super.key, required this.appState});

  static void show(BuildContext context, BioLensAppState state) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => CustomerSupportModal(appState: state),
    );
  }

  @override
  State<CustomerSupportModal> createState() => _CustomerSupportModalState();
}

class _CustomerSupportModalState extends State<CustomerSupportModal> {
  final _subjectCtrl = TextEditingController();
  final _queryCtrl = TextEditingController();
  int _pendingStarRating = 5;

  @override
  void dispose() {
    _subjectCtrl.dispose();
    _queryCtrl.dispose();
    super.dispose();
  }

  void _handleSubmitTicket() {
    if (_subjectCtrl.text.trim().isEmpty || _queryCtrl.text.trim().isEmpty) {
      return;
    }

    widget.appState.submitSupportTicket(_subjectCtrl.text, _queryCtrl.text);
    _subjectCtrl.clear();
    _queryCtrl.clear();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          "Support ticket submitted! A system admin will review it.",
          style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
        ),
        backgroundColor: BioLensColors.forest,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.appState;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.88,
        ),
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Top Bar
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: const BoxDecoration(
                              color: BioLensColors.mint,
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.headset_mic_outlined,
                              size: 22,
                              color: BioLensColors.forest,
                            ),
                          ),
                          const SizedBox(width: 12),
                          const Expanded(
                            child: Text(
                              "Customer Support",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 23,
                                fontWeight: FontWeight.w900,
                                color: BioLensColors.textPrimary,
                                letterSpacing: -0.4,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    InkWell(
                      onTap: () => Navigator.pop(context),
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(
                          color: BioLensColors.scaffoldBackground,
                          shape: BoxShape.circle,
                          border: Border.all(color: BioLensColors.border),
                        ),
                        child: const Icon(
                          Icons.close,
                          size: 20,
                          color: BioLensColors.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),

                // Scrollable Body
                Expanded(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // New Support Ticket Box
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(
                              color: BioLensColors.border,
                              width: 1.2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: 0.02),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                "+ Open Support Ticket",
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w800,
                                  color: BioLensColors.forest,
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _subjectCtrl,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w600,
                                  color: BioLensColors.textPrimary,
                                ),
                                decoration: InputDecoration(
                                  hintText:
                                      "Subject (e.g. OCR value clarification)",
                                  hintStyle: const TextStyle(
                                    fontSize: 14,
                                    color: BioLensColors.textMuted,
                                  ),
                                  filled: true,
                                  fillColor: BioLensColors.scaffoldBackground,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 14,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: const BorderSide(
                                      color: BioLensColors.border,
                                      width: 1.2,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: const BorderSide(
                                      color: BioLensColors.border,
                                      width: 1.2,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: const BorderSide(
                                      color: BioLensColors.forest,
                                      width: 1.8,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),
                              TextFormField(
                                controller: _queryCtrl,
                                maxLines: 3,
                                style: const TextStyle(
                                  fontSize: 15,
                                  fontWeight: FontWeight.w500,
                                  color: BioLensColors.textPrimary,
                                ),
                                decoration: InputDecoration(
                                  hintText: "Describe your inquiry or issue in detail...",
                                  hintStyle: const TextStyle(
                                    fontSize: 14,
                                    color: BioLensColors.textMuted,
                                  ),
                                  filled: true,
                                  fillColor: BioLensColors.scaffoldBackground,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 16,
                                    vertical: 14,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: const BorderSide(
                                      color: BioLensColors.border,
                                      width: 1.2,
                                    ),
                                  ),
                                  enabledBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: const BorderSide(
                                      color: BioLensColors.border,
                                      width: 1.2,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(16),
                                    borderSide: const BorderSide(
                                      color: BioLensColors.forest,
                                      width: 1.8,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 14),
                              Align(
                                alignment: Alignment.centerRight,
                                child: ElevatedButton.icon(
                                  onPressed: _handleSubmitTicket,
                                  icon: const Icon(
                                    Icons.arrow_forward_rounded,
                                    size: 16,
                                  ),
                                  label: const Text(
                                    "Submit Ticket",
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: BioLensColors.forest,
                                    elevation: 2,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 20,
                                      vertical: 12,
                                    ),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Previous Tickets Section Header
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            const Expanded(
                              child: Text(
                                "Previous Support Tickets",
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                  color: BioLensColors.textPrimary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 10,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: BioLensColors.mint,
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                "${state.supportTickets.length} Tickets",
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                  color: BioLensColors.forest,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 14),

                        // Tickets List
                        if (state.supportTickets.isEmpty)
                          Container(
                            padding: const EdgeInsets.all(20),
                            width: double.infinity,
                            decoration: BoxDecoration(
                              color: BioLensColors.scaffoldBackground,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: BioLensColors.border),
                            ),
                            child: const Center(
                              child: Text(
                                "No previous tickets yet. Open a ticket above if you need help.",
                                style: TextStyle(
                                  fontSize: 13.5,
                                  color: BioLensColors.textSecondary,
                                ),
                                textAlign: TextAlign.center,
                              ),
                            ),
                          )
                        else
                          ...state.supportTickets.map(
                            (t) => _buildTicketCard(context, state, t),
                          ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTicketCard(
    BuildContext context,
    BioLensAppState state,
    SupportTicketModel ticket,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: BioLensColors.border, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header with Subject & Resolved Pill
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  "${ticket.id}: ${ticket.subject}",
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: BioLensColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 4,
                ),
                decoration: BoxDecoration(
                  color: ticket.isResolved
                      ? BioLensColors.mint
                      : BioLensColors.attentionLight,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  ticket.isResolved ? "Resolved" : "In Review",
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: ticket.isResolved
                        ? BioLensColors.forest
                        : BioLensColors.attention,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),

          // Admin Reply Bubble
          if (ticket.adminReply != null)
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: BioLensColors.mint,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: BioLensColors.forest.withValues(alpha: 0.1),
                ),
              ),
              child: Text(
                ticket.adminReply!,
                style: const TextStyle(
                  fontSize: 14,
                  color: BioLensColors.textSecondary,
                  height: 1.4,
                ),
              ),
            ),
          const SizedBox(height: 14),

          // Rating Row: Either already rated or interactive star selector
          if (ticket.userRating != null)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.star_rounded,
                  color: BioLensColors.warning,
                  size: 20,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    "Rated ${ticket.userRating}/5 Stars — \"Very clear response!\"",
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: BioLensColors.attention,
                    ),
                  ),
                ),
              ],
            )
          else
            Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 10,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(5, (index) {
                    final starIndex = index + 1;
                    return InkWell(
                      onTap: () {
                        setState(() {
                          _pendingStarRating = starIndex;
                        });
                      },
                      child: Padding(
                        padding: const EdgeInsets.only(right: 4.0),
                        child: Icon(
                          starIndex <= _pendingStarRating
                              ? Icons.star_rounded
                              : Icons.star_border_rounded,
                          color: BioLensColors.warning,
                          size: 24,
                        ),
                      ),
                    );
                  }),
                ),
                ElevatedButton(
                  onPressed: () {
                    state.rateSupportTicket(ticket.id, _pendingStarRating);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          "Thank you! You rated ${ticket.id} $_pendingStarRating stars.",
                        ),
                        backgroundColor: BioLensColors.forest,
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: BioLensColors.forest,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  child: const Text(
                    "Submit Rating",
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
