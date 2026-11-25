import 'package:flutter/material.dart';

import '../../models/biolens_models.dart';
import '../../state/app_state.dart';
import '../../theme/biolens_theme.dart';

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
    if (_subjectCtrl.text.trim().isEmpty || _queryCtrl.text.trim().isEmpty)
      return;

    widget.appState.submitSupportTicket(_subjectCtrl.text, _queryCtrl.text);
    _subjectCtrl.clear();
    _queryCtrl.clear();

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text(
          "Support ticket submitted! A system admin will review it.",
        ),
        backgroundColor: BioLensColors.primaryDark,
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
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Top Bar
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Row(
                  children: [
                    Icon(
                      Icons.headset_mic_outlined,
                      size: 20,
                      color: BioLensColors.primaryDark,
                    ),
                    SizedBox(width: 8),
                    Text(
                      "Customer Support & Rating",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w900,
                        color: BioLensColors.textPrimary,
                      ),
                    ),
                  ],
                ),
                InkWell(
                  onTap: () => Navigator.pop(context),
                  borderRadius: BorderRadius.circular(16),
                  child: Container(
                    padding: const EdgeInsets.all(4),
                    decoration: const BoxDecoration(
                      color: BioLensColors.mintBackground,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.close,
                      size: 18,
                      color: BioLensColors.textSecondary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),

            // Scrollable Body
            Expanded(
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // New Support Ticket Box
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: BioLensColors.primary.withValues(alpha: 0.3),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            "+ New Support Ticket",
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.bold,
                              color: BioLensColors.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: _subjectCtrl,
                            decoration: InputDecoration(
                              hintText: "Subject (e.g., OCR value check)",
                              hintStyle: const TextStyle(
                                fontSize: 12,
                                color: BioLensColors.textMuted,
                              ),
                              filled: true,
                              fillColor: BioLensColors.mintBackground,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: BioLensColors.border,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: BioLensColors.border,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          TextFormField(
                            controller: _queryCtrl,
                            maxLines: 2,
                            decoration: InputDecoration(
                              hintText: "Describe how our team can help...",
                              hintStyle: const TextStyle(
                                fontSize: 12,
                                color: BioLensColors.textMuted,
                              ),
                              filled: true,
                              fillColor: BioLensColors.mintBackground,
                              contentPadding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: BioLensColors.border,
                                ),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(14),
                                borderSide: const BorderSide(
                                  color: BioLensColors.border,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),
                          ElevatedButton.icon(
                            onPressed: _handleSubmitTicket,
                            icon: const Icon(
                              Icons.arrow_forward_rounded,
                              size: 14,
                            ),
                            label: const Text(
                              "Submit Ticket",
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: BioLensColors.primaryDark,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 10,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(18),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Resolved Tickets List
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
    );
  }

  Widget _buildTicketCard(
    BuildContext context,
    BioLensAppState state,
    SupportTicketModel ticket,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: BioLensColors.border),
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
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: BioLensColors.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: ticket.isResolved
                      ? BioLensColors.primaryLight
                      : BioLensColors.attentionLight,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  ticket.isResolved ? "Resolved" : "In Review",
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: ticket.isResolved
                        ? BioLensColors.primaryDark
                        : BioLensColors.attention,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Admin Reply Bubble
          if (ticket.adminReply != null)
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: BioLensColors.mintBackground,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Text(
                ticket.adminReply!,
                style: const TextStyle(
                  fontSize: 12,
                  color: BioLensColors.textSecondary,
                  height: 1.35,
                ),
              ),
            ),
          const SizedBox(height: 12),

          // Rating Row: Either already rated or interactive star selector
          if (ticket.userRating != null)
            Row(
              children: [
                const Icon(Icons.star, color: BioLensColors.warning, size: 16),
                const SizedBox(width: 4),
                Text(
                  "Rated ${ticket.userRating}/5 Stars — \"Very fast and clear response!\"",
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: BioLensColors.attention,
                  ),
                ),
              ],
            )
          else
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: List.generate(5, (index) {
                    final starIndex = index + 1;
                    return InkWell(
                      onTap: () {
                        setState(() {
                          _pendingStarRating = starIndex;
                        });
                      },
                      child: Icon(
                        starIndex <= _pendingStarRating
                            ? Icons.star
                            : Icons.star_border,
                        color: BioLensColors.warning,
                        size: 20,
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
                        backgroundColor: BioLensColors.primaryDark,
                      ),
                    );
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: BioLensColors.primaryDark,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 6,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  child: const Text(
                    "Submit Rating",
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }
}
