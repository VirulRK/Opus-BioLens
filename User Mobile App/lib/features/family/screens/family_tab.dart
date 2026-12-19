import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/models/models.dart';
import 'package:biolens/core/state/session_state.dart';

import '../state/family_state.dart';

import 'package:biolens/core/theme/biolens_theme.dart';
import 'package:biolens/core/widgets/swipe_reveal_remove.dart';
import 'package:biolens/core/widgets/top_glass_notification_banner.dart';

import 'switched_view_only.dart';
import 'switched_dependent.dart';

class FamilyTab extends StatelessWidget {
  final FamilyState familyState;
  final SessionState sessionState;

  const FamilyTab({
    super.key,
    required this.familyState,
    required this.sessionState,
  });

  // Color palette for profile cards
  static const List<Color> _paletteCardColors = [
    BioLensColors.mint, // Soft mint green
    BioLensColors.surfaceTinted, // Pale emerald tint
    BioLensColors.surfaceTinted, // Soft leaf tint
    Colors.white, // Pure crisp white
  ];

  String _cleanName(String rawName) {
    return rawName.replaceAll(RegExp(r'\(.*?\)'), '').trim();
  }

  String _getInitials(String name) {
    final parts = _cleanName(name).split(' ');
    if (parts.length >= 2) {
      return "${parts[0][0]}${parts[1][0]}".toUpperCase();
    } else if (parts.isNotEmpty && parts[0].isNotEmpty) {
      return parts[0][0].toUpperCase();
    }
    return "F";
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge([familyState, sessionState]),
      builder: (context, _) {
        if (sessionState.isSwitchedMode) {
          if (sessionState.isViewOnlyMode) {
            return SwitchedViewOnlyWidget(sessionState: sessionState);
          } else if (sessionState.isDependentMode) {
            return SwitchedDependentWidget(
              familyState: familyState,
              sessionState: sessionState,
            );
          } else {
            return _buildPrivilegedSessionView(context);
          }
        }

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 36),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Screen Title with Top-Right Request Center & Plus Button
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Family",
                          style: TextStyle(
                            fontSize: 32,
                            fontWeight: FontWeight.w900,
                            color: BioLensColors.forest,
                            letterSpacing: -0.6,
                          ),
                        ),
                        SizedBox(height: 4),
                        Text(
                          "Manage health profiles and delegated access",
                          style: TextStyle(
                            fontSize: 13.5,
                            color: BioLensColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Request Center Toggle on Top-Right Menu Bar
                      _buildRequestCenterButton(context),
                      const SizedBox(width: 8),
                      // Plus Button to Invite / Add
                      _buildPlusAddMemberButton(context),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Two Sections of Profiles:
              // 1. What I have access to
              // 2. What other profiles have access to my profile
              Row(
                children: const [
                  Expanded(
                    child: Text(
                      "What I have access to",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: BioLensColors.textPrimary,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              // Profiles I have access to
              Builder(
                builder: (context) {
                  final accessibleProfiles = familyState.familyProfiles
                      .where((p) => p.iHaveAccess)
                      .toList();
                  if (accessibleProfiles.isEmpty) {
                    return _buildEmptySectionCard(
                      "No external or dependent profiles you have access to yet.",
                    );
                  }
                  return Column(
                    children: accessibleProfiles.asMap().entries.map((entry) {
                      final int index = entry.key;
                      final FamilyProfileModel profile = entry.value;
                      final Color cardBg =
                          _paletteCardColors[index % _paletteCardColors.length];
                      return SwipeRevealRemoveWidget(
                        key: ValueKey("acc_${profile.id}"),
                        confirmTitle: "Remove Profile",
                        confirmMessage:
                            "Are you sure you want to remove ${_cleanName(profile.name)} from your profiles?",
                        onRemove: () =>
                            familyState.removeFamilyProfile(profile.id),
                        child: _buildProfileCard(context, profile, cardBg),
                      );
                    }).toList(),
                  );
                },
              ),
              const SizedBox(height: 24),

              // Section 2: What other profiles have access to my profile
              Row(
                children: const [
                  Expanded(
                    child: Text(
                      "What other profiles have access to my profile",
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                        color: BioLensColors.textPrimary,
                        letterSpacing: -0.4,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),

              Builder(
                builder: (context) {
                  final grantedProfiles = familyState.familyProfiles
                      .where((p) => p.hasAccessToMe)
                      .toList();
                  if (grantedProfiles.isEmpty) {
                    return _buildEmptySectionCard(
                      "No other family profiles have access to your health records.",
                    );
                  }
                  return Column(
                    children: grantedProfiles.asMap().entries.map((entry) {
                      final int index = entry.key;
                      final FamilyProfileModel profile = entry.value;
                      final Color cardBg =
                          _paletteCardColors[(index + 2) %
                              _paletteCardColors.length];
                      return SwipeRevealRemoveWidget(
                        key: ValueKey("grant_${profile.id}"),
                        confirmTitle: "Revoke Access",
                        confirmMessage:
                            "Are you sure you want to revoke access for ${_cleanName(profile.name)}?",
                        onRemove: () =>
                            familyState.removeFamilyProfile(profile.id),
                        child: _buildProfileCard(context, profile, cardBg),
                      );
                    }).toList(),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRequestCenterButton(BuildContext context) {
    final bool hasPending =
        familyState.pendingRequest != null ||
        familyState.sentInvites.isNotEmpty;

    return InkWell(
      onTap: () => _showRequestCenterModal(context),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 44,
        height: 44,
        decoration: ShapeDecoration(
          color: BioLensColors.scaffoldBackground,
          shape: BioLensShapes.superellipse(
            radius: 14,
            side: BorderSide(
              color: familyState.pendingRequest != null
                  ? BioLensColors.warning
                  : BioLensColors.border,
              width: familyState.pendingRequest != null ? 1.5 : 1.2,
            ),
          ),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(
              familyState.pendingRequest != null
                  ? Icons.mark_email_unread_outlined
                  : Icons.inbox_outlined,
              size: 22,
              color: familyState.pendingRequest != null
                  ? BioLensColors.forest
                  : BioLensColors.textPrimary,
            ),
            if (hasPending)
              Positioned(
                top: 8,
                right: 8,
                child: Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: familyState.pendingRequest != null
                        ? BioLensColors.danger
                        : BioLensColors.forest,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildPlusAddMemberButton(BuildContext context) {
    return InkWell(
      onTap: () => _showAddMemberModal(context),
      borderRadius: BorderRadius.circular(16),
      child: Container(
        width: 44,
        height: 44,
        decoration: ShapeDecoration(
          color: BioLensColors.forest,
          shape: BioLensShapes.superellipse(radius: 14),
          shadows: [
            BoxShadow(
              color: BioLensColors.forest.withValues(alpha: 0.28),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: const Icon(Icons.add_rounded, color: Colors.white, size: 24),
      ),
    );
  }

  Widget _buildEmptySectionCard(String message) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      margin: const EdgeInsets.only(bottom: 12),
      decoration: ShapeDecoration(
        color: Colors.white,
        shape: BioLensShapes.superellipse(
          radius: 18,
          side: const BorderSide(color: BioLensColors.border, width: 1.1),
        ),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: BioLensColors.textMuted,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                fontSize: 13,
                color: BioLensColors.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showRequestCenterModal(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (modalCtx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final mediaQuery = MediaQuery.of(ctx);
          final accessRequestsSent = familyState.sentInvites
              .where(
                (i) => i.inviteType == FamilyInviteType.requestTheirProfile,
              )
              .toList();
          final invitesSent = familyState.sentInvites
              .where((i) => i.inviteType == FamilyInviteType.inviteToMyProfile)
              .toList();

          return Material(
            color: Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            clipBehavior: Clip.antiAlias,
            child: Container(
              constraints: BoxConstraints(
                maxHeight: mediaQuery.size.height * 0.88,
              ),
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                (mediaQuery.viewInsets.bottom > 0
                        ? mediaQuery.viewInsets.bottom
                        : mediaQuery.viewPadding.bottom) +
                    20,
              ),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: BioLensColors.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Access & Requests",
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w900,
                            color: BioLensColors.textPrimary,
                            letterSpacing: -0.4,
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.close_rounded,
                            size: 20,
                            color: BioLensColors.textMuted,
                          ),
                          onPressed: () => Navigator.pop(modalCtx),
                        ),
                      ],
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      "Review incoming access requests, sent access requests, and invitations.",
                      style: TextStyle(
                        fontSize: 13,
                        color: BioLensColors.textSecondary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 20),

                    // Section 1: Incoming Access Requests
                    const Text(
                      "Incoming Access Requests",
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: BioLensColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 10),
                    if (familyState.pendingRequest != null)
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: ShapeDecoration(
                          color: BioLensColors.attentionLight,
                          shape: BioLensShapes.superellipse(
                            radius: 20,
                            side: BorderSide(
                              color: BioLensColors.warning.withValues(
                                alpha: 0.35,
                              ),
                              width: 1.2,
                            ),
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                const Text(
                                  "📩",
                                  style: TextStyle(fontSize: 20),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: RichText(
                                    text: TextSpan(
                                      style: const TextStyle(
                                        fontSize: 14,
                                        color: BioLensColors.textPrimary,
                                        height: 1.35,
                                      ),
                                      children: [
                                        TextSpan(
                                          text: _cleanName(
                                            familyState.pendingRequest!,
                                          ),
                                          style: const TextStyle(
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                        const TextSpan(text: " requested "),
                                        const TextSpan(
                                          text: "Administrator Access",
                                          style: TextStyle(
                                            fontWeight: FontWeight.w800,
                                            color: BioLensColors.forest,
                                          ),
                                        ),
                                        const TextSpan(
                                          text: " to your health data.",
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 14),
                            Row(
                              children: [
                                ElevatedButton(
                                  onPressed: () {
                                    Navigator.pop(modalCtx);
                                    _showConfirmApproveDialog(
                                      context,
                                      _cleanName(familyState.pendingRequest!),
                                    );
                                  },
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: BioLensColors.forest,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 10,
                                    ),
                                    shape: BioLensShapes.superellipse(
                                      radius: 14,
                                    ) as OutlinedBorder,
                                    elevation: 0,
                                  ),
                                  child: const Text(
                                    "Approve",
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: Colors.white,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                OutlinedButton(
                                  onPressed: () {
                                    Navigator.pop(modalCtx);
                                    _showConfirmDeclineDialog(
                                      context,
                                      _cleanName(familyState.pendingRequest!),
                                    );
                                  },
                                  style: OutlinedButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 18,
                                      vertical: 10,
                                    ),
                                    side: const BorderSide(
                                      color: BioLensColors.border,
                                      width: 1.2,
                                    ),
                                    shape: BioLensShapes.superellipse(
                                      radius: 14,
                                    ) as OutlinedBorder,
                                  ),
                                  child: const Text(
                                    "Decline",
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w800,
                                      color: BioLensColors.textSecondary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      )
                    else
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: BioLensColors.surfaceSoft,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: BioLensColors.border),
                        ),
                        child: const Text(
                          "No pending incoming requests.",
                          style: TextStyle(
                            fontSize: 13,
                            color: BioLensColors.textMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),

                    const SizedBox(height: 22),

                    // Section 2: Requests Sent for Access Approval
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Requests Sent for Access",
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: BioLensColors.textPrimary,
                          ),
                        ),
                        if (accessRequestsSent.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: ShapeDecoration(
                              color: BioLensColors.mint,
                              shape: BioLensShapes.superellipse(radius: 8),
                            ),
                            child: Text(
                              "${accessRequestsSent.length} Sent",
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: BioLensColors.forest,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (accessRequestsSent.isNotEmpty)
                      ...accessRequestsSent.map(
                        (invite) => _buildSentInviteCard(context, invite),
                      )
                    else
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: BioLensColors.surfaceSoft,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: BioLensColors.border),
                        ),
                        child: const Text(
                          "No requests sent for access approval.",
                          style: TextStyle(
                            fontSize: 13,
                            color: BioLensColors.textMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),

                    const SizedBox(height: 22),

                    // Section 3: Invitations Sent to View My Profile
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          "Invitations to My Profile",
                          style: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            color: BioLensColors.textPrimary,
                          ),
                        ),
                        if (invitesSent.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            decoration: ShapeDecoration(
                              color: BioLensColors.mint,
                              shape: BioLensShapes.superellipse(radius: 8),
                            ),
                            child: Text(
                              "${invitesSent.length} Sent",
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                                color: BioLensColors.forest,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    if (invitesSent.isNotEmpty)
                      ...invitesSent.map(
                        (invite) => _buildSentInviteCard(context, invite),
                      )
                    else
                      Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: BioLensColors.surfaceSoft,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: BioLensColors.border),
                        ),
                        child: const Text(
                          "No invitations sent to view your profile.",
                          style: TextStyle(
                            fontSize: 13,
                            color: BioLensColors.textMuted,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),

                    const SizedBox(height: 16),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  // --- Profile Card ---
  // Circle profile photo on left, custom palette background, relationship widget & access widget
  Widget _buildProfileCard(
    BuildContext context,
    FamilyProfileModel profile,
    Color cardBg,
  ) {
    final String cleanName = _cleanName(profile.name);
    final bool isAdministrator = profile.role == AccessRole.privileged;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: ShapeDecoration(
        color: cardBg,
        shape: BioLensShapes.superellipse(
          radius: 22,
          side: BorderSide(
            color: BioLensColors.forest.withValues(alpha: 0.15),
            width: 1.2,
          ),
        ),
        shadows: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          // 1. Profile photo on left as a circle
          CircleAvatar(
            radius: 25,
            backgroundColor: BioLensColors.forest,
            child: Text(
              _getInitials(profile.name),
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w900,
                fontSize: 16,
              ),
            ),
          ),
          const SizedBox(width: 14),

          // 2. Profile Details: Name + Separate Relationship Widget & Access Widget
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  cleanName,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: BioLensColors.textPrimary,
                    letterSpacing: -0.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (profile.username != null &&
                    profile.username!.isNotEmpty) ...[
                  const SizedBox(height: 1),
                  Text(
                    "@${profile.username}",
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: BioLensColors.forest,
                    ),
                  ),
                ],
                const SizedBox(height: 6),

                // Row of Separate Widgets: [Relationship] + [Access Role]
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    // Relationship Widget (Not in brackets, separate widget)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3.5,
                      ),
                      decoration: ShapeDecoration(
                        color: Colors.white.withValues(alpha: 0.85),
                        shape: BioLensShapes.superellipse(
                          radius: 10,
                          side: const BorderSide(
                            color: BioLensColors.border,
                            width: 1.0,
                          ),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.people_outline_rounded,
                            size: 13,
                            color: BioLensColors.forest,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              profile.relationship,
                              style: const TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: BioLensColors.forest,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Access Role Widget: Only "Administrator" or "View Access"
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3.5,
                      ),
                      decoration: ShapeDecoration(
                        color: isAdministrator
                            ? BioLensColors.forest
                            : BioLensColors.mint,
                        shape: BioLensShapes.superellipse(radius: 10),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            isAdministrator
                                ? Icons.admin_panel_settings_rounded
                                : Icons.visibility_outlined,
                            size: 13,
                            color: isAdministrator
                                ? Colors.white
                                : BioLensColors.forest,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              isAdministrator ? "Administrator" : "View Access",
                              style: TextStyle(
                                fontSize: 11.5,
                                fontWeight: FontWeight.w800,
                                color: isAdministrator
                                    ? Colors.white
                                    : BioLensColors.forest,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),

          // 3. Switch Button (Only available if I have access to their profile)
          if (profile.iHaveAccess)
            ElevatedButton(
              onPressed: () {
                sessionState.switchProfile(profile);
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: BioLensColors.forest,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 10,
                ),
                shape: BioLensShapes.superellipse(radius: 16) as OutlinedBorder,
                elevation: 0,
              ),
              child: const FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      "Switch",
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(Icons.arrow_forward_rounded, size: 15),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildPrivilegedSessionView(BuildContext context) {
    final profile = sessionState.switchedProfile!;
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: ShapeDecoration(
          color: Colors.white,
          shape: BioLensShapes.superellipse(
            radius: 26,
            side: const BorderSide(color: BioLensColors.border, width: 1.2),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "Managing: ${_cleanName(profile.name)} (Administrator)",
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
            ),
            const SizedBox(height: 12),
            const Text(
              "You have full authorized access to upload reports, set goals, and consult AI Chat on behalf of this family member.",
              style: TextStyle(
                fontSize: 14.5,
                color: BioLensColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: () => sessionState.switchBackToSelf(),
              style: ElevatedButton.styleFrom(
                backgroundColor: BioLensColors.forest,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 24,
                  vertical: 14,
                ),
                shape: BioLensShapes.superellipse(radius: 22) as OutlinedBorder,
              ),
              child: const Text(
                "Switch Back to My Account",
                style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // --- Sent Invite Card ---
  Widget _buildSentInviteCard(BuildContext context, FamilyInviteModel invite) {
    final bool isInvite = invite.isInviteToMyProfile;
    final bool isPrivileged = invite.role == AccessRole.privileged;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: ShapeDecoration(
        color: Colors.white,
        shape: BioLensShapes.superellipse(
          radius: 20,
          side: const BorderSide(color: BioLensColors.border, width: 1.2),
        ),
        shadows: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.02),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: isInvite
                ? BioLensColors.forest.withValues(alpha: 0.15)
                : BioLensColors.infoLight,
            child: Text(
              _getInitials(invite.fullName),
              style: TextStyle(
                color: isInvite ? BioLensColors.forest : BioLensColors.infoDark,
                fontWeight: FontWeight.w900,
                fontSize: 14,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      "@${invite.username}",
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                        color: BioLensColors.textPrimary,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        "(${invite.fullName})",
                        style: const TextStyle(
                          fontSize: 13,
                          color: BioLensColors.textSecondary,
                          fontWeight: FontWeight.w500,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),

                // Direction Chip
                Container(
                  margin: const EdgeInsets.only(bottom: 5),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 2.5,
                  ),
                  decoration: ShapeDecoration(
                    color: isInvite
                        ? BioLensColors.surfaceSelected
                        : BioLensColors.infoSurface,
                    shape: BioLensShapes.superellipse(
                      radius: 8,
                      side: BorderSide(
                        color: isInvite
                            ? BioLensColors.forest.withValues(alpha: 0.3)
                            : BioLensColors.info.withValues(alpha: 0.3),
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        isInvite
                            ? Icons.outgoing_mail
                            : Icons.health_and_safety_outlined,
                        size: 11,
                        color: isInvite
                            ? BioLensColors.forest
                            : BioLensColors.info,
                      ),
                      const SizedBox(width: 4),
                      Text(
                        isInvite
                            ? "Invite: Access to My Data"
                            : "Request: Caregiver Access",
                        style: TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.w800,
                          color: isInvite
                              ? BioLensColors.forest
                              : BioLensColors.info,
                        ),
                      ),
                    ],
                  ),
                ),

                // Dual Role & Status Chips
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  children: [
                    // Dual Role Chip
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2.5,
                      ),
                      decoration: ShapeDecoration(
                        color: BioLensColors.mint,
                        shape: BioLensShapes.superellipse(radius: 8),
                      ),
                      child: Text(
                        "${invite.theirRelationshipToMe} ⇄ ${invite.myRelationshipToThem}",
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: BioLensColors.forest,
                        ),
                      ),
                    ),

                    // Role Chip
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2.5,
                      ),
                      decoration: ShapeDecoration(
                        color: isPrivileged
                            ? BioLensColors.forest
                            : BioLensColors.mint,
                        shape: BioLensShapes.superellipse(radius: 8),
                      ),
                      child: Text(
                        isPrivileged ? "Administrator" : "View Access",
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          color: isPrivileged
                              ? Colors.white
                              : BioLensColors.forest,
                        ),
                      ),
                    ),

                    // Status Chip
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2.5,
                      ),
                      decoration: ShapeDecoration(
                        color: BioLensColors.attentionLight,
                        shape: BioLensShapes.superellipse(radius: 8),
                      ),
                      child: const Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.schedule_rounded,
                            size: 11,
                            color: BioLensColors.warning,
                          ),
                          SizedBox(width: 3),
                          Text(
                            "Pending Acceptance",
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: BioLensColors.warning,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          IconButton(
            icon: const Icon(
              Icons.close_rounded,
              size: 18,
              color: BioLensColors.textMuted,
            ),
            tooltip: "Cancel",
            onPressed: () {
              familyState.cancelSentInvite(invite.id);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("Invitation to @${invite.username} cancelled."),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
          ),
        ],
      ),
    );
  }

  // --- Confirmation Dialog for Accepting a Request ---
  void _showConfirmApproveDialog(BuildContext context, String requestName) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: BioLensShapes.superellipse(radius: 24),
        backgroundColor: Colors.white,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: ShapeDecoration(
                color: BioLensColors.mint,
                shape: BioLensShapes.superellipse(radius: 12),
              ),
              child: const Icon(
                Icons.check_circle_outline_rounded,
                color: BioLensColors.forest,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                "Accept Request?",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: BioLensColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          "Are you sure you want to accept the access request from $requestName? They will be granted Administrator access to your health records.",
          style: const TextStyle(
            fontSize: 14.5,
            color: BioLensColors.textSecondary,
            height: 1.4,
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(dialogCtx),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: BioLensColors.border, width: 1.2),
              shape: BioLensShapes.superellipse(radius: 14) as OutlinedBorder,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            ),
            child: const Text(
              "No",
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: BioLensColors.textSecondary,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogCtx);
              familyState.approvePendingRequest();
              TopGlassNotificationManager.show(
                title: "Request Accepted",
                message: "Accepted access request from $requestName.",
                icon: Icons.check_circle_rounded,
                iconColor: BioLensColors.forest,
              );
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    "Request accepted! $requestName added to family profiles.",
                  ),
                  backgroundColor: BioLensColors.forest,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: BioLensColors.forest,
              foregroundColor: Colors.white,
              shape: BioLensShapes.superellipse(radius: 14) as OutlinedBorder,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              elevation: 0,
            ),
            child: const Text(
              "Yes, Accept",
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Confirmation Dialog for Declining a Request ---
  void _showConfirmDeclineDialog(BuildContext context, String requestName) {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: BioLensShapes.superellipse(radius: 24),
        backgroundColor: Colors.white,
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: ShapeDecoration(
                color: BioLensColors.attentionLight,
                shape: BioLensShapes.superellipse(radius: 12),
              ),
              child: const Icon(
                Icons.cancel_outlined,
                color: BioLensColors.warning,
                size: 24,
              ),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Text(
                "Decline Request?",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  color: BioLensColors.textPrimary,
                ),
              ),
            ),
          ],
        ),
        content: Text(
          "Are you sure you want to decline the access request from $requestName? They will not be able to view your health records.",
          style: const TextStyle(
            fontSize: 14.5,
            color: BioLensColors.textSecondary,
            height: 1.4,
          ),
        ),
        actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        actions: [
          OutlinedButton(
            onPressed: () => Navigator.pop(dialogCtx),
            style: OutlinedButton.styleFrom(
              side: const BorderSide(color: BioLensColors.border, width: 1.2),
              shape: BioLensShapes.superellipse(radius: 14) as OutlinedBorder,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            ),
            child: const Text(
              "No",
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: BioLensColors.textSecondary,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogCtx);
              familyState.denyPendingRequest();
              TopGlassNotificationManager.show(
                title: "Request Declined",
                message: "Declined access request from $requestName.",
                icon: Icons.cancel_outlined,
                iconColor: BioLensColors.warning,
              );
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text("Request from $requestName declined."),
                  backgroundColor: BioLensColors.warning,
                  behavior: SnackBarBehavior.floating,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: BioLensColors.danger,
              foregroundColor: Colors.white,
              shape: BioLensShapes.superellipse(radius: 14) as OutlinedBorder,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              elevation: 0,
            ),
            child: const Text(
              "Yes, Decline",
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // --- Add / Invite Family Member Modal ---
  void _showAddMemberModal(BuildContext context, {int initialTab = 0}) {
    int activeTab = initialTab; // 0: Invite to My Profile, 1: Request Access, 2: Creating child profile
    final searchUsernameController = TextEditingController();
    UserProfileModel? selectedUser;
    List<UserProfileModel> searchResults = [];

    const List<String> commonTheirRelationships = [
      "Mother",
      "Father",
      "Spouse",
      "Son",
      "Daughter",
      "Brother",
      "Sister",
      "Grandparent",
      "Guardian",
      "Other (Type custom...)",
    ];
    String selectedTheirRel = "Mother";
    bool isCustomTheirRel = false;
    final customTheirRelController = TextEditingController();
    final customMyRelController = TextEditingController();

    bool asAdmin = true;

    // Child profile form variables
    final childNameCtrl = TextEditingController();
    DateTime childDob = DateTime(DateTime.now().year - 6, 1, 15);
    String childGender = "Male";
    String childBloodType = "A+";

    int calculateAge(DateTime dob) {
      final now = DateTime.now();
      int age = now.year - dob.year;
      if (now.month < dob.month ||
          (now.month == dob.month && now.day < dob.day)) {
        age--;
      }
      return age < 0 ? 0 : age;
    }

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setModalState) {
          final mediaQuery = MediaQuery.of(ctx);
          final bool isInviteToMyProfile = activeTab == 0;
          final bool isChildProfile = activeTab == 2;
          final FamilyInviteType inviteType = isInviteToMyProfile
              ? FamilyInviteType.inviteToMyProfile
              : FamilyInviteType.requestTheirProfile;

          final String resolvedTheirRel = isCustomTheirRel
              ? customTheirRelController.text.trim()
              : selectedTheirRel;
          final String autoReciprocalRole = familyState
              .getComplementaryRelationship(resolvedTheirRel);
          final String reciprocalRole =
              (isCustomTheirRel && customMyRelController.text.trim().isNotEmpty)
              ? customMyRelController.text.trim()
              : autoReciprocalRole;

          final bool isSuccessfulProfile = selectedUser != null;

          return Material(
            color: Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            clipBehavior: Clip.antiAlias,
            child: Container(
              constraints: BoxConstraints(
                maxHeight: mediaQuery.size.height * 0.90,
              ),
              padding: EdgeInsets.fromLTRB(
                24,
                18,
                24,
                (mediaQuery.viewInsets.bottom > 0
                        ? mediaQuery.viewInsets.bottom
                        : mediaQuery.viewPadding.bottom) +
                    24,
              ),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Drag handle
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: BioLensColors.border,
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Header Title (clean, no descriptive small text underneath)
                    Text(
                      isChildProfile
                          ? "Create Child Profile"
                          : (isInviteToMyProfile
                                ? "Invite to My Profile"
                                : "Request Caregiver Access"),
                      style: const TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.w900,
                        color: BioLensColors.textPrimary,
                        letterSpacing: -0.4,
                      ),
                    ),
                    const SizedBox(height: 14),

                    // 1. Three-way Segmented Pill Switch
                    Container(
                      decoration: BoxDecoration(
                        color: BioLensColors.surfaceTinted,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: BioLensColors.forest.withValues(alpha: 0.15),
                        ),
                      ),
                      padding: const EdgeInsets.all(4),
                      child: Row(
                        children: [
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setModalState(() => activeTab = 0),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: activeTab == 0
                                      ? Colors.white
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: activeTab == 0
                                      ? [
                                          BoxShadow(
                                            color: Colors.black.withValues(
                                              alpha: 0.05,
                                            ),
                                            blurRadius: 6,
                                            offset: const Offset(0, 2),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.person_add_alt_1_rounded,
                                      size: 15,
                                      color: activeTab == 0
                                          ? BioLensColors.forest
                                          : BioLensColors.textSecondary,
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          "Invite to My Profile",
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: activeTab == 0
                                                ? FontWeight.w800
                                                : FontWeight.w600,
                                            color: activeTab == 0
                                                ? BioLensColors.forest
                                                : BioLensColors.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setModalState(() => activeTab = 1),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: activeTab == 1
                                      ? Colors.white
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: activeTab == 1
                                      ? [
                                          BoxShadow(
                                            color: Colors.black.withValues(
                                              alpha: 0.05,
                                            ),
                                            blurRadius: 6,
                                            offset: const Offset(0, 2),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.health_and_safety_outlined,
                                      size: 15,
                                      color: activeTab == 1
                                          ? BioLensColors.forest
                                          : BioLensColors.textSecondary,
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          "Request Access",
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: activeTab == 1
                                                ? FontWeight.w800
                                                : FontWeight.w600,
                                            color: activeTab == 1
                                                ? BioLensColors.forest
                                                : BioLensColors.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          Expanded(
                            child: GestureDetector(
                              onTap: () => setModalState(() => activeTab = 2),
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                  vertical: 9,
                                ),
                                decoration: BoxDecoration(
                                  color: activeTab == 2
                                      ? Colors.white
                                      : Colors.transparent,
                                  borderRadius: BorderRadius.circular(12),
                                  boxShadow: activeTab == 2
                                      ? [
                                          BoxShadow(
                                            color: Colors.black.withValues(
                                              alpha: 0.05,
                                            ),
                                            blurRadius: 6,
                                            offset: const Offset(0, 2),
                                          ),
                                        ]
                                      : null,
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(
                                      Icons.child_care_rounded,
                                      size: 15,
                                      color: activeTab == 2
                                          ? BioLensColors.forest
                                          : BioLensColors.textSecondary,
                                    ),
                                    const SizedBox(width: 4),
                                    Flexible(
                                      child: FittedBox(
                                        fit: BoxFit.scaleDown,
                                        child: Text(
                                          "Creating child profile",
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: activeTab == 2
                                                ? FontWeight.w800
                                                : FontWeight.w600,
                                            color: activeTab == 2
                                                ? BioLensColors.forest
                                                : BioLensColors.textSecondary,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    if (isChildProfile) ...[
                      // 1. Child's Full Name
                      const Text(
                        "Child's Full Name",
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: BioLensColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: childNameCtrl,
                        decoration: InputDecoration(
                          hintText: "e.g., Kavindu Perera",
                          prefixIcon: const Icon(
                            Icons.badge_outlined,
                            color: BioLensColors.forest,
                            size: 20,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(
                              color: BioLensColors.border,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(
                              color: BioLensColors.forest,
                              width: 1.8,
                            ),
                          ),
                          filled: true,
                          fillColor: BioLensColors.surfaceSoft,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 13,
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),

                      // 2. Gender (Male, Female, or Other - no relationship dropdown needed)
                      const Text(
                        "Gender",
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: BioLensColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<String>(
                        initialValue: childGender,
                        decoration: InputDecoration(
                          prefixIcon: const Icon(
                            Icons.person_outline_rounded,
                            color: BioLensColors.forest,
                            size: 20,
                          ),
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 11,
                          ),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: BioLensColors.border,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(14),
                            borderSide: const BorderSide(
                              color: BioLensColors.forest,
                              width: 1.5,
                            ),
                          ),
                          filled: true,
                          fillColor: BioLensColors.surfaceSoft,
                        ),
                        icon: const Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: BioLensColors.forest,
                        ),
                        items: ["Male", "Female", "Other"].map((g) {
                          return DropdownMenuItem(
                            value: g,
                            child: Text(
                              g,
                              style: const TextStyle(
                                fontWeight: FontWeight.w700,
                                fontSize: 13.5,
                              ),
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          if (val != null) {
                            setModalState(() => childGender = val);
                          }
                        },
                      ),
                      const SizedBox(height: 16),

                      // 3. Date of Birth (with Automatically Calculated Age) & Blood Group
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  spacing: 4,
                                  runSpacing: 2,
                                  children: [
                                    const Text(
                                      "Date of Birth",
                                      style: TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w800,
                                        color: BioLensColors.textPrimary,
                                      ),
                                    ),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 6,
                                        vertical: 2,
                                      ),
                                      decoration: ShapeDecoration(
                                        color: BioLensColors.mint,
                                        shape: BioLensShapes.superellipse(
                                          radius: 8,
                                        ),
                                      ),
                                      child: Text(
                                        "${calculateAge(childDob)} yrs old",
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w800,
                                          color: BioLensColors.forest,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                InkWell(
                                  onTap: () async {
                                    final picked = await showDatePicker(
                                      context: context,
                                      initialDate: childDob,
                                      firstDate: DateTime(
                                        DateTime.now().year - 20,
                                      ),
                                      lastDate: DateTime.now(),
                                    );
                                    if (picked != null) {
                                      setModalState(() => childDob = picked);
                                    }
                                  },
                                  borderRadius: BorderRadius.circular(14),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: BioLensColors.surfaceSoft,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: BioLensColors.border,
                                      ),
                                    ),
                                    child: Row(
                                      children: [
                                        const Icon(
                                          Icons.cake_outlined,
                                          size: 18,
                                          color: BioLensColors.forest,
                                        ),
                                        const SizedBox(width: 8),
                                        Expanded(
                                          child: Text(
                                            "${childDob.year}-${childDob.month.toString().padLeft(2, '0')}-${childDob.day.toString().padLeft(2, '0')}",
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  "Blood Group",
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: BioLensColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 8),
                                DropdownButtonFormField<String>(
                                  initialValue: childBloodType,
                                  decoration: InputDecoration(
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 11,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: const BorderSide(
                                        color: BioLensColors.border,
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: const BorderSide(
                                        color: BioLensColors.forest,
                                        width: 1.5,
                                      ),
                                    ),
                                    filled: true,
                                    fillColor: BioLensColors.surfaceSoft,
                                  ),
                                  icon: const Icon(
                                    Icons.keyboard_arrow_down_rounded,
                                    color: BioLensColors.forest,
                                  ),
                                  items:
                                      [
                                        "A+",
                                        "A-",
                                        "B+",
                                        "B-",
                                        "O+",
                                        "O-",
                                        "AB+",
                                        "AB-",
                                        "Not Known",
                                      ].map((b) {
                                        return DropdownMenuItem(
                                          value: b,
                                          child: Text(
                                            b,
                                            style: const TextStyle(
                                              fontWeight: FontWeight.w700,
                                              fontSize: 13.5,
                                            ),
                                          ),
                                        );
                                      }).toList(),
                                  onChanged: (val) {
                                    if (val != null) {
                                      setModalState(() => childBloodType = val);
                                    }
                                  },
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Submit Button for Child
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            final name = childNameCtrl.text.trim();
                            if (name.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text("Please enter child's name"),
                                  backgroundColor: BioLensColors.warning,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                              return;
                            }
                            familyState.addChildProfile(
                              name: name,
                              relationship: "Child",
                              dob:
                                  "${childDob.year}-${childDob.month.toString().padLeft(2, '0')}-${childDob.day.toString().padLeft(2, '0')}",
                              gender: childGender,
                              bloodType: childBloodType,
                            );
                            Navigator.pop(ctx);
                            TopGlassNotificationManager.show(
                              title: "Child Profile Created",
                              message:
                                  "Added $name (Child - $childGender, ${calculateAge(childDob)} yrs).",
                              icon: Icons.child_care_rounded,
                              iconColor: BioLensColors.forest,
                            );
                            ScaffoldMessenger.of(context).showSnackBar(
                              SnackBar(
                                content: Text(
                                  "Child profile for $name created successfully!",
                                ),
                                backgroundColor: BioLensColors.forest,
                                behavior: SnackBarBehavior.floating,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(14),
                                ),
                              ),
                            );
                          },
                          icon: const Icon(
                            Icons.check_circle_rounded,
                            size: 18,
                          ),
                          label: const Text(
                            "Create Child Profile",
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: BioLensColors.forest,
                            foregroundColor: Colors.white,
                            shape: BioLensShapes.superellipse(
                              radius: 20,
                            ) as OutlinedBorder,
                            elevation: 0,
                          ),
                        ),
                      ),
                    ] else ...[
                      // 2. Search by Username
                      Text(
                        isInviteToMyProfile
                            ? "Search Person to Invite"
                            : "Search Profile to Request Access From",
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: BioLensColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: searchUsernameController,
                        decoration: InputDecoration(
                          hintText: "Type username (e.g. nimal_p, kamala_p)",
                          prefixIcon: const Icon(
                            Icons.alternate_email_rounded,
                            color: BioLensColors.forest,
                            size: 20,
                          ),
                          suffixIcon: searchUsernameController.text.isNotEmpty
                              ? IconButton(
                                  icon: const Icon(
                                    Icons.clear_rounded,
                                    size: 18,
                                  ),
                                  onPressed: () {
                                    setModalState(() {
                                      searchUsernameController.clear();
                                      selectedUser = null;
                                      searchResults = [];
                                    });
                                  },
                                )
                              : null,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(
                              color: BioLensColors.border,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(16),
                            borderSide: const BorderSide(
                              color: BioLensColors.forest,
                              width: 1.8,
                            ),
                          ),
                          filled: true,
                          fillColor: BioLensColors.surfaceSoft,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 13,
                          ),
                        ),
                        onChanged: (val) {
                          setModalState(() {
                            final clean = val
                                .trim()
                                .replaceAll('@', '')
                                .toLowerCase();
                            final exactMatches = sessionState.registeredAccounts
                                .where((u) => u.username.toLowerCase() == clean)
                                .toList();
                            if (exactMatches.isNotEmpty) {
                              selectedUser = exactMatches.first;
                              searchResults = [];
                            } else {
                              selectedUser = null;
                              if (val.trim().isEmpty) {
                                searchResults = [];
                              } else {
                                searchResults = sessionState
                                    .searchUsersByUsername(val);
                              }
                            }
                          });
                        },
                        onSubmitted: (val) {
                          final clean = val
                              .trim()
                              .replaceAll('@', '')
                              .toLowerCase();
                          final matches = sessionState.searchUsersByUsername(
                            clean,
                          );
                          if (matches.isNotEmpty) {
                            setModalState(() {
                              selectedUser = matches.first;
                              searchUsernameController.text =
                                  matches.first.username;
                              searchResults = [];
                            });
                          }
                        },
                      ),

                      // Selected user card
                      if (selectedUser != null) ...[
                        const SizedBox(height: 10),
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: ShapeDecoration(
                            color: BioLensColors.mint.withValues(alpha: 0.5),
                            shape: BioLensShapes.superellipse(
                              radius: 16,
                              side: BorderSide(
                                color: BioLensColors.forest.withValues(
                                  alpha: 0.25,
                                ),
                                width: 1.2,
                              ),
                            ),
                          ),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 18,
                                backgroundColor: BioLensColors.forest,
                                child: Text(
                                  selectedUser!.initials,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Text(
                                          "@${selectedUser!.username}",
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w900,
                                            color: BioLensColors.forest,
                                          ),
                                        ),
                                        const SizedBox(width: 6),
                                        const Icon(
                                          Icons.check_circle_rounded,
                                          size: 14,
                                          color: BioLensColors.forest,
                                        ),
                                      ],
                                    ),
                                    Text(
                                      selectedUser!.fullName,
                                      style: const TextStyle(
                                        fontSize: 12.5,
                                        color: BioLensColors.textSecondary,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                icon: const Icon(
                                  Icons.close_rounded,
                                  size: 18,
                                  color: BioLensColors.textMuted,
                                ),
                                tooltip: "Change user",
                                onPressed: () {
                                  setModalState(() {
                                    selectedUser = null;
                                    searchUsernameController.clear();
                                    searchResults = [];
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                      ],

                      // Relevant dropdown profile list according to typed text
                      if (searchResults.isNotEmpty && selectedUser == null) ...[
                        const SizedBox(height: 6),
                        Material(
                          color: Colors.white,
                          clipBehavior: Clip.antiAlias,
                          shape: BioLensShapes.superellipse(
                            radius: 16,
                            side: BorderSide(
                              color: BioLensColors.forest.withValues(
                                alpha: 0.25,
                              ),
                              width: 1.2,
                            ),
                          ),
                          elevation: 2,
                          shadowColor: BioLensColors.forest.withValues(
                            alpha: 0.2,
                          ),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 180),
                            child: ListView.separated(
                              shrinkWrap: true,
                              physics: const BouncingScrollPhysics(),
                              padding: const EdgeInsets.symmetric(vertical: 4),
                              itemCount: searchResults.length,
                              separatorBuilder: (ctx, index) => const Divider(
                                height: 1,
                                color: BioLensColors.border,
                              ),
                              itemBuilder: (ctx, index) {
                                final user = searchResults[index];
                                return ListTile(
                                  dense: true,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 2,
                                  ),
                                  leading: CircleAvatar(
                                    radius: 17,
                                    backgroundColor: BioLensColors.forest,
                                    child: Text(
                                      user.initials,
                                      style: const TextStyle(
                                        color: Colors.white,
                                        fontSize: 11,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  title: Text(
                                    "@${user.username}",
                                    style: const TextStyle(
                                      fontWeight: FontWeight.w800,
                                      fontSize: 13.5,
                                      color: BioLensColors.forest,
                                    ),
                                  ),
                                  subtitle: Text(
                                    user.fullName,
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: BioLensColors.textSecondary,
                                    ),
                                  ),
                                  trailing: const Icon(
                                    Icons.north_west_rounded,
                                    size: 16,
                                    color: BioLensColors.forest,
                                  ),
                                  onTap: () {
                                    setModalState(() {
                                      selectedUser = user;
                                      searchUsernameController.text =
                                          user.username;
                                      searchResults = [];
                                    });
                                  },
                                );
                              },
                            ),
                          ),
                        ),
                      ],

                      // If user typed a username not found in directory
                      if (searchUsernameController.text.trim().isNotEmpty &&
                          searchResults.isEmpty &&
                          selectedUser == null) ...[
                        const SizedBox(height: 8),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 8,
                          ),
                          decoration: BoxDecoration(
                            color: BioLensColors.mint.withValues(alpha: 0.3),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.info_outline_rounded,
                                size: 16,
                                color: BioLensColors.forest,
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  isInviteToMyProfile
                                      ? "Invite will be sent to @${searchUsernameController.text.trim().replaceAll('@', '')}"
                                      : "Access request will be sent to @${searchUsernameController.text.trim().replaceAll('@', '')}",
                                  style: const TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w700,
                                    color: BioLensColors.forest,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],

                      const SizedBox(height: 20),

                      // 3. Define Relationship (Single role: "Who is this person to me?")
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: BioLensColors.surfaceSoft,
                          borderRadius: BorderRadius.circular(20),
                          border: Border.all(
                            color: BioLensColors.border,
                            width: 1.1,
                          ),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Expanded(
                                  child: Text(
                                    "Who is this person to you?",
                                    style: TextStyle(
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w800,
                                      color: BioLensColors.textPrimary,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: () {
                                    setModalState(() {
                                      isCustomTheirRel = !isCustomTheirRel;
                                    });
                                  },
                                  style: TextButton.styleFrom(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 6,
                                      vertical: 2,
                                    ),
                                    minimumSize: Size.zero,
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: Text(
                                    isCustomTheirRel
                                        ? "Choose from list"
                                        : "Type custom",
                                    style: const TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w800,
                                      color: BioLensColors.forest,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            if (!isCustomTheirRel)
                              DropdownButtonFormField<String>(
                                initialValue: selectedTheirRel,
                                decoration: InputDecoration(
                                  prefixIcon: const Icon(
                                    Icons.people_outline_rounded,
                                    color: BioLensColors.forest,
                                    size: 18,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: const BorderSide(
                                      color: BioLensColors.border,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: const BorderSide(
                                      color: BioLensColors.forest,
                                      width: 1.8,
                                    ),
                                  ),
                                  filled: true,
                                  fillColor: Colors.white,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 11,
                                  ),
                                ),
                                icon: const Icon(
                                  Icons.keyboard_arrow_down_rounded,
                                  color: BioLensColors.forest,
                                ),
                                items: commonTheirRelationships.map((rel) {
                                  final isOther =
                                      rel == "Other (Type custom...)";
                                  return DropdownMenuItem<String>(
                                    value: rel,
                                    child: Text(
                                      rel,
                                      style: TextStyle(
                                        fontWeight: isOther
                                            ? FontWeight.w800
                                            : FontWeight.w600,
                                        color: isOther
                                            ? BioLensColors.forest
                                            : BioLensColors.textPrimary,
                                        fontSize: 13.5,
                                      ),
                                    ),
                                  );
                                }).toList(),
                                onChanged: (val) {
                                  if (val == null) return;
                                  setModalState(() {
                                    if (val == "Other (Type custom...)") {
                                      isCustomTheirRel = true;
                                    } else {
                                      selectedTheirRel = val;
                                    }
                                  });
                                },
                              )
                            else ...[
                              TextField(
                                controller: customTheirRelController,
                                decoration: InputDecoration(
                                  hintText: "e.g., Mother, Uncle, Grandfather",
                                  prefixIcon: const Icon(
                                    Icons.edit_note_rounded,
                                    color: BioLensColors.forest,
                                    size: 20,
                                  ),
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: const BorderSide(
                                      color: BioLensColors.border,
                                    ),
                                  ),
                                  focusedBorder: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(14),
                                    borderSide: const BorderSide(
                                      color: BioLensColors.forest,
                                      width: 1.8,
                                    ),
                                  ),
                                  filled: true,
                                  fillColor: Colors.white,
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 11,
                                  ),
                                ),
                                onChanged: (_) => setModalState(() {}),
                              ),
                              if (isSuccessfulProfile) ...[
                                const SizedBox(height: 12),
                                const Text(
                                  "Who are you to them?",
                                  style: TextStyle(
                                    fontSize: 13,
                                    fontWeight: FontWeight.w800,
                                    color: BioLensColors.textPrimary,
                                  ),
                                ),
                                const SizedBox(height: 6),
                                TextField(
                                  controller: customMyRelController,
                                  decoration: InputDecoration(
                                    hintText:
                                        "e.g., Son, Daughter, Ward, Caregiver",
                                    prefixIcon: const Icon(
                                      Icons.person_pin_rounded,
                                      color: BioLensColors.forest,
                                      size: 20,
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: const BorderSide(
                                        color: BioLensColors.border,
                                      ),
                                    ),
                                    focusedBorder: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(14),
                                      borderSide: const BorderSide(
                                        color: BioLensColors.forest,
                                        width: 1.8,
                                      ),
                                    ),
                                    filled: true,
                                    fillColor: Colors.white,
                                    contentPadding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 11,
                                    ),
                                  ),
                                  onChanged: (_) => setModalState(() {}),
                                ),
                              ],
                            ],
                            if (isSuccessfulProfile && !isCustomTheirRel) ...[
                              const SizedBox(height: 12),
                              // Auto-derived reciprocal role pill
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 10,
                                  vertical: 5,
                                ),
                                decoration: ShapeDecoration(
                                  color: BioLensColors.mint,
                                  shape: BioLensShapes.superellipse(radius: 10),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(
                                      Icons.sync_alt_rounded,
                                      size: 13,
                                      color: BioLensColors.forest,
                                    ),
                                    const SizedBox(width: 5),
                                    Text(
                                      "Their profile will see you as: $autoReciprocalRole",
                                      style: const TextStyle(
                                        fontSize: 11.5,
                                        fontWeight: FontWeight.w700,
                                        color: BioLensColors.forest,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),

                      const SizedBox(height: 18),

                      // 4. Access Role Selection
                      const Text(
                        "Access Role",
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: BioLensColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 10,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            avatar: Icon(
                              Icons.admin_panel_settings_rounded,
                              size: 16,
                              color: asAdmin
                                  ? BioLensColors.forest
                                  : BioLensColors.textMuted,
                            ),
                            label: const Text("Administrator"),
                            selected: asAdmin,
                            onSelected: (val) =>
                                setModalState(() => asAdmin = true),
                            selectedColor: BioLensColors.mint,
                            shape: BioLensShapes.superellipse(
                              radius: 12,
                            ) as OutlinedBorder,
                          ),
                          ChoiceChip(
                            avatar: Icon(
                              Icons.visibility_outlined,
                              size: 16,
                              color: !asAdmin
                                  ? BioLensColors.forest
                                  : BioLensColors.textMuted,
                            ),
                            label: const Text("View Access"),
                            selected: !asAdmin,
                            onSelected: (val) =>
                                setModalState(() => asAdmin = false),
                            selectedColor: BioLensColors.mint,
                            shape: BioLensShapes.superellipse(
                              radius: 12,
                            ) as OutlinedBorder,
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // 5. Submit Button (Send Invite vs Request Access)
                      SizedBox(
                        width: double.infinity,
                        child: ElevatedButton.icon(
                          onPressed: () {
                            final username = searchUsernameController.text
                                .trim()
                                .replaceAll('@', '');
                            if (username.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    "Please search or enter a username.",
                                  ),
                                  backgroundColor: BioLensColors.warning,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                              return;
                            }

                            if (resolvedTheirRel.isEmpty) {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                  content: Text(
                                    "Please specify who this person is to you.",
                                  ),
                                  backgroundColor: BioLensColors.warning,
                                  behavior: SnackBarBehavior.floating,
                                ),
                              );
                              return;
                            }

                            final String resolvedName =
                                selectedUser?.fullName ??
                                (username[0].toUpperCase() +
                                    username.substring(1));

                            // Send invitation or request with auto-derived reciprocal role
                            familyState.sendFamilyInvite(
                              username: username,
                              fullName: resolvedName,
                              inviteType: inviteType,
                              theirRelationshipToMe: resolvedTheirRel,
                              myRelationshipToThem: reciprocalRole,
                              role: asAdmin
                                  ? AccessRole.privileged
                                  : AccessRole.viewOnly,
                            );

                            Navigator.pop(ctx);

                            // Trigger notifications
                            if (isInviteToMyProfile) {
                              TopGlassNotificationManager.show(
                                title: "Invite Sent",
                                message:
                                    "Sent invite to @$username to access your profile as your $resolvedTheirRel.",
                                icon: Icons.mark_email_read_rounded,
                                iconColor: BioLensColors.forest,
                              );

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Row(
                                    children: [
                                      const Icon(
                                        Icons.outgoing_mail,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          "Invite sent to @$username to access your profile!",
                                        ),
                                      ),
                                    ],
                                  ),
                                  backgroundColor: BioLensColors.forest,
                                  behavior: SnackBarBehavior.floating,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              );
                            } else {
                              TopGlassNotificationManager.show(
                                title: "Access Requested",
                                message:
                                    "Sent caregiver request to @$username ($resolvedTheirRel) as their $reciprocalRole.",
                                icon: Icons.health_and_safety_outlined,
                                iconColor: BioLensColors.forest,
                              );

                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Row(
                                    children: [
                                      const Icon(
                                        Icons.health_and_safety_outlined,
                                        color: Colors.white,
                                        size: 20,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Text(
                                          "Caregiver access request sent to @$username!",
                                        ),
                                      ),
                                    ],
                                  ),
                                  backgroundColor: BioLensColors.forest,
                                  behavior: SnackBarBehavior.floating,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                ),
                              );
                            }
                          },
                          icon: Icon(
                            isInviteToMyProfile
                                ? Icons.send_rounded
                                : Icons.health_and_safety_outlined,
                            size: 18,
                            color: Colors.white,
                          ),
                          label: Text(
                            isInviteToMyProfile
                                ? "Send Invite"
                                : "Request Access",
                            style: const TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                              color: Colors.white,
                            ),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: BioLensColors.forest,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: BioLensShapes.superellipse(
                              radius: 20,
                            ) as OutlinedBorder,
                            elevation: 0,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
