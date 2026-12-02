import 'package:flutter/material.dart';

import '../data/morse.dart';
import '../theme/app_theme.dart';

/// A letter code drawn as solid dots and bars, in true 1 : 3 proportion.
class MorseGlyph extends StatelessWidget {
  const MorseGlyph(
    this.code, {
    super.key,
    this.unit = 10,
    this.color = AppColors.paper,
  });

  final String code;

  /// Diameter of a dot.
  final double unit;

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: describeCode(code),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < code.length; i++)
            Container(
              width: code[i] == '-' ? unit * 3 : unit,
              height: unit,
              margin: EdgeInsets.only(left: i == 0 ? 0 : unit * 0.8),
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(unit),
              ),
            ),
        ],
      ),
    );
  }
}
