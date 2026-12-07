import 'dart:async';
import 'dart:ui';

import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/theme/biolens_theme.dart';

class TopGlassNotificationManager {
  static final GlobalKey<TopGlassNotificationBannerState> bannerKey =
      GlobalKey<TopGlassNotificationBannerState>();

  static void show({
    required String title,
    required String message,
    IconData icon = Icons.notifications_active_rounded,
    Color iconColor = BioLensColors.forest,
  }) {
    bannerKey.currentState?.show(
      title: title,
      message: message,
      icon: icon,
      iconColor: iconColor,
    );
  }
}

class TopGlassNotificationBanner extends StatefulWidget {
  final Widget child;

  const TopGlassNotificationBanner({super.key, required this.child});

  @override
  State<TopGlassNotificationBanner> createState() =>
      TopGlassNotificationBannerState();
}

class TopGlassNotificationBannerState extends State<TopGlassNotificationBanner>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<Offset> _offsetAnimation;
  late Animation<double> _fadeAnimation;

  Timer? _dismissTimer;
  String _title = "";
  String _message = "";
  IconData _icon = Icons.notifications_active_rounded;
  Color _iconColor = BioLensColors.forest;
  bool _isVisible = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
      reverseDuration: const Duration(milliseconds: 350),
    );

    _offsetAnimation =
        Tween<Offset>(
          begin: const Offset(0, -1.3),
          end: const Offset(0, 0),
        ).animate(
          CurvedAnimation(
            parent: _controller,
            curve: Curves.easeOutBack,
            reverseCurve: Curves.easeInCubic,
          ),
        );

    _fadeAnimation = Tween<double>(
      begin: 0.0,
      end: 1.0,
    ).animate(CurvedAnimation(parent: _controller, curve: Curves.easeOut));
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void show({
    required String title,
    required String message,
    IconData icon = Icons.notifications_active_rounded,
    Color iconColor = BioLensColors.forest,
  }) {
    _dismissTimer?.cancel();
    setState(() {
      _title = title;
      _message = message;
      _icon = icon;
      _iconColor = iconColor;
      _isVisible = true;
    });

    _controller.forward(from: 0.0);

    // Stays for exactly 3 seconds, then animates up and disappears
    _dismissTimer = Timer(const Duration(seconds: 3), () {
      if (mounted) {
        _controller.reverse().then((_) {
          if (mounted) {
            setState(() {
              _isVisible = false;
            });
          }
        });
      }
    });
  }

  void dismissNow() {
    _dismissTimer?.cancel();
    _controller.reverse().then((_) {
      if (mounted) {
        setState(() {
          _isVisible = false;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,

        if (_isVisible)
          Positioned(
            top: MediaQuery.of(context).padding.top + 10,
            left: 20,
            right: 20,
            child: SlideTransition(
              position: _offsetAnimation,
              child: FadeTransition(
                opacity: _fadeAnimation,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: GestureDetector(
                      onTap: dismissNow,
                      onVerticalDragUpdate: (details) {
                        if (details.primaryDelta != null &&
                            details.primaryDelta! < -4) {
                          dismissNow();
                        }
                      },
                      child: Material(
                        color: Colors.transparent,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(22),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.82),
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(
                                  color: BioLensColors.forest.withValues(
                                    alpha: 0.22,
                                  ),
                                  width: 1.4,
                                ),
                                boxShadow: [
                                  ...BioLensShapes.subtleGreenHalo,
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.06),
                                    blurRadius: 18,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: BioLensColors.mint.withValues(
                                        alpha: 0.85,
                                      ),
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: BioLensColors.forest.withValues(
                                          alpha: 0.2,
                                        ),
                                        width: 1.2,
                                      ),
                                    ),
                                    child: Icon(
                                      _icon,
                                      color: _iconColor,
                                      size: 20,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          _title,
                                          style: const TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w900,
                                            color: BioLensColors.forest,
                                            letterSpacing: -0.2,
                                          ),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                        const SizedBox(height: 2),
                                        Text(
                                          _message,
                                          style: const TextStyle(
                                            fontSize: 12.5,
                                            color: BioLensColors.textSecondary,
                                            fontWeight: FontWeight.w600,
                                            height: 1.2,
                                          ),
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  InkWell(
                                    onTap: dismissNow,
                                    borderRadius: BorderRadius.circular(16),
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      child: const Icon(
                                        Icons.close_rounded,
                                        size: 16,
                                        color: BioLensColors.textMuted,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
