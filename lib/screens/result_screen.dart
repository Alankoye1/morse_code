import 'package:flutter/material.dart';

import '../app.dart';
import '../audio/morse_player.dart';
import '../data/morse.dart';
import '../logic/exercise.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/morse_glyph.dart';
import '../widgets/paper_tape.dart';
import 'exercise_screen.dart';
import 'lesson_screen.dart';

class ResultScreen extends StatefulWidget {
  const ResultScreen({
    super.key,
    required this.title,
    required this.correct,
    required this.total,
    required this.missed,
    required this.buildQuestions,
    this.level,
  });

  final String title;
  final int correct;
  final int total;
  final List<String> missed;
  final List<Question> Function() buildQuestions;
  final int? level;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> {
  late MorsePlayer _player;

  int get _stars => starsForScore(widget.correct, widget.total);
  bool get _passed => _stars > 0;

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

  void _replace(Widget screen) {
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => screen));
  }

  void _retry() => _replace(
    ExerciseScreen(
      title: widget.title,
      level: widget.level,
      buildQuestions: widget.buildQuestions,
    ),
  );

  String get _headline {
    if (widget.level == null) return 'Practice done';
    if (!_passed) return 'Almost there';
    return widget.level == levelCount
        ? 'You finished every level'
        : 'Level ${widget.level} passed';
  }

  String get _summary {
    final score = '${widget.correct} of ${widget.total} correct.';
    final level = widget.level;
    if (level == null) return score;
    if (!_passed) {
      return '$score You need ${correctNeededToPass(widget.total)} to pass.';
    }
    return level == levelCount
        ? '$score You know the whole alphabet.'
        : '$score Level ${level + 1} is open.';
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final level = widget.level;
    final hasNext = level != null && _passed && level < levelCount;

    return Scaffold(
      body: SafeArea(
        child: PageFrame(
          child: Column(
            children: [
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(24, 48, 24, 24),
                  children: [
                    if (level != null)
                      _BigStars(_stars)
                    else
                      PaperTape(code: encodeMorse('73'), markSize: 12),
                    const SizedBox(height: 24),
                    Text(
                      _headline,
                      textAlign: TextAlign.center,
                      style: AppType.display(34),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _summary,
                      textAlign: TextAlign.center,
                      style: text.bodyLarge,
                    ),
                    if (level == null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'The tape says 73, radio shorthand for "best wishes".',
                        textAlign: TextAlign.center,
                        style: text.bodyMedium,
                      ),
                    ],
                    if (widget.missed.isNotEmpty) ...[
                      const SizedBox(height: 32),
                      Text('Letters to review', style: text.titleLarge),
                      const SizedBox(height: 4),
                      Text('Tap one to hear it.', style: text.bodyMedium),
                      const SizedBox(height: 12),
                      for (final letter in widget.missed)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: Text(letter, style: AppType.display(30)),
                          title: Align(
                            alignment: Alignment.centerLeft,
                            child: MorseGlyph(letterCodes[letter]!, unit: 10),
                          ),
                          trailing: const Icon(Icons.volume_up_rounded),
                          onTap: () =>
                              _player.play(letterCodes[letter]!, owner: this),
                        ),
                    ],
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (hasNext)
                      KeyButton.label(
                        'Start level ${level + 1}',
                        icon: Icons.arrow_forward_rounded,
                        onPressed: () =>
                            _replace(LessonScreen(level: level + 1)),
                      )
                    else
                      KeyButton.label(
                        level == null ? 'Practice again' : 'Try again',
                        icon: Icons.replay_rounded,
                        onPressed: _retry,
                      ),
                    const SizedBox(height: 8),
                    if (hasNext)
                      TextButton(
                        onPressed: _retry,
                        child: const Text('Replay this level'),
                      ),
                    TextButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: Text(level == null ? 'Done' : 'Back to levels'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Stars that land one after another.
class _BigStars extends StatelessWidget {
  const _BigStars(this.stars);

  final int stars;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      label: '$stars of 3 stars',
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: still ? 1 : 0, end: 1),
        duration: const Duration(milliseconds: 900),
        builder: (context, t, _) => Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            for (var i = 0; i < 3; i++)
              Padding(
                padding: EdgeInsets.only(bottom: i == 1 ? 20 : 0),
                child: Transform.scale(
                  scale: i < stars
                      ? Curves.easeOutBack.transform(
                          ((t - i * 0.22) / 0.5).clamp(0.0, 1.0),
                        )
                      : 1,
                  child: Icon(
                    Icons.star_rounded,
                    size: i == 1 ? 112 : 88,
                    color: i < stars ? AppColors.lamp : AppColors.abyss,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
