import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/theme/biolens_theme.dart';

class BioLensBottomNavBar extends StatefulWidget {
  final int selectedIndex;
  final ValueChanged<int> onTabSelected;

  const BioLensBottomNavBar({
    super.key,
    required this.selectedIndex,
    required this.onTabSelected,
  });

  @override
  State<BioLensBottomNavBar> createState() => _BioLensBottomNavBarState();
}

class _BioLensBottomNavBarState extends State<BioLensBottomNavBar> {
  int? _hoveredIndex;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: const Border(
          top: BorderSide(color: BioLensColors.border, width: 1.2),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: SafeArea(
        top: false,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceAround,
          children: [
            _buildNavItem(
              index: 0,
              label: "Home",
              icon: Icons.home_rounded,
              unselectedIcon: Icons.home_outlined,
            ),
            _buildNavItem(
              index: 1,
              label: "Reports",
              icon: Icons.description_rounded,
              unselectedIcon: Icons.description_outlined,
            ),
            // Prominent Center AI Chat Action with Halo Glow
            _buildCenterAiButton(),
            _buildNavItem(
              index: 3,
              label: "Doctor",
              icon: Icons.share_location_rounded,
              unselectedIcon: Icons.share_location_outlined,
            ),
            _buildNavItem(
              index: 4,
              label: "Family",
              icon: Icons.people_rounded,
              unselectedIcon: Icons.people_outline_rounded,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNavItem({
    required int index,
    required String label,
    required IconData icon,
    required IconData unselectedIcon,
  }) {
    final bool isSelected = widget.selectedIndex == index;
    final bool isHovered = _hoveredIndex == index;
    final color = isSelected
        ? BioLensColors.forest
        : (isHovered ? BioLensColors.forest : BioLensColors.textMuted);

    return Expanded(
      child: MouseRegion(
        onEnter: (_) => setState(() => _hoveredIndex = index),
        onExit: (_) => setState(() => _hoveredIndex = null),
        child: InkWell(
          onTap: () => widget.onTabSelected(index),
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Icon with Hover & Selected Halo Effect
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                curve: Curves.easeOutCubic,
                padding: const EdgeInsets.all(7),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected
                      ? BioLensColors.mint
                      : (isHovered
                            ? BioLensColors.mint.withValues(alpha: 0.6)
                            : Colors.transparent),
                  boxShadow: isSelected
                      ? [
                          BoxShadow(
                            color: BioLensColors.forest.withValues(alpha: 0.22),
                            blurRadius: 14,
                            spreadRadius: 3,
                          ),
                        ]
                      : (isHovered
                            ? [
                                BoxShadow(
                                  color: BioLensColors.emerald.withValues(
                                    alpha: 0.18,
                                  ),
                                  blurRadius: 12,
                                  spreadRadius: 2,
                                ),
                              ]
                            : []),
                ),
                child: Icon(
                  isSelected ? icon : unselectedIcon,
                  size: 24,
                  color: color,
                ),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected
                        ? FontWeight.w800
                        : (isHovered ? FontWeight.w700 : FontWeight.w500),
                    color: color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCenterAiButton() {
    final bool isSelected = widget.selectedIndex == 2;
    final bool isHovered = _hoveredIndex == 2;

    return Expanded(
      child: MouseRegion(
        onEnter: (_) => setState(() => _hoveredIndex = 2),
        onExit: (_) => setState(() => _hoveredIndex = null),
        child: InkWell(
          onTap: () => widget.onTabSelected(2),
          splashColor: Colors.transparent,
          highlightColor: Colors.transparent,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // AI Circle Button with Dynamic Aura / Radiant Halo Effect
              AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: BioLensColors.forest,
                  shape: BoxShape.circle,
                  boxShadow: isSelected
                      ? [
                          // Selected glowing halo
                          BoxShadow(
                            color: BioLensColors.emerald.withValues(
                              alpha: 0.55,
                            ),
                            blurRadius: 20,
                            spreadRadius: 4,
                          ),
                          BoxShadow(
                            color: BioLensColors.forest.withValues(alpha: 0.35),
                            blurRadius: 10,
                            offset: const Offset(0, 3),
                          ),
                        ]
                      : (isHovered
                            ? [
                                // Hover halo
                                BoxShadow(
                                  color: BioLensColors.emerald.withValues(
                                    alpha: 0.45,
                                  ),
                                  blurRadius: 16,
                                  spreadRadius: 3,
                                ),
                                BoxShadow(
                                  color: BioLensColors.forest.withValues(
                                    alpha: 0.25,
                                  ),
                                  blurRadius: 8,
                                  offset: const Offset(0, 2),
                                ),
                              ]
                            : [
                                BoxShadow(
                                  color: BioLensColors.forest.withValues(
                                    alpha: 0.3,
                                  ),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ]),
                ),
                child: const Icon(
                  Icons.auto_awesome,
                  color: Colors.white,
                  size: 22,
                ),
              ),
              const SizedBox(height: 3),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  "AI Chat",
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected
                        ? BioLensColors.forest
                        : BioLensColors.textMuted,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
