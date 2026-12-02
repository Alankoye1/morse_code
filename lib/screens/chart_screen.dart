import 'package:flutter/material.dart';

import '../app.dart';
import '../audio/morse_player.dart';
import '../data/morse.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/morse_glyph.dart';
import '../widgets/paper_tape.dart';

/// Reference: the Morse tree and a table of codes. Tapping a character plays it.
class ChartScreen extends StatefulWidget {
  const ChartScreen({super.key});

  @override
  State<ChartScreen> createState() => _ChartScreenState();
}

class _ChartScreenState extends State<ChartScreen> {
  late MorsePlayer _player;
  bool _showTree = true;
  String? _selected;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _player = AppScope.of(context).player;
  }

  void _play(String character) {
    setState(() => _selected = character);
    _player.play(allCodes[character]!, owner: this);
  }

  @override
  Widget build(BuildContext context) {
    final progress = AppScope.of(context).progress;
    final selected = _selected;

    return PageFrame(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text('Chart', style: AppType.display(34)),
                const SizedBox(height: 12),
                SegmentedButton<bool>(
                  segments: const [
                    ButtonSegment(value: true, label: Text('Tree')),
                    ButtonSegment(value: false, label: Text('Table')),
                  ],
                  selected: {_showTree},
                  onSelectionChanged: (value) =>
                      setState(() => _showTree = value.first),
                ),
                const SizedBox(height: 12),
                ListenableBuilder(
                  listenable: _player,
                  builder: (context, _) => PaperTape(
                    code: selected == null ? '' : allCodes[selected]!,
                    revealed: _player.sentCount(this),
                    placeholder: 'Tap a character to hear it',
                    height: 60,
                    markSize: 12,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: progress,
              builder: (context, _) => _showTree
                  ? _Tree(
                      learned: progress.learnedLetters.toSet(),
                      selected: selected,
                      onTap: _play,
                    )
                  : _Table(selected: selected, onTap: _play),
            ),
          ),
        ],
      ),
    );
  }
}

/// The Morse tree, drawn sideways. Reading from the left, each dot goes up and
/// each dash goes down.
class _Tree extends StatelessWidget {
  const _Tree({
    required this.learned,
    required this.selected,
    required this.onTap,
  });

  final Set<String> learned;
  final String? selected;
  final ValueChanged<String> onTap;

  static const _rowHeight = 42.0;
  static const _node = 40.0;
  static const _depth = 4;

  static Offset _position(String code, Size size) {
    final slots = 1 << code.length;
    var index = 0;
    for (var i = 0; i < code.length; i++) {
      index = index * 2 + (code[i] == '-' ? 1 : 0);
    }
    final x = _node / 2 + (size.width - _node) * code.length / _depth;
    return Offset(x, size.height * (index + 0.5) / slots);
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
      children: [
        Text(
          'Start at the left. A dot goes up, a dash goes down. '
          'Letters you have learned are printed white.',
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final size = Size(constraints.maxWidth, _rowHeight * 16);
            return SizedBox.fromSize(
              size: size,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(painter: const _BranchPainter()),
                  ),
                  Positioned(
                    left: _position('', size).dx - 8,
                    top: _position('', size).dy - 8,
                    child: const CircleAvatar(
                      radius: 8,
                      backgroundColor: AppColors.lamp,
                    ),
                  ),
                  for (final entry in letterCodes.entries)
                    Positioned(
                      left: _position(entry.value, size).dx - _node / 2,
                      top: _position(entry.value, size).dy - _node / 2,
                      width: _node,
                      height: _node,
                      child: _nodeFor(entry.key, entry.value),
                    ),
                ],
              ),
            );
          },
        ),
      ],
    );
  }

  Widget _nodeFor(String letter, String code) {
    final color = letter == selected
        ? AppColors.lamp
        : learned.contains(letter)
        ? AppColors.paper
        : AppColors.raised;
    final foreground = color == AppColors.raised
        ? AppColors.paper
        : AppColors.ink;
    return Semantics(
      button: true,
      label: '$letter, ${describeCode(code)}',
      excludeSemantics: true,
      onTap: () => onTap(letter),
      child: Material(
        color: color,
        shape: const CircleBorder(),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: () => onTap(letter),
          child: Center(
            child: Text(
              letter,
              textScaler: TextScaler.noScaling,
              style: AppType.display(20, color: foreground),
            ),
          ),
        ),
      ),
    );
  }
}

class _BranchPainter extends CustomPainter {
  const _BranchPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final line = Paint()
      ..color = AppColors.mist.withValues(alpha: 0.45)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;
    final mark = Paint()..color = AppColors.mist;

    for (final code in letterCodes.values) {
      final from = _Tree._position(code.substring(0, code.length - 1), size);
      final to = _Tree._position(code, size);
      final bend = (from.dx + to.dx) / 2;
      canvas.drawPath(
        Path()
          ..moveTo(from.dx, from.dy)
          ..cubicTo(bend, from.dy, bend, to.dy, to.dx, to.dy),
        line,
      );
      // Each branch carries the signal that leads along it.
      final middle = Offset(bend, (from.dy + to.dy) / 2);
      final width = code.endsWith('-') ? 12.0 : 5.0;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: middle, width: width, height: 5),
          const Radius.circular(5),
        ),
        mark,
      );
    }
  }

  @override
  bool shouldRepaint(_BranchPainter oldDelegate) => false;
}

class _Table extends StatelessWidget {
  const _Table({required this.selected, required this.onTap});

  final String? selected;
  final ValueChanged<String> onTap;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        for (final (title, codes) in const [
          ('Letters', letterCodes),
          ('Numbers', digitCodes),
          ('Punctuation', punctuationCodes),
        ]) ...[
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
            sliver: SliverToBoxAdapter(
              child: Text(title, style: Theme.of(context).textTheme.titleLarge),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            sliver: SliverGrid.extent(
              maxCrossAxisExtent: 180,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 2.3,
              children: [
                for (final entry in codes.entries)
                  _cell(entry.key, entry.value),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _cell(String character, String code) {
    final active = character == selected;
    final foreground = active ? AppColors.ink : AppColors.paper;
    return Semantics(
      button: true,
      label: '$character, ${describeCode(code)}',
      excludeSemantics: true,
      onTap: () => onTap(character),
      child: Material(
        color: active ? AppColors.lamp : AppColors.abyss,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () => onTap(character),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                SizedBox(
                  width: 28,
                  child: FittedBox(
                    child: Text(
                      character,
                      style: AppType.display(26, color: foreground),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerRight,
                    child: MorseGlyph(code, unit: 7, color: foreground),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
