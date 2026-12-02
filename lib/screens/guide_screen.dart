import 'package:flutter/material.dart';

import '../app.dart';
import '../audio/morse_player.dart';
import '../data/morse.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/paper_tape.dart';

/// A short introduction to Morse timing, with examples to play.
class GuideScreen extends StatefulWidget {
  const GuideScreen({super.key});

  @override
  State<GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends State<GuideScreen> {
  static const _sections = [
    (
      'Two signals',
      'Morse code uses a short signal called a dot ("dit") and a long one '
          'called a dash ("dah"). A dash lasts three times as long as a dot.',
      '. -',
    ),
    (
      'Letters',
      'Signals inside a letter are one dot apart. Between letters, leave a '
          'gap three dots long. This is E T A.',
      '. - .-',
    ),
    (
      'Words',
      'Between words, leave a gap seven dots long. This says "hi me".',
      '.... .. / -- .',
    ),
    (
      'SOS',
      'The famous distress call is three dots, three dashes and three dots, '
          'sent as one unbroken signal.',
      '...---...',
    ),
    (
      'How to learn',
      'Learn the rhythm by ear, not by counting. Say "di-dah" along with the '
          'sound. Practise a few minutes every day and pass levels one letter '
          'at a time.',
      null,
    ),
  ];

  late MorsePlayer _player;
  int? _playing;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) AppScope.of(context).progress.markGuideSeen();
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

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: const Text('How Morse works')),
      body: SafeArea(
        child: PageFrame(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 32),
            children: [
              for (final (i, (title, body, code)) in _sections.indexed) ...[
                Text(title, style: text.titleLarge),
                const SizedBox(height: 8),
                Text(body, style: text.bodyLarge),
                if (code != null) ...[
                  const SizedBox(height: 12),
                  ListenableBuilder(
                    listenable: _player,
                    builder: (context, _) => PaperTape(
                      code: code,
                      revealed: _playing == i ? _player.sentCount(this) : null,
                      markSize: 10,
                      height: 60,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: TextButton.icon(
                      icon: const Icon(Icons.volume_up_rounded),
                      label: Text(
                        'Play example',
                        semanticsLabel: 'Play example: ${describeCode(code)}',
                        style: const TextStyle(color: AppColors.lamp),
                      ),
                      onPressed: () {
                        setState(() => _playing = i);
                        _player.play(code, owner: this);
                      },
                    ),
                  ),
                ],
                const SizedBox(height: 28),
              ],
              KeyButton.label(
                'Got it',
                onPressed: () => Navigator.of(context).pop(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
