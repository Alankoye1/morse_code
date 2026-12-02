import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

/// A ship's signal lamp that lights while a tone sounds. Tapping it plays the
/// signal again.
class SignalLamp extends StatelessWidget {
  const SignalLamp({
    super.key,
    required this.lit,
    required this.onTap,
    required this.semanticLabel,
    this.letter,
    this.size = 180,
  });

  final bool lit;
  final VoidCallback onTap;
  final String semanticLabel;

  /// Shown on the lens. A speaker icon is shown when null.
  final String? letter;

  final double size;

  @override
  Widget build(BuildContext context) {
    // Flashing is switched off for people who ask for reduced motion.
    final glowing = lit && !MediaQuery.disableAnimationsOf(context);
    final foreground = glowing ? AppColors.ink : AppColors.paper;

    return Semantics(
      button: true,
      label: semanticLabel,
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        type: MaterialType.transparency,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 40),
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: glowing ? AppColors.lamp : AppColors.abyss,
              border: Border.all(color: AppColors.raised, width: size * 0.06),
              boxShadow: [
                BoxShadow(
                  color: AppColors.lamp.withValues(alpha: glowing ? 0.65 : 0),
                  blurRadius: size * 0.32,
                  spreadRadius: size * 0.05,
                ),
              ],
            ),
            child: letter == null
                ? Icon(
                    Icons.volume_up_rounded,
                    size: size * 0.38,
                    color: foreground,
                  )
                : Padding(
                    padding: EdgeInsets.all(size * 0.14),
                    child: FittedBox(
                      child: Text(
                        letter!,
                        style: AppType.display(size * 0.5, color: foreground),
                      ),
                    ),
                  ),
          ),
        ),
      ),
    );
  }
}
