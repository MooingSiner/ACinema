import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/acinema_theme.dart';

/// TV-remote & D-pad friendly focusable wrapper with crisp scale, glow border,
/// smooth auto-scroll into view, and mouse/touch compatibility.
class TvFocusable extends StatefulWidget {
  const TvFocusable({
    super.key,
    required this.child,
    this.onPressed,
    this.onFocusChange,
    this.autofocus = false,
    this.focusNode,
    this.borderRadius = const BorderRadius.all(Radius.circular(12)),
    this.focusScale = 1.06,
    this.focusBorderWidth = 3.5,
    this.focusBorderColor,
    this.showFocusGlow = true,
  });

  final Widget child;
  final VoidCallback? onPressed;
  final ValueChanged<bool>? onFocusChange;
  final bool autofocus;
  final FocusNode? focusNode;
  final BorderRadius borderRadius;
  final double focusScale;
  final double focusBorderWidth;
  final Color? focusBorderColor;
  final bool showFocusGlow;

  @override
  State<TvFocusable> createState() => _TvFocusableState();
}

class _TvFocusableState extends State<TvFocusable> {
  bool _isFocused = false;
  bool _isHovered = false;

  bool get _highlighted => _isFocused || _isHovered;

  void _handleFocusChange(bool hasFocus) {
    if (_isFocused != hasFocus) {
      setState(() => _isFocused = hasFocus);
    }
    widget.onFocusChange?.call(hasFocus);
    if (hasFocus && mounted) {
      Scrollable.ensureVisible(
        context,
        alignment: 0.35,
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeOutCubic,
      );
    }
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    if (key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.gameButtonA ||
        key == LogicalKeyboardKey.space) {
      widget.onPressed?.call();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.acinemaColors;
    final resolvedBorderColor = widget.focusBorderColor ?? palette.focusBorder;

    return Focus(
      focusNode: widget.focusNode,
      autofocus: widget.autofocus,
      onFocusChange: _handleFocusChange,
      onKeyEvent: _handleKeyEvent,
      child: MouseRegion(
        cursor: widget.onPressed != null
            ? SystemMouseCursors.click
            : SystemMouseCursors.basic,
        onEnter: (_) => setState(() => _isHovered = true),
        onExit: (_) => setState(() => _isHovered = false),
        child: GestureDetector(
          onTap: widget.onPressed,
          child: AnimatedScale(
            scale: _highlighted ? widget.focusScale : 1.0,
            duration: const Duration(milliseconds: 160),
            curve: Curves.easeOutCubic,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              decoration: BoxDecoration(
                borderRadius: widget.borderRadius,
                border: Border.all(
                  color: _highlighted
                      ? resolvedBorderColor
                      : Colors.transparent,
                  width: widget.focusBorderWidth,
                ),
                boxShadow: _highlighted && widget.showFocusGlow
                    ? [
                        BoxShadow(
                          color: Colors.black.withValues(
                            alpha: palette.isDark ? 0.55 : 0.16,
                          ),
                          blurRadius: 18,
                          spreadRadius: 2,
                          offset: const Offset(0, 8),
                        ),
                        BoxShadow(
                          color: palette.focusGlow.withValues(alpha: 0.32),
                          blurRadius: 14,
                        ),
                      ]
                    : const [],
              ),
              child: ClipRRect(
                borderRadius: widget.borderRadius,
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class TvActionButton extends StatelessWidget {
  const TvActionButton({
    super.key,
    required this.label,
    required this.icon,
    required this.onPressed,
    this.isPrimary = false,
    this.onDarkBackdrop = false,
    this.autofocus = false,
    this.compact = false,
  });

  final String label;
  final IconData icon;
  final VoidCallback onPressed;
  final bool isPrimary;
  final bool onDarkBackdrop;
  final bool autofocus;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = context.acinemaColors;
    final bgColor = isPrimary
        ? palette.primary
        : (onDarkBackdrop
            ? Colors.white.withValues(alpha: 0.18)
            : palette.secondaryButtonBg);
    final fgColor = (isPrimary || onDarkBackdrop)
        ? Colors.white
        : palette.secondaryButtonText;

    return TvFocusable(
      autofocus: autofocus,
      onPressed: onPressed,
      focusScale: 1.06,
      focusBorderColor: onDarkBackdrop ? Colors.white : null,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 16 : 26,
          vertical: compact ? 12 : 15,
        ),
        decoration: BoxDecoration(
          color: bgColor,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: compact ? 20 : 24, color: fgColor),
            const SizedBox(width: 10),
            Text(
              label,
              style: TextStyle(
                color: fgColor,
                fontWeight: FontWeight.w800,
                fontSize: compact ? 14.5 : 16.5,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
