import 'dart:math';

import 'package:flutter/material.dart';

import '../data/morse.dart';
import '../theme/app_theme.dart';

/// The paper tape of a telegraph register, with signals inked on it.
///
/// When the marks are wider than the tape it scrolls so that the newest mark
/// stays in view.
class PaperTape extends StatelessWidget {
  const PaperTape({
    super.key,
    required this.code,
    this.revealed,
    this.placeholder = '',
    this.height = 76,
    this.markSize = 14,
  });

  /// Dots, dashes, spaces between letters and `/` between words.
  final String code;

  /// How many dots and dashes are inked. Null inks them all.
  final int? revealed;

  /// Shown while the tape is blank.
  final String placeholder;

  final double height;
  final double markSize;

  @override
  Widget build(BuildContext context) {
    final visible = _visibleCode();
    return Semantics(
      label: visible.isEmpty
          ? 'Blank paper tape. $placeholder'
          : 'Paper tape: ${describeCode(visible)}',
      excludeSemantics: true,
      child: SizedBox(
        height: height,
        width: double.infinity,
        child: CustomPaint(
          painter: _TapePainter(visible, markSize),
          child: visible.isEmpty && placeholder.isNotEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: Text(
                      placeholder,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      style: const TextStyle(
                        color: Color(0xFF55618A),
                        fontSize: 14,
                      ),
                    ),
                  ),
                )
              : null,
        ),
      ),
    );
  }

  String _visibleCode() {
    final limit = revealed;
    if (limit == null) return code;
    var count = 0;
    for (var i = 0; i < code.length; i++) {
      if (code[i] == '.' || code[i] == '-') {
        if (count == limit) return code.substring(0, i);
        count++;
      }
    }
    return code;
  }
}

class _TapePainter extends CustomPainter {
  const _TapePainter(this.code, this.mark);

  final String code;
  final double mark;

  @override
  void paint(Canvas canvas, Size size) {
    const tooth = 6.0;
    final teeth = max(1, (size.height / 12).round());
    final step = size.height / teeth;

    // Torn ends.
    final strip = Path()..moveTo(tooth, 0);
    strip.lineTo(size.width - tooth, 0);
    for (var i = 0; i < teeth; i++) {
      strip
        ..lineTo(size.width, step * (i + 0.5))
        ..lineTo(size.width - tooth, step * (i + 1));
    }
    strip.lineTo(tooth, size.height);
    for (var i = teeth; i > 0; i--) {
      strip
        ..lineTo(0, step * (i - 0.5))
        ..lineTo(tooth, step * (i - 1));
    }
    strip.close();

    canvas.drawPath(
      strip.shift(const Offset(0, 4)),
      Paint()..color = AppColors.abyss.withValues(alpha: 0.55),
    );
    canvas.drawPath(strip, Paint()..color = AppColors.paper);

    // Feed holes.
    final hole = Paint()..color = AppColors.paperShade;
    for (var x = 18.0; x < size.width - 12; x += 18) {
      canvas.drawCircle(Offset(x, 8), 2.5, hole);
      canvas.drawCircle(Offset(x, size.height - 8), 2.5, hole);
    }

    _paintMarks(canvas, size);
  }

  void _paintMarks(Canvas canvas, Size size) {
    const inset = 22.0;
    final marks = <Rect>[];
    var x = 0.0;
    var gap = 0.0;
    for (final symbol in code.split('')) {
      switch (symbol) {
        case '.' || '-':
          if (marks.isNotEmpty) x += gap == 0 ? mark * 0.7 : gap;
          final width = symbol == '.' ? mark : mark * 3;
          marks.add(Rect.fromLTWH(x, (size.height - mark) / 2, width, mark));
          x += width;
          gap = 0;
        case ' ':
          gap = max(gap, mark * 2);
        case '/':
          gap = mark * 4;
      }
    }
    if (marks.isEmpty) return;

    final room = size.width - inset * 2;
    final shift = x <= room ? (size.width - x) / 2 : size.width - inset - x;

    canvas.save();
    canvas.clipRect(Rect.fromLTRB(10, 0, size.width - 10, size.height));
    final ink = Paint()..color = AppColors.ink;
    for (final rect in marks) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          rect.shift(Offset(shift, 0)),
          Radius.circular(mark),
        ),
        ink,
      );
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_TapePainter old) => old.code != code || old.mark != mark;
}
