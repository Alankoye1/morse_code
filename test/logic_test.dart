import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:morse_code/audio/tone.dart';
import 'package:morse_code/data/morse.dart';
import 'package:morse_code/logic/exercise.dart';
import 'package:morse_code/logic/progress_store.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('morse', () {
    test('teaches each of the 26 letters exactly once', () {
      expect(levelCount, 26);
      expect(learningOrder.toSet(), letterCodes.keys.toSet());
      expect(memoryAids.keys.toSet(), letterCodes.keys.toSet());
    });

    test('learning order never gets shorter', () {
      final lengths = [for (final l in learningOrder) letterCodes[l]!.length];
      expect(lengths, [...lengths]..sort());
    });

    test('memory aid rhythm matches the code', () {
      // Capitalised syllables are dashes, so their presence must agree.
      for (final entry in memoryAids.entries) {
        final hasCapital = entry.value.contains(RegExp('[A-Z]'));
        expect(
          hasCapital,
          letterCodes[entry.key]!.contains('-'),
          reason: entry.key,
        );
      }
    });

    test('encodes and decodes text', () {
      expect(encodeMorse('SOS now'), '... --- ... / -. --- .--');
      expect(decodeMorse('... --- ... / -. --- .--'), 'SOS NOW');
      expect(decodeMorse('·— —··· ........'), 'AB?');
      expect(encodeMorse('é #'), '');
    });

    test('tells Morse input from text', () {
      expect(looksLikeMorse('.- / -...'), isTrue);
      expect(looksLikeMorse('hello.'), isFalse);
      expect(looksLikeMorse('  '), isFalse);
      expect(looksLikeMorse('/'), isFalse);
    });

    test('speaks the radio rhythm', () {
      expect(spokenRhythm('.-'), 'di-dah');
      expect(spokenRhythm('-.'), 'dah-dit');
      expect(spokenRhythm('...'), 'di-di-dit');
    });

    test('uses 1-3-7 timing', () {
      expect(signalsFor('.- . / -'), const [
        Signal(1, on: true),
        Signal(1, on: false),
        Signal(3, on: true),
        Signal(3, on: false),
        Signal(1, on: true),
        Signal(7, on: false),
        Signal(3, on: true),
      ]);
    });
  });

  group('tone', () {
    test('builds a clip of the right length', () {
      final wav = buildClip(
        signalsFor('.-'),
        const Duration(milliseconds: 100),
        600,
      );
      final data = ByteData.sublistView(wav);
      expect(String.fromCharCodes(wav, 0, 4), 'RIFF');
      expect(data.getUint32(40, Endian.little), wav.length - 44);
      // Five units of signal plus a 50 ms tail.
      expect((wav.length - 44) ~/ 2, sampleRate * 550 ~/ 1000);
    });

    test('builds a one second loop', () {
      expect(buildLoop(650).length, 44 + sampleRate * 2);
    });
  });

  group('exercises', () {
    final generator = ExerciseGenerator(Random(7));

    test('every level drills its letter using valid choices', () {
      for (var level = 1; level <= levelCount; level++) {
        final target = letterForLevel(level);
        final known = learningOrder.sublist(0, level).toSet();
        final questions = generator.lesson(level);

        expect(questions.length, level == 1 ? 6 : min(6 + level, 10));
        expect(
          questions.where((q) => q.answer.contains(target)).length,
          greaterThanOrEqualTo(questions.length ~/ 2),
          reason: 'level $level',
        );
        for (final q in questions) {
          expect(known.containsAll(q.answer.split('')), isTrue);
          switch (q.kind) {
            case ExerciseKind.send:
              expect(q.choices, isEmpty);
            case ExerciseKind.word:
              expect(q.choices.toSet().containsAll(q.answer.split('')), isTrue);
            default:
              expect(q.choices.toSet().length, 4);
              expect(q.choices, contains(q.answer));
          }
        }
      }
    });

    test('practice stays inside the pool without immediate repeats', () {
      const pool = ['E', 'T', 'I', 'A', 'N', 'M'];
      final questions = generator.practice(ExerciseKind.listen, pool);
      expect(questions.length, ExerciseGenerator.practiceLength);
      for (var i = 0; i < questions.length; i++) {
        expect(pool, contains(questions[i].answer));
        if (i > 0) expect(questions[i].answer, isNot(questions[i - 1].answer));
      }
    });

    test('scores stars against the pass mark', () {
      expect(starsForScore(10, 10), 3);
      expect(starsForScore(9, 10), 2);
      expect(starsForScore(8, 10), 1);
      expect(starsForScore(7, 10), 0);
      expect(starsForScore(5, 6), 1);
      expect(starsForScore(4, 6), 0);
    });
  });

  group('progress', () {
    Future<ProgressStore> load(Map<String, Object> saved) {
      SharedPreferences.setMockInitialValues(saved);
      return ProgressStore.load();
    }

    test('passing a level unlocks the next and is saved', () async {
      final store = await load({});
      expect(store.nextLevel, 1);
      expect(store.isUnlocked(2), isFalse);

      store.completeLevel(1, 0);
      expect(store.isUnlocked(2), isFalse);

      store.completeLevel(1, 3);
      store.completeLevel(1, 1);
      expect(store.starsFor(1), 3);
      expect(store.isUnlocked(2), isTrue);
      expect(store.isUnlocked(3), isFalse);
      expect(
        ProgressStore(await SharedPreferences.getInstance()).starsFor(1),
        3,
      );
    });

    test('finds weak letters', () async {
      final store = await load({});
      for (var i = 0; i < 4; i++) {
        store.recordAnswer('E', correct: true);
        store.recordAnswer('T', correct: i == 0);
      }
      expect(store.weakLetters, ['T']);
    });

    test('ignores damaged saved data', () async {
      final store = await load({
        'stars': 'not json',
        'history': '{"E":[3,0],"T":"x","??":[1,1]}',
        'wpm': 900,
      });
      expect(store.nextLevel, 1);
      expect(store.accuracy, isEmpty);
      expect(store.wpm, ProgressStore.maxWpm);
    });
  });
}
