import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:biolens/core/models/models.dart';
import 'package:biolens/core/theme/biolens_theme.dart';

class QrPassDialog extends StatefulWidget {
  final DoctorSharePassModel pass;

  const QrPassDialog({super.key, required this.pass});

  static void show(BuildContext context, DoctorSharePassModel pass) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withValues(alpha: 0.5),
      builder: (context) => QrPassDialog(pass: pass),
    );
  }

  @override
  State<QrPassDialog> createState() => _QrPassDialogState();
}

class _QrPassDialogState extends State<QrPassDialog> {
  String? _toastMessage;
  Timer? _toastTimer;

  void _showConfirmation(String message) {
    _toastTimer?.cancel();
    setState(() {
      _toastMessage = message;
    });

    _toastTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) {
        setState(() {
          _toastMessage = null;
        });
      }
    });

    // Also surface an overlay toast on top of the overall screen UI
    _showGlobalScreenToast(message);
  }

  void _showGlobalScreenToast(String message) {
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (ctx) => Positioned(
        top: MediaQuery.of(ctx).padding.top + 16,
        left: 20,
        right: 20,
        child: Material(
          color: Colors.transparent,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            decoration: ShapeDecoration(
              color: BioLensColors.forest,
              shape: BioLensShapes.superellipse(radius: 16),
              shadows: [
                BoxShadow(
                  color: BioLensColors.forest.withValues(alpha: 0.35),
                  blurRadius: 16,
                  offset: const Offset(0, 6),
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.check_rounded,
                    color: BioLensColors.forest,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    message,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    overlay.insert(entry);
    Future.delayed(const Duration(seconds: 3), () {
      if (entry.mounted) {
        entry.remove();
      }
    });
  }

  @override
  void dispose() {
    _toastTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pass = widget.pass;

    return Dialog(
      shape: BioLensShapes.superellipse(radius: 28) as OutlinedBorder,
      backgroundColor: Colors.white,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 22),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              // Top Bar: Title on left, Correct/Done Arrow Button on Top Right
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const Text(
                    "Doctor QR Pass",
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.w900,
                      color: BioLensColors.textPrimary,
                      letterSpacing: -0.4,
                    ),
                  ),

                  // Done Button as a Correct / Checkmark Button on Top Right
                  InkWell(
                    onTap: () => Navigator.pop(context),
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: ShapeDecoration(
                        color: BioLensColors.forest,
                        shape: BioLensShapes.superellipse(radius: 13),
                        shadows: [
                          BoxShadow(
                            color: BioLensColors.forest.withValues(alpha: 0.28),
                            blurRadius: 8,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.check_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),

              // In-Dialog Top Confirmation Banner (Animated when copied)
              if (_toastMessage != null) ...[
                AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 10,
                  ),
                  decoration: ShapeDecoration(
                    color: BioLensColors.mint,
                    shape: BioLensShapes.superellipse(
                      radius: 14,
                      side: BorderSide(
                        color: BioLensColors.forest.withValues(alpha: 0.3),
                      ),
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.check_circle_rounded,
                        color: BioLensColors.forest,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _toastMessage!,
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: BioLensColors.forest,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],

              // Optional Named Family Doctor Label
              if (pass.doctorName != null && pass.doctorName!.isNotEmpty) ...[
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 9,
                  ),
                  decoration: ShapeDecoration(
                    color: BioLensColors.attentionLight,
                    shape: BioLensShapes.superellipse(
                      radius: 14,
                      side: BorderSide(
                        color: BioLensColors.warning.withValues(alpha: 0.35),
                      ),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(
                        Icons.medical_services_outlined,
                        size: 16,
                        color: BioLensColors.attention,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          "Family Doctor: ${pass.doctorName}",
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: BioLensColors.attention,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
              ],

              // 1. Highlight Duration
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: ShapeDecoration(
                  color: BioLensColors.mint,
                  shape: BioLensShapes.superellipse(radius: 16),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      pass.isUntilRevoked
                          ? Icons.verified_user_outlined
                          : Icons.timer_outlined,
                      size: 18,
                      color: BioLensColors.forest,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        pass.isUntilRevoked
                            ? "UNTIL REVOKED • 90-DAY REVIEW"
                            : "${pass.expiryText.toUpperCase()} • ${pass.timeRemaining}",
                        style: const TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w900,
                          color: BioLensColors.forest,
                          letterSpacing: 0.4,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),

              // 2. Highlight Selected Report Names
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: ShapeDecoration(
                  color: BioLensColors.scaffoldBackground,
                  shape: BioLensShapes.superellipse(
                    radius: 16,
                    side: const BorderSide(
                      color: BioLensColors.border,
                      width: 1.1,
                    ),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const Icon(
                          Icons.description_outlined,
                          size: 15,
                          color: BioLensColors.forest,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          "Shared Records (${pass.reportTitles.length}):",
                          style: const TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w800,
                            color: BioLensColors.textPrimary,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    ...pass.reportTitles.map(
                      (title) => Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 3),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              "• ",
                              style: TextStyle(
                                color: BioLensColors.forest,
                                fontWeight: FontWeight.w900,
                                fontSize: 13,
                              ),
                            ),
                            Expanded(
                              child: Text(
                                title,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w600,
                                  color: BioLensColors.textSecondary,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 3. Stylized Green QR Code Card
              Container(
                width: 190,
                height: 190,
                padding: const EdgeInsets.all(16),
                decoration: ShapeDecoration(
                  color: Colors.white,
                  shape: BioLensShapes.superellipse(
                    radius: 24,
                    side: const BorderSide(
                      color: BioLensColors.forest,
                      width: 2.5,
                    ),
                  ),
                  shadows: [
                    BoxShadow(
                      color: BioLensColors.forest.withValues(alpha: 0.12),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Center(
                        child: CustomPaint(
                          size: const Size(116, 116),
                          painter: _QrCodePainter(),
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      pass.token,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w900,
                        color: BioLensColors.forest,
                        letterSpacing: 1.2,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // 4. Shortened Link under the QR Code
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 9,
                ),
                decoration: ShapeDecoration(
                  color: BioLensColors.mint,
                  shape: BioLensShapes.superellipse(radius: 14),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(
                      Icons.link_rounded,
                      size: 16,
                      color: BioLensColors.forest,
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        pass.shortUrl,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                          color: BioLensColors.forest,
                          letterSpacing: 0.3,
                        ),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),

              // 5. Alphanumeric 8-Character Access Code under the shortened link
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 10,
                ),
                decoration: ShapeDecoration(
                  color: BioLensColors.scaffoldBackground,
                  shape: BioLensShapes.superellipse(
                    radius: 16,
                    side: const BorderSide(
                      color: BioLensColors.border,
                      width: 1.2,
                    ),
                  ),
                ),
                child: Column(
                  children: [
                    const Text(
                      "ACCESS CODE",
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        color: BioLensColors.textMuted,
                        letterSpacing: 0.8,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      pass.otp,
                      style: BioLensTypography.style(
                        fontSize: 21,
                        fontWeight: FontWeight.w900,
                        color: BioLensColors.forest,
                        letterSpacing: 3.5,
                        isMono: true,
                      ),
                    ),
                    if (pass.requiresFreshOtp) ...[
                      const SizedBox(height: 5),
                      const Text(
                        "Fresh OTP required on each new device",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w600,
                          color: BioLensColors.textSecondary,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),

              // 6. Action Buttons: Copy Link & Copy Code (Does NOT dismiss dialog, shows confirmation)
              Row(
                children: [
                  // Button 1: Copy Link
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: pass.shortUrl));
                        _showConfirmation(
                          "Link copied to clipboard (${pass.shortUrl})",
                        );
                      },
                      icon: const Icon(
                        Icons.link_rounded,
                        size: 17,
                        color: BioLensColors.forest,
                      ),
                      label: const Text(
                        "Copy Link",
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: BioLensColors.forest,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        side: const BorderSide(
                          color: BioLensColors.forest,
                          width: 1.4,
                        ),
                        shape: BioLensShapes.superellipse(
                          radius: 18,
                        ) as OutlinedBorder,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),

                  // Button 2: Copy Code
                  Expanded(
                    child: ElevatedButton.icon(
                      onPressed: () {
                        Clipboard.setData(ClipboardData(text: pass.otp));
                        _showConfirmation(
                          "Access code copied to clipboard (${pass.otp})",
                        );
                      },
                      icon: const Icon(
                        Icons.copy_rounded,
                        size: 16,
                        color: Colors.white,
                      ),
                      label: const Text(
                        "Copy Code",
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: Colors.white,
                        ),
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: BioLensColors.forest,
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        elevation: 1.5,
                        shape: BioLensShapes.superellipse(
                          radius: 18,
                        ) as OutlinedBorder,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _QrCodePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = BioLensColors.forest
      ..style = PaintingStyle.fill;

    // Corner box 1 (Top-Left)
    canvas.drawRect(const Rect.fromLTWH(5, 5, 42, 42), paint);
    canvas.drawRect(
      const Rect.fromLTWH(14, 14, 24, 24),
      Paint()..color = Colors.white,
    );
    canvas.drawRect(const Rect.fromLTWH(19, 19, 14, 14), paint);

    // Corner box 2 (Top-Right)
    canvas.drawRect(Rect.fromLTWH(size.width - 47, 5, 42, 42), paint);
    canvas.drawRect(
      Rect.fromLTWH(size.width - 38, 14, 24, 24),
      Paint()..color = Colors.white,
    );
    canvas.drawRect(Rect.fromLTWH(size.width - 33, 19, 14, 14), paint);

    // Corner box 3 (Bottom-Left)
    canvas.drawRect(Rect.fromLTWH(5, size.height - 47, 42, 42), paint);
    canvas.drawRect(
      Rect.fromLTWH(14, size.height - 38, 24, 24),
      Paint()..color = Colors.white,
    );
    canvas.drawRect(Rect.fromLTWH(19, size.height - 33, 14, 14), paint);

    // Center & Matrix stylized dots
    canvas.drawRect(
      Rect.fromLTWH(size.width - 42, size.height - 42, 11, 11),
      paint,
    );
    canvas.drawRect(
      Rect.fromLTWH(size.width - 24, size.height - 42, 11, 11),
      paint,
    );
    canvas.drawRect(
      Rect.fromLTWH(size.width - 42, size.height - 24, 11, 11),
      paint,
    );
    canvas.drawRect(
      Rect.fromLTWH(size.width - 24, size.height - 24, 11, 11),
      paint,
    );
    canvas.drawRect(
      Rect.fromLTWH(size.width / 2 - 5, size.height / 2 - 5, 11, 11),
      paint,
    );
    canvas.drawRect(
      Rect.fromLTWH(size.width / 2 - 20, size.height / 2 + 10, 10, 10),
      paint,
    );
    canvas.drawRect(
      Rect.fromLTWH(size.width / 2 + 10, size.height / 2 - 20, 10, 10),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
