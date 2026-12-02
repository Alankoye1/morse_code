import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:morse_code/app.dart';
import 'package:morse_code/audio/morse_player.dart';
import 'package:morse_code/audio/tone_output.dart';
import 'package:morse_code/data/morse.dart';
import 'package:morse_code/logic/exercise.dart';
import 'package:morse_code/logic/progress_store.dart';
import 'package:morse_code/screens/exercise_screen.dart';
import 'package:morse_code/screens/home_shell.dart';
import 'package:morse_code/widgets/telegraph_key.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  late ProgressStore progress;
  late MorsePlayer player;

  Future<void> pumpApp(
    WidgetTester tester, {
    Widget home = const HomeShell(),
    Map<String, Object> saved = const {},
  }) async {
    tester.view.physicalSize = const Size(1080, 2340);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);

    SharedPreferences.setMockInitialValues(saved);
    progress = await ProgressStore.load();
    player = MorsePlayer(output: SilentToneOutput(), settings: progress);
    await tester.pumpWidget(
      DitDahApp(progress: progress, player: player, home: home),
    );
    await tester.pumpAndSettle();
  }

  /// Presses the telegraph key for [length].
  Future<void> press(WidgetTester tester, Duration length) async {
    final gesture = await tester.startGesture(
      tester.getCenter(find.byType(TelegraphKey)),
    );
    await tester.pump(length);
    await gesture.up(timeStamp: length);
    await tester.pump();
  }

  const short = Duration(milliseconds: 60);
  const long = Duration(milliseconds: 500);

  Future<void> tapVisible(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pumpAndSettle();
    await tester.tap(finder);
    await tester.pumpAndSettle();
  }

  testWidgets('every tab opens without layout errors', (tester) async {
    await pumpApp(tester);
    expect(find.text('Start level 1'), findsOneWidget);

    for (final tab in ['Practice', 'Chart', 'Translate', 'Levels']) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull, reason: tab);
    }
  });

  testWidgets('chart table and node playback work', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Chart'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Table'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('B'));
    await tester.pumpAndSettle(const Duration(seconds: 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('translator converts both directions', (tester) async {
    await pumpApp(tester);
    await tester.tap(find.text('Translate'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'sos');
    await tester.pumpAndSettle();
    expect(find.text('... --- ...'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '.... ..');
    await tester.pumpAndSettle();
    expect(find.text('HI'), findsOneWidget);
  });

  testWidgets('locked levels explain how to unlock', (tester) async {
    await pumpApp(tester);
    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('level-3')),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tapVisible(tester, find.byKey(const ValueKey('level-3')));
    expect(find.text('Pass level 2 to unlock level 3.'), findsOneWidget);
  });

  testWidgets('lesson recognises a correctly keyed letter', (tester) async {
    await pumpApp(tester);
    await tapVisible(tester, find.text('Start level 1'));
    await tester.scrollUntilVisible(
      find.byType(TelegraphKey),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.ensureVisible(find.byType(TelegraphKey));
    await tester.pumpAndSettle();

    await press(tester, long);
    expect(find.text('Not quite. Press again to start over.'), findsOneWidget);
    await press(tester, short);
    expect(find.text('That is E. Well keyed!'), findsOneWidget);
  });

  testWidgets('every level opens, from lesson to first question', (
    tester,
  ) async {
    final stars = '{${learningOrder.map((l) => '"$l":1').join(',')}}';
    await pumpApp(tester, saved: {'stars': stars});
    for (var level = 1; level <= levelCount; level++) {
      await tapVisible(tester, find.byKey(ValueKey('level-$level')));
      await tapVisible(tester, find.textContaining('exercises'));
      expect(tester.takeException(), isNull, reason: 'level $level');
      await tester.tap(find.byType(CloseButton));
      await tester.pumpAndSettle();
    }
  });

  testWidgets('a perfect round passes the level', (tester) async {
    const questions = [
      Question(
        kind: ExerciseKind.listen,
        answer: 'E',
        choices: ['E', 'T', 'I', 'A'],
      ),
      Question(
        kind: ExerciseKind.read,
        answer: 'E',
        choices: ['E', 'T', 'I', 'A'],
      ),
      Question(
        kind: ExerciseKind.pick,
        answer: 'E',
        choices: ['E', 'T', 'I', 'A'],
      ),
      Question(kind: ExerciseKind.send, answer: 'A'),
      Question(
        kind: ExerciseKind.word,
        answer: 'TEA',
        choices: ['A', 'E', 'T'],
      ),
    ];
    await pumpApp(
      tester,
      home: ExerciseScreen(
        title: 'Level 1',
        level: 1,
        buildQuestions: () => questions,
      ),
    );

    for (var i = 0; i < 3; i++) {
      await tapVisible(tester, find.byKey(const ValueKey('choice-E')));
      expect(find.text('Correct'), findsOneWidget);
      await tapVisible(tester, find.byKey(const ValueKey('continue')));
    }

    await tester.ensureVisible(find.byType(TelegraphKey));
    await tester.pumpAndSettle();
    await press(tester, short);
    await press(tester, long);
    await tester.pump(ExerciseScreen.sendPause);
    await tester.pumpAndSettle();
    expect(find.text('Correct'), findsOneWidget);
    await tapVisible(tester, find.byKey(const ValueKey('continue')));

    for (final letter in ['T', 'E', 'A']) {
      await tapVisible(tester, find.byKey(ValueKey('bank-$letter')));
    }
    expect(find.text('Correct'), findsOneWidget);
    await tapVisible(tester, find.byKey(const ValueKey('continue')));

    expect(find.text('Level 1 passed'), findsOneWidget);
    expect(progress.starsFor(1), 3);
    expect(progress.isUnlocked(2), isTrue);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a wrong answer is shown and fails a short round', (
    tester,
  ) async {
    await pumpApp(
      tester,
      home: ExerciseScreen(
        title: 'Level 1',
        level: 1,
        buildQuestions: () => const [
          Question(
            kind: ExerciseKind.read,
            answer: 'E',
            choices: ['E', 'T', 'I', 'A'],
          ),
        ],
      ),
    );
    await tapVisible(tester, find.byKey(const ValueKey('choice-T')));
    expect(find.text('Not quite'), findsOneWidget);
    expect(find.text('E is dit.'), findsOneWidget);
    await tapVisible(tester, find.byKey(const ValueKey('continue')));
    expect(find.text('Almost there'), findsOneWidget);
    expect(progress.isUnlocked(2), isFalse);
  });
}
