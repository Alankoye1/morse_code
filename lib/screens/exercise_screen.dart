import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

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
import 'result_screen.dart';

/// Runs one round of questions, for a level or for free practice.
class ExerciseScreen extends StatefulWidget {
  const ExerciseScreen({
    super.key,
    required this.title,
    required this.buildQuestions,
    this.level,
  });

  ExerciseScreen.level(int level, {Key? key})
    : this(
        key: key,
        title: 'Level $level',
        level: level,
        buildQuestions: () => ExerciseGenerator().lesson(level),
      );

  final String title;

  /// Builds a fresh round, also used by "Try again".
  final List<Question> Function() buildQuestions;

  /// The level being played, or null in practice.
  final int? level;

  /// How long the key must rest before a sent letter is checked.
  static const sendPause = Duration(milliseconds: 1100);

  @override
  State<ExerciseScreen> createState() => _ExerciseScreenState();
}

class _ExerciseScreenState extends State<ExerciseScreen> {
  late final List<Question> _questions = widget.buildQuestions();
  late MorsePlayer _player;

  int _index = 0;
  int _correctCount = 0;
  final Set<String> _missed = {};

  /// Null until the current question is answered.
  bool? _wasCorrect;

  String? _picked;
  String _typed = '';
  String _keyed = '';
  Timer? _sendTimer;

  Question get _question => _questions[_index];
  bool get _answered => _wasCorrect != null;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _autoPlay();
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _player = AppScope.of(context).player;
  }

  @override
  void dispose() {
    _sendTimer?.cancel();
    _player.stop(this);
    super.dispose();
  }

  void _autoPlay() {
    final kind = _question.kind;
    if (kind == ExerciseKind.listen || kind == ExerciseKind.word) _play();
  }

  void _play() => _player.play(encodeMorse(_question.answer), owner: this);

  void _pick(String choice) {
    if (_answered) return;
    _picked = choice;
    _grade([choice == _question.answer]);
  }

  void _type(String letter) {
    if (_answered || _typed.length >= _question.answer.length) return;
    setState(() => _typed += letter);
    final answer = _question.answer;
    if (_typed.length == answer.length) {
      _grade([for (var i = 0; i < answer.length; i++) _typed[i] == answer[i]]);
    }
  }

  void _erase() {
    if (_answered || _typed.isEmpty) return;
    setState(() => _typed = _typed.substring(0, _typed.length - 1));
  }

  void _onSymbol(String symbol) {
    if (_answered) return;
    setState(() => _keyed += symbol);
    _startSendTimer();
  }

  /// Checks the keyed letter once the key has rested.
  void _startSendTimer() {
    _sendTimer?.cancel();
    if (_answered || _keyed.isEmpty) return;
    _sendTimer = Timer(ExerciseScreen.sendPause, () {
      _grade([_keyed == letterCodes[_question.answer]]);
    });
  }

  void _clearKeyed() {
    _sendTimer?.cancel();
    setState(() => _keyed = '');
  }

  /// Records the answer. [letters] holds one result per letter of the answer.
  void _grade(List<bool> letters) {
    final progress = AppScope.of(context).progress;
    final answer = _question.answer;
    for (var i = 0; i < letters.length; i++) {
      progress.recordAnswer(answer[i], correct: letters[i]);
      if (!letters[i]) _missed.add(answer[i]);
    }
    final correct = letters.every((ok) => ok);
    _player.stop(this);
    if (progress.hapticsOn) {
      correct ? HapticFeedback.selectionClick() : HapticFeedback.heavyImpact();
    }
    setState(() {
      _wasCorrect = correct;
      if (correct) _correctCount++;
    });
  }

  void _next() {
    _player.stop(this);
    if (_index + 1 < _questions.length) {
      setState(() {
        _index++;
        _wasCorrect = null;
        _picked = null;
        _typed = '';
        _keyed = '';
      });
      _autoPlay();
      return;
    }

    final level = widget.level;
    if (level != null) {
      AppScope.of(context).progress.completeLevel(
        level,
        starsForScore(_correctCount, _questions.length),
      );
    }
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => ResultScreen(
          title: widget.title,
          level: level,
          correct: _correctCount,
          total: _questions.length,
          missed: _missed.toList()..sort(),
          buildQuestions: widget.buildQuestions,
        ),
      ),
    );
  }

  Future<void> _confirmLeave() async {
    final leave = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Leave this round?'),
        content: const Text('This round will not count toward your stars.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep going'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Leave'),
          ),
        ],
      ),
    );
    if (leave == true && mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final done = _index + (_answered ? 1 : 0);
    return PopScope(
      canPop: done == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _confirmLeave();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: const CloseButton(),
          title: Text(widget.title),
          actions: [
            Padding(
              padding: const EdgeInsets.only(right: 20),
              child: Center(
                child: Text(
                  '${_index + 1} of ${_questions.length}',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
              ),
            ),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(6),
            child: LinearProgressIndicator(
              value: done / _questions.length,
              minHeight: 6,
              backgroundColor: AppColors.abyss,
              semanticsLabel: 'Round progress',
            ),
          ),
        ),
        body: SafeArea(
          child: Column(
            children: [
              Expanded(
                child: PageFrame(
                  child: SingleChildScrollView(
                    key: ValueKey(_index),
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                    child: SizedBox(
                      width: double.infinity,
                      child: switch (_question.kind) {
                        ExerciseKind.listen => _listenBody(),
                        ExerciseKind.read => _readBody(),
                        ExerciseKind.pick => _pickBody(),
                        ExerciseKind.send => _sendBody(),
                        ExerciseKind.word => _wordBody(),
                      },
                    ),
                  ),
                ),
              ),
              if (_answered)
                _FeedbackPanel(
                  question: _question,
                  correct: _wasCorrect!,
                  isLast: _index + 1 == _questions.length,
                  onReplay: _play,
                  onContinue: _next,
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _prompt(String title) => Padding(
    padding: const EdgeInsets.only(bottom: 24),
    child: Text(
      title,
      textAlign: TextAlign.center,
      style: Theme.of(context).textTheme.headlineMedium,
    ),
  );

  Widget _lamp() => ListenableBuilder(
    listenable: _player,
    builder: (context, _) => SignalLamp(
      lit: _player.isLampOn(this),
      semanticLabel: 'Play the signal again',
      onTap: _play,
      size: 160,
    ),
  );

  Widget _listenBody() => Column(
    children: [
      _prompt('Which letter do you hear?'),
      _lamp(),
      const SizedBox(height: 12),
      Text(
        AppScope.of(context).progress.soundOn
            ? 'Tap the lamp to hear it again.'
            : 'Sound is off. Tap the lamp and watch it flash.',
        style: Theme.of(context).textTheme.bodyMedium,
      ),
      const SizedBox(height: 28),
      _choices(showCode: false),
    ],
  );

  Widget _readBody() => Column(
    children: [
      _prompt('Which letter is on the tape?'),
      PaperTape(
        code: letterCodes[_question.answer]!,
        height: 120,
        markSize: 24,
      ),
      const SizedBox(height: 36),
      _choices(showCode: false),
    ],
  );

  Widget _pickBody() => Column(
    children: [
      _prompt('What is the code for this letter?'),
      Text(
        _question.answer,
        style: AppType.display(128, color: AppColors.lamp),
      ),
      const SizedBox(height: 24),
      _choices(showCode: true),
    ],
  );

  Widget _choices({required bool showCode}) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 12.0;
        final width = (constraints.maxWidth - gap) / 2;
        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final choice in _question.choices)
              SizedBox(width: width, child: _choice(choice, showCode)),
          ],
        );
      },
    );
  }

  Widget _choice(String letter, bool showCode) {
    // After answering, the right choice turns green and a wrong pick red.
    final isAnswer = letter == _question.answer;
    final Color color;
    if (_answered && isAnswer) {
      color = AppColors.kelp;
    } else if (_answered && letter == _picked) {
      color = AppColors.flare;
    } else {
      color = AppColors.paper;
    }
    final code = letterCodes[letter]!;

    return KeyButton(
      key: ValueKey('choice-$letter'),
      onPressed: _answered ? null : () => _pick(letter),
      color: color,
      edge: AppColors.abyss,
      semanticLabel: showCode ? describeCode(code) : letter,
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: SizedBox(
        height: 76,
        child: Center(
          child: showCode
              ? FittedBox(
                  fit: BoxFit.scaleDown,
                  child: MorseGlyph(code, unit: 14, color: AppColors.ink),
                )
              : FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    letter,
                    style: AppType.display(40, color: AppColors.ink),
                  ),
                ),
        ),
      ),
    );
  }

  Widget _sendBody() {
    final code = letterCodes[_question.answer]!;
    return Column(
      children: [
        _prompt('Send this letter'),
        Text(
          _question.answer,
          style: AppType.display(96, color: AppColors.lamp),
        ),
        SizedBox(
          height: 24,
          child: _question.showHint
              ? Center(child: MorseGlyph(code, unit: 12))
              : null,
        ),
        const SizedBox(height: 16),
        PaperTape(code: _keyed, placeholder: 'Your signals print here'),
        const SizedBox(height: 4),
        TextButton(
          onPressed: _keyed.isEmpty || _answered ? null : _clearKeyed,
          child: const Text('Clear tape'),
        ),
        const SizedBox(height: 8),
        TelegraphKey(
          onSymbol: _onSymbol,
          // Holding the key must not let the pause timer run out.
          onPressStart: () => _sendTimer?.cancel(),
          onPressCancel: _startSendTimer,
          enabled: !_answered,
        ),
      ],
    );
  }

  Widget _wordBody() {
    final answer = _question.answer;
    return Column(
      children: [
        _prompt('Decode this word'),
        ListenableBuilder(
          listenable: _player,
          builder: (context, _) => PaperTape(
            code: encodeMorse(answer),
            revealed: _player.sentCount(this),
            markSize: 9,
          ),
        ),
        const SizedBox(height: 16),
        KeyButton.label(
          'Play word',
          icon: Icons.volume_up_rounded,
          secondary: true,
          onPressed: _play,
        ),
        const SizedBox(height: 24),
        Semantics(
          liveRegion: true,
          label: _typed.isEmpty ? 'No letters yet' : 'Your word: $_typed',
          excludeSemantics: true,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              for (var i = 0; i < answer.length; i++) Flexible(child: _slot(i)),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          alignment: WrapAlignment.center,
          children: [
            for (final letter in _question.choices)
              SizedBox(
                width: 64,
                child: KeyButton(
                  key: ValueKey('bank-$letter'),
                  onPressed: _answered ? null : () => _type(letter),
                  color: AppColors.paper,
                  edge: AppColors.abyss,
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  child: Text(
                    letter,
                    style: AppType.display(26, color: AppColors.ink),
                  ),
                ),
              ),
            SizedBox(
              width: 64,
              child: KeyButton(
                onPressed: _answered || _typed.isEmpty ? null : _erase,
                color: AppColors.raised,
                foreground: AppColors.paper,
                edge: AppColors.abyss,
                semanticLabel: 'Delete last letter',
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: const Icon(Icons.backspace_rounded, size: 24),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _slot(int i) {
    final filled = i < _typed.length;
    final Color color;
    if (_answered && filled) {
      color = _typed[i] == _question.answer[i]
          ? AppColors.kelp
          : AppColors.flare;
    } else {
      color = AppColors.paper;
    }
    return Container(
      width: 48,
      height: 56,
      margin: const EdgeInsets.symmetric(horizontal: 3),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        border: Border(bottom: BorderSide(color: color, width: 4)),
      ),
      child: FittedBox(
        child: Text(
          filled ? _typed[i] : ' ',
          style: AppType.display(36, color: color),
        ),
      ),
    );
  }
}

class _FeedbackPanel extends StatelessWidget {
  const _FeedbackPanel({
    required this.question,
    required this.correct,
    required this.isLast,
    required this.onReplay,
    required this.onContinue,
  });

  final Question question;
  final bool correct;
  final bool isLast;
  final VoidCallback onReplay;
  final VoidCallback onContinue;

  @override
  Widget build(BuildContext context) {
    final color = correct ? AppColors.kelp : AppColors.flare;
    final answer = question.answer;
    final detail = question.kind == ExerciseKind.word
        ? 'The word is $answer.'
        : '$answer is ${spokenRhythm(letterCodes[answer]!)}.';

    return Material(
      color: AppColors.abyss,
      child: PageFrame(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Icon(
                    correct ? Icons.check_circle_rounded : Icons.cancel_rounded,
                    color: color,
                    size: 32,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Semantics(
                      liveRegion: true,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            correct ? 'Correct' : 'Not quite',
                            style: AppType.display(22, color: color),
                          ),
                          Text(
                            detail,
                            style: Theme.of(context).textTheme.bodyLarge,
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Hear the answer',
                    onPressed: onReplay,
                    icon: const Icon(Icons.volume_up_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              KeyButton.label(
                isLast ? 'See results' : 'Continue',
                key: const ValueKey('continue'),
                onPressed: onContinue,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
