import 'package:flutter/material.dart';

import '../app.dart';
import '../data/morse.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/morse_glyph.dart';
import '../widgets/paper_tape.dart';
import 'guide_screen.dart';
import 'lesson_screen.dart';
import 'settings_screen.dart';

/// The level map. Levels are grouped by how many signals their letter has.
class LevelsScreen extends StatelessWidget {
  const LevelsScreen({super.key});

  static const _stageNames = [
    'One signal',
    'Two signals',
    'Three signals',
    'Four signals',
  ];

  @override
  Widget build(BuildContext context) {
    final progress = AppScope.of(context).progress;
    final text = Theme.of(context).textTheme;

    return ListenableBuilder(
      listenable: progress,
      builder: (context, _) => PageFrame(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
          children: [
            Row(
              children: [
                Expanded(child: Text('Dit Dah', style: AppType.display(34))),
                IconButton(
                  tooltip: 'How Morse works',
                  icon: const Icon(Icons.help_outline_rounded),
                  onPressed: () => _open(context, const GuideScreen()),
                ),
                IconButton(
                  tooltip: 'Settings',
                  icon: const Icon(Icons.tune_rounded),
                  onPressed: () => _open(context, const SettingsScreen()),
                ),
              ],
            ),
            Text(
              '${progress.learnedLetters.length} of $levelCount letters '
              'learned, ${progress.totalStars} of ${levelCount * 3} stars',
              style: text.bodyMedium,
            ),
            const SizedBox(height: 20),
            const _NextLevel(),
            if (!progress.seenGuide) ...[
              const SizedBox(height: 16),
              TextButton.icon(
                icon: const Icon(Icons.menu_book_rounded),
                label: const Text('New to Morse? Read the short guide'),
                onPressed: () => _open(context, const GuideScreen()),
              ),
            ],
            for (var length = 1; length <= _stageNames.length; length++) ...[
              const SizedBox(height: 28),
              Text(_stageNames[length - 1], style: text.titleLarge),
              const SizedBox(height: 12),
              _StageGrid([
                for (var level = 1; level <= levelCount; level++)
                  if (letterCodes[letterForLevel(level)]!.length == length)
                    level,
              ]),
            ],
          ],
        ),
      ),
    );
  }

  static void _open(BuildContext context, Widget screen) {
    AppScope.of(context).player.stop();
    Navigator.of(context).push(MaterialPageRoute(builder: (_) => screen));
  }
}

/// The level to play next, printed large with its code on tape.
class _NextLevel extends StatelessWidget {
  const _NextLevel();

  @override
  Widget build(BuildContext context) {
    final progress = AppScope.of(context).progress;
    final text = Theme.of(context).textTheme;
    final level = progress.nextLevel;

    if (level == null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          PaperTape(code: encodeMorse('WELL DONE'), markSize: 5),
          const SizedBox(height: 16),
          Text('You know all 26 letters', style: text.headlineMedium),
          const SizedBox(height: 4),
          Text(
            'Keep them sharp in Practice, or replay a level for more stars.',
            style: text.bodyMedium,
          ),
        ],
      );
    }

    final letter = letterForLevel(level);
    final code = letterCodes[letter]!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Text(letter, style: AppType.display(112, color: AppColors.lamp)),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Next up: level $level', style: text.titleLarge),
                  const SizedBox(height: 4),
                  Text(
                    'The letter $letter sounds like "${spokenRhythm(code)}".',
                    style: text.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        PaperTape(code: code, markSize: 18),
        const SizedBox(height: 20),
        KeyButton.label(
          'Start level $level',
          icon: Icons.play_arrow_rounded,
          onPressed: () =>
              LevelsScreen._open(context, LessonScreen(level: level)),
        ),
      ],
    );
  }
}

class _StageGrid extends StatelessWidget {
  const _StageGrid(this.levels);

  final List<int> levels;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 10.0;
        const columns = 4;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final level in levels)
              SizedBox(width: width, child: _LevelTile(level)),
          ],
        );
      },
    );
  }
}

/// Passed levels look printed, the next one is lit, and locked ones are dim.
class _LevelTile extends StatelessWidget {
  const _LevelTile(this.level);

  final int level;

  @override
  Widget build(BuildContext context) {
    final progress = AppScope.of(context).progress;
    final letter = letterForLevel(level);
    final stars = progress.starsFor(level);
    final passed = stars > 0;
    final unlocked = progress.isUnlocked(level);

    final background = passed
        ? AppColors.paper
        : unlocked
        ? AppColors.lamp
        : AppColors.abyss;
    final foreground = unlocked ? AppColors.ink : AppColors.mist;
    final state = passed
        ? '$stars of 3 stars'
        : unlocked
        ? 'ready to play'
        : 'locked';

    return Semantics(
      button: true,
      label: 'Level $level, letter $letter, $state',
      excludeSemantics: true,
      onTap: () => _select(context, unlocked),
      child: Material(
        color: background,
        borderRadius: BorderRadius.circular(14),
        child: InkWell(
          key: ValueKey('level-$level'),
          borderRadius: BorderRadius.circular(14),
          onTap: () => _select(context, unlocked),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(6, 10, 6, 8),
            child: Column(
              children: [
                Text(letter, style: AppType.display(34, color: foreground)),
                const SizedBox(height: 6),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: MorseGlyph(
                    letterCodes[letter]!,
                    unit: 5,
                    color: foreground,
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  height: 18,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: passed
                        ? StarRow(stars)
                        : Icon(
                            unlocked
                                ? Icons.play_circle_fill_rounded
                                : Icons.lock_rounded,
                            size: 18,
                            color: foreground,
                          ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _select(BuildContext context, bool unlocked) {
    if (unlocked) {
      LevelsScreen._open(context, LessonScreen(level: level));
      return;
    }
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('Pass level ${level - 1} to unlock level $level.'),
        ),
      );
  }
}
