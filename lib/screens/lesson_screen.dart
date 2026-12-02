import 'package:flutter/material.dart';

import '../app.dart';
import '../audio/morse_player.dart';
import '../data/morse.dart';
import '../logic/exercise.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/morse_glyph.dart';
import '../widgets/paper_tape.dart';
import '../widgets/signal_lamp.dart';
import '../widgets/telegraph_key.dart';
import 'exercise_screen.dart';

/// Introduces the letter of one level: see it, hear it, then key it.
class LessonScreen extends StatefulWidget {
  const LessonScreen({super.key, required this.level});

  final int level;

  @override
  State<LessonScreen> createState() => _LessonScreenState();
}

class _LessonScreenState extends State<LessonScreen> {
  late MorsePlayer _player;

  /// What the learner has keyed, or null while the tape shows the letter.
  String? _keyed;

  String get _letter => letterForLevel(widget.level);
  String get _code => letterCodes[_letter]!;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _play();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _player = AppScope.of(context).player;
  }

  @override
  void dispose() {
    _player.stop(this);
    super.dispose();
  }

  String get _memoryHint {
    final dashes = _code.contains('-') ? ' Capital sounds are dashes.' : '';
    return 'Remember it as "${memoryAids[_letter]}".$dashes\n'
        'Tap the lamp to hear it again.';
  }

  void _play() {
    setState(() => _keyed = null);
    _player.play(_code, owner: this);
  }

  void _onSymbol(String symbol) {
    setState(() {
      final previous = _keyed ?? '';
      // A finished or overshot attempt starts over.
      final restart = previous == _code || previous.length >= _code.length;
      _keyed = restart ? symbol : previous + symbol;
    });
  }

  String get _feedback {
    final keyed = _keyed;
    if (keyed == null) return 'Short press for a dot, long press for a dash.';
    if (keyed == _code) return 'That is $_letter. Well keyed!';
    if (_code.startsWith(keyed)) return 'Good, keep going.';
    return 'Not quite. Press again to start over.';
  }

  void _startExercises() {
    _player.stop(this);
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => ExerciseScreen.level(widget.level)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final total = ExerciseGenerator.lessonLength(widget.level);

    return Scaffold(
      appBar: AppBar(title: Text('Level ${widget.level}')),
      body: SafeArea(
        child: PageFrame(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 4, 24, 16),
                  children: [
                    Center(
                      child: ListenableBuilder(
                        listenable: _player,
                        builder: (context, _) => SignalLamp(
                          lit: _player.isLampOn(this),
                          letter: _letter,
                          size: 136,
                          semanticLabel: 'Play the letter $_letter',
                          onTap: _play,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(child: MorseGlyph(_code, unit: 16)),
                    const SizedBox(height: 8),
                    Text(
                      spokenRhythm(_code),
                      textAlign: TextAlign.center,
                      style: text.headlineMedium,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      _memoryHint,
                      textAlign: TextAlign.center,
                      style: text.bodyMedium,
                    ),
                    const SizedBox(height: 16),
                    ListenableBuilder(
                      listenable: _player,
                      builder: (context, _) => PaperTape(
                        code: _keyed ?? _code,
                        revealed: _keyed == null
                            ? _player.sentCount(this)
                            : null,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Semantics(
                      liveRegion: true,
                      child: Text(
                        _feedback,
                        textAlign: TextAlign.center,
                        style: text.bodyLarge?.copyWith(
                          color: _keyed == _code ? AppColors.kelp : null,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Center(child: TelegraphKey(onSymbol: _onSymbol, size: 156)),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                child: SizedBox(
                  width: double.infinity,
                  child: KeyButton.label(
                    'Start $total exercises',
                    icon: Icons.arrow_forward_rounded,
                    onPressed: _startExercises,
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
