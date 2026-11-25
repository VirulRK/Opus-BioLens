import 'package:flutter/material.dart';

import '../theme/biolens_theme.dart';

class NotificationsModalSheet extends StatelessWidget {
  const NotificationsModalSheet({super.key});

  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const NotificationsModalSheet(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Drag handle & Header
          Center(
            child: Container(
              width: 36,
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
                "Notifications",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: BioLensColors.textPrimary,
                ),
              ),
              IconButton(
                icon: const Icon(
                  Icons.close,
                  size: 20,
                  color: BioLensColors.textMuted,
                ),
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
          const SizedBox(height: 12),

          _buildNotificationItem(
            icon: Icons.local_hospital_outlined,
            iconColor: BioLensColors.primary,
            title: "New Lab Report Received",
            subtitle: "Asiri Health delivered 'Comprehensive Metabolic Panel'.",
            time: "10 mins ago",
          ),
          _buildNotificationItem(
            icon: Icons.auto_awesome,
            iconColor: Colors.deepPurple,
            title: "AI Health Analysis Ready",
            subtitle: "Plain-language summary & biomarker ranges are prepared.",
            time: "15 mins ago",
          ),
          _buildNotificationItem(
            icon: Icons.person_add_alt_1_outlined,
            iconColor: BioLensColors.warning,
            title: "Family Access Request",
            subtitle: "Nimal Perera (Brother) requested Privileged Access.",
            time: "2 hours ago",
          ),
          _buildNotificationItem(
            icon: Icons.qr_code_scanner,
            iconColor: BioLensColors.primaryDark,
            title: "Doctor QR Link Viewed",
            subtitle: "Dr. Perera accessed Token #BL-84A (Audit logged).",
            time: "Yesterday",
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationItem({
    required IconData icon,
    required Color iconColor,
    required String title,
    required String subtitle,
    required String time,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: BioLensColors.mintBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: BioLensColors.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: BioLensColors.textPrimary,
                      ),
                    ),
                    Text(
                      time,
                      style: const TextStyle(
                        fontSize: 11,
                        color: BioLensColors.textMuted,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(
                  subtitle,
                  style: const TextStyle(
                    fontSize: 12,
                    color: BioLensColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
