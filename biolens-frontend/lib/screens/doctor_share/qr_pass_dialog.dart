import 'package:flutter/material.dart';

import '../../models/biolens_models.dart';
import '../../theme/biolens_theme.dart';

class QrPassDialog extends StatelessWidget {
  final DoctorSharePassModel pass;

  const QrPassDialog({super.key, required this.pass});

  static void show(BuildContext context, DoctorSharePassModel pass) {
    showDialog(
      context: context,
      builder: (context) => QrPassDialog(pass: pass),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Top Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: BioLensColors.primaryLight,
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Text(
                "READY FOR DOCTOR TO SCAN",
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: BioLensColors.primaryDark,
                  letterSpacing: 0.8,
                ),
              ),
            ),
            const SizedBox(height: 10),

            // Pass Title
            const Text(
              "Consultation QR Pass #BL-84A",
              style: TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w900,
                color: BioLensColors.textPrimary,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              "${pass.reportsCount} Official Lab Reports • ${pass.expiryText}",
              style: const TextStyle(
                fontSize: 12,
                color: BioLensColors.textMuted,
              ),
            ),
            const SizedBox(height: 16),

            // Stylized Green QR Code Card (Matching 11.png)
            Container(
              width: 200,
              height: 200,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: BioLensColors.primaryDark, width: 3),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Expanded(
                    child: Center(
                      child: CustomPaint(
                        size: const Size(120, 120),
                        painter: _QrCodePainter(),
                      ),
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    pass.token,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w900,
                      color: BioLensColors.primaryDark,
                      letterSpacing: 1.0,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Audit Log Card
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: BioLensColors.mintBackground,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: BioLensColors.border),
              ),
              child: const Text(
                "Every scan is recorded in your Immutable Access Audit Log.",
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.5,
                  color: BioLensColors.textSecondary,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Buttons: Copy Link & Done
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      Navigator.pop(context);
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            "🔗 Shareable doctor link copied to clipboard!",
                          ),
                          backgroundColor: BioLensColors.primaryDark,
                          behavior: SnackBarBehavior.floating,
                        ),
                      );
                    },
                    icon: const Icon(
                      Icons.link,
                      size: 16,
                      color: BioLensColors.primaryDark,
                    ),
                    label: const Text(
                      "Copy Link",
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                        color: BioLensColors.primaryDark,
                      ),
                    ),
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      side: const BorderSide(color: BioLensColors.primary),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: ElevatedButton(
                    onPressed: () => Navigator.pop(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: BioLensColors.primaryDark,
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20),
                      ),
                    ),
                    child: const Text(
                      "Done",
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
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
}

class _QrCodePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = BioLensColors.primaryDark
      ..style = PaintingStyle.fill;

    // Corner box 1 (Top-Left)
    canvas.drawRect(const Rect.fromLTWH(5, 5, 45, 45), paint);
    canvas.drawRect(
      const Rect.fromLTWH(15, 15, 25, 25),
      Paint()..color = Colors.white,
    );
    canvas.drawRect(const Rect.fromLTWH(20, 20, 15, 15), paint);

    // Corner box 2 (Top-Right)
    canvas.drawRect(Rect.fromLTWH(size.width - 50, 5, 45, 45), paint);
    canvas.drawRect(
      Rect.fromLTWH(size.width - 40, 15, 25, 25),
      Paint()..color = Colors.white,
    );
    canvas.drawRect(Rect.fromLTWH(size.width - 35, 20, 15, 15), paint);

    // Corner box 3 (Bottom-Left)
    canvas.drawRect(Rect.fromLTWH(5, size.height - 50, 45, 45), paint);
    canvas.drawRect(
      Rect.fromLTWH(15, size.height - 40, 25, 25),
      Paint()..color = Colors.white,
    );
    canvas.drawRect(Rect.fromLTWH(20, size.height - 35, 15, 15), paint);

    // Center & Bottom-Right stylized matrix dots
    canvas.drawRect(
      Rect.fromLTWH(size.width - 45, size.height - 45, 12, 12),
      paint,
    );
    canvas.drawRect(
      Rect.fromLTWH(size.width - 25, size.height - 45, 12, 12),
      paint,
    );
    canvas.drawRect(
      Rect.fromLTWH(size.width - 45, size.height - 25, 12, 12),
      paint,
    );
    canvas.drawRect(
      Rect.fromLTWH(size.width - 25, size.height - 25, 12, 12),
      paint,
    );
    canvas.drawRect(
      Rect.fromLTWH(size.width / 2 - 6, size.height / 2 - 6, 12, 12),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
