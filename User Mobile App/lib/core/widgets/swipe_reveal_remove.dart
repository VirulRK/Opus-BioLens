import 'package:material_ui/material_ui.dart';
import 'package:biolens/core/theme/biolens_theme.dart';

class SwipeRevealRemoveWidget extends StatefulWidget {
  final Widget child;
  final VoidCallback onRemove;
  final String confirmTitle;
  final String confirmMessage;

  const SwipeRevealRemoveWidget({
    super.key,
    required this.child,
    required this.onRemove,
    this.confirmTitle = "Remove Item",
    this.confirmMessage = "Are you sure you want to remove this item?",
  });

  @override
  State<SwipeRevealRemoveWidget> createState() =>
      _SwipeRevealRemoveWidgetState();
}

class _SwipeRevealRemoveWidgetState extends State<SwipeRevealRemoveWidget>
    with SingleTickerProviderStateMixin {
  double _dragOffset = 0.0;
  final double _maxRevealWidth = 84.0;
  bool _isOpen = false;

  void _handleDragUpdate(DragUpdateDetails details) {
    setState(() {
      _dragOffset = (_dragOffset + details.primaryDelta!).clamp(
        0.0,
        _maxRevealWidth + 24.0,
      );
    });
  }

  void _handleDragEnd(DragEndDetails details) {
    if (_dragOffset > _maxRevealWidth * 0.45) {
      setState(() {
        _dragOffset = _maxRevealWidth;
        _isOpen = true;
      });
    } else {
      setState(() {
        _dragOffset = 0.0;
        _isOpen = false;
      });
    }
  }

  void _close() {
    if (_isOpen || _dragOffset > 0) {
      setState(() {
        _dragOffset = 0.0;
        _isOpen = false;
      });
    }
  }

  void _confirmAndRemove() {
    showDialog(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        title: Row(
          children: [
            const Icon(
              Icons.delete_outline_rounded,
              color: BioLensColors.danger,
              size: 24,
            ),
            const SizedBox(width: 8),
            Text(
              widget.confirmTitle,
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
            ),
          ],
        ),
        content: Text(
          widget.confirmMessage,
          style: const TextStyle(
            fontSize: 14.5,
            color: BioLensColors.textSecondary,
            height: 1.4,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx),
            child: const Text(
              "Cancel",
              style: TextStyle(
                color: BioLensColors.textMuted,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(dialogCtx);
              _close();
              widget.onRemove();
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: BioLensColors.danger,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
            ),
            child: const Text(
              "Remove",
              style: TextStyle(fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onHorizontalDragUpdate: _handleDragUpdate,
      onHorizontalDragEnd: _handleDragEnd,
      child: Stack(
        clipBehavior: Clip.none,
        alignment: Alignment.centerLeft,
        children: [
          // Background: Revealed Remove Action
          Positioned.fill(
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              decoration: ShapeDecoration(
                color: BioLensColors.dangerLight,
                shape: BioLensShapes.superellipse(radius: 20),
              ),
              alignment: Alignment.centerLeft,
              padding: const EdgeInsets.only(left: 14),
              child: InkWell(
                onTap: _confirmAndRemove,
                borderRadius: BorderRadius.circular(24),
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: const BoxDecoration(
                    color: BioLensColors.danger,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(
                    Icons.delete_forever_rounded,
                    color: Colors.white,
                    size: 26,
                  ),
                ),
              ),
            ),
          ),

          // Foreground: Draggable content
          Transform.translate(
            offset: Offset(_dragOffset, 0),
            child: widget.child,
          ),
        ],
      ),
    );
  }
}
