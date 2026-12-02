import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// Centres page content and keeps it readable on wide screens.
class PageFrame extends StatelessWidget {
  const PageFrame({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: child,
      ),
    );
  }
}

/// A button with a solid edge underneath that sinks when pressed, like the
/// telegraph key.
class KeyButton extends StatefulWidget {
  const KeyButton({
    super.key,
    required this.onPressed,
    required this.child,
    this.color = AppColors.lamp,
    this.foreground = AppColors.ink,
    this.edge = AppColors.lampShade,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    this.semanticLabel,
  });

  /// A button with an icon and a text label.
  KeyButton.label(
    String label, {
    Key? key,
    required VoidCallback? onPressed,
    IconData? icon,
    bool secondary = false,
  }) : this(
         key: key,
         onPressed: onPressed,
         color: secondary ? AppColors.raised : AppColors.lamp,
         foreground: secondary ? AppColors.paper : AppColors.ink,
         edge: secondary ? AppColors.abyss : AppColors.lampShade,
         child: Row(
           mainAxisSize: MainAxisSize.min,
           mainAxisAlignment: MainAxisAlignment.center,
           children: [
             if (icon != null) ...[
               Icon(icon, size: 22),
               const SizedBox(width: 8),
             ],
             Flexible(child: Text(label, textAlign: TextAlign.center)),
           ],
         ),
       );

  /// Null disables the button.
  final VoidCallback? onPressed;

  final Widget child;
  final Color color;
  final Color foreground;
  final Color edge;
  final EdgeInsets padding;
  final String? semanticLabel;

  @override
  State<KeyButton> createState() => _KeyButtonState();
}

class _KeyButtonState extends State<KeyButton> {
  static const _depth = 4.0;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    final radius = BorderRadius.circular(16);
    final sink = _pressed ? _depth - 1 : 0.0;

    return Semantics(
      button: true,
      enabled: enabled,
      label: widget.semanticLabel,
      excludeSemantics: widget.semanticLabel != null,
      onTap: widget.semanticLabel != null ? widget.onPressed : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 60),
        margin: EdgeInsets.only(top: sink, bottom: _depth - sink),
        decoration: BoxDecoration(
          borderRadius: radius,
          boxShadow: [
            BoxShadow(color: widget.edge, offset: Offset(0, _depth - sink)),
          ],
        ),
        child: Material(
          color: widget.color,
          borderRadius: radius,
          child: InkWell(
            borderRadius: radius,
            onTap: widget.onPressed,
            onHighlightChanged: (v) => setState(() => _pressed = v),
            focusColor: widget.foreground.withValues(alpha: 0.24),
            child: Padding(
              padding: widget.padding,
              child: IconTheme(
                data: IconThemeData(color: widget.foreground),
                child: DefaultTextStyle(
                  style: AppType.display(
                    18,
                    weight: 700,
                    color: widget.foreground,
                  ),
                  child: Center(
                    widthFactor: 1,
                    heightFactor: 1,
                    child: widget.child,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// One to three stars earned on a level.
class StarRow extends StatelessWidget {
  const StarRow(
    this.stars, {
    super.key,
    this.size = 16,
    this.color = AppColors.lampShade,
    this.emptyColor = AppColors.paperShade,
  });

  final int stars;
  final double size;
  final Color color;
  final Color emptyColor;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: '$stars of 3 stars',
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Icon(
              Icons.star_rounded,
              size: size,
              color: i < stars ? color : emptyColor,
            ),
        ],
      ),
    );
  }
}
