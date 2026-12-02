import 'package:flutter/material.dart';

import '../app.dart';
import '../data/morse.dart';
import '../logic/exercise.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/morse_glyph.dart';
import 'exercise_screen.dart';

class PracticeScreen extends StatefulWidget {
  const PracticeScreen({super.key});

  @override
  State<PracticeScreen> createState() => _PracticeScreenState();
}

class _PracticeScreenState extends State<PracticeScreen> {
  static const _modes = [
    (
      ExerciseKind.listen,
      'Listening',
      'Hear a letter and name it',
      Icons.hearing_rounded,
    ),
    (
      ExerciseKind.read,
      'Reading',
      'Read dots and dashes',
      Icons.visibility_rounded,
    ),
    (
      ExerciseKind.send,
      'Sending',
      'Key letters yourself',
      Icons.touch_app_rounded,
    ),
    (ExerciseKind.word, 'Words', 'Decode whole words', Icons.abc_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final progress = AppScope.of(context).progress;
    final text = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: progress,
      builder: (context, _) {
        final pool = progress.learnedLetters;
        final ready = pool.length >= 2;
        final hasWords = ExerciseGenerator.wordsFor(pool).length >= 3;
        final weak = progress.weakLetters;

        return PageFrame(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
            children: [
              Text('Practice', style: AppType.display(34)),
              const SizedBox(height: 4),
              Text(
                ready
                    ? 'Rounds use your ${pool.length} learned letters. '
                          'Weak ones come up more often.'
                    : 'Pass levels 1 and 2 to open practice.',
                style: text.bodyMedium,
              ),
              const SizedBox(height: 20),
              for (final (kind, name, description, icon) in _modes) ...[
                _ModeRow(
                  name: name,
                  description: kind == ExerciseKind.word && ready && !hasWords
                      ? 'Learn a few more letters to spell words'
                      : description,
                  icon: icon,
                  onTap: ready && (kind != ExerciseKind.word || hasWords)
                      ? () => _start(kind, name)
                      : null,
                ),
                const SizedBox(height: 12),
              ],
              if (weak.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text('Needs work', style: text.titleLarge),
                const SizedBox(height: 8),
                for (final letter in weak)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Text(letter, style: AppType.display(28)),
                    title: Align(
                      alignment: Alignment.centerLeft,
                      child: MorseGlyph(letterCodes[letter]!, unit: 9),
                    ),
                    trailing: Text(
                      '${(progress.accuracy[letter]! * 100).round()}% correct',
                      style: text.bodyMedium,
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }

  void _start(ExerciseKind kind, String name) {
    final scope = AppScope.of(context);
    scope.player.stop();
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ExerciseScreen(
          title: name,
          buildQuestions: () => ExerciseGenerator().practice(
            kind,
            scope.progress.learnedLetters,
            accuracy: scope.progress.accuracy,
          ),
        ),
      ),
    );
  }
}

class _ModeRow extends StatelessWidget {
  const _ModeRow({
    required this.name,
    required this.description,
    required this.icon,
    required this.onTap,
  });

  final String name;
  final String description;
  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    final foreground = enabled ? AppColors.ink : AppColors.mist;
    return KeyButton(
      onPressed: onTap,
      color: enabled ? AppColors.paper : AppColors.abyss,
      foreground: foreground,
      edge: enabled ? AppColors.paperShade : AppColors.abyss,
      padding: const EdgeInsets.all(18),
      child: Row(
        children: [
          Icon(icon, size: 32),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: AppType.display(22, color: foreground)),
                Text(
                  description,
                  style: TextStyle(
                    fontFamily: AppType.bodyFamily,
                    fontSize: 15,
                    color: foreground,
                  ),
                ),
              ],
            ),
          ),
          Icon(enabled ? Icons.play_arrow_rounded : Icons.lock_rounded),
        ],
      ),
    );
  }
}
