import 'dart:math';

import '../data/morse.dart';
import '../data/words.dart';

enum ExerciseKind {
  /// Hear a letter, choose which one it was.
  listen,

  /// See dots and dashes, choose the letter.
  read,

  /// See a letter, choose its dots and dashes.
  pick,

  /// See a letter, key it on the telegraph key.
  send,

  /// Decode a whole word.
  word,
}

class Question {
  const Question({
    required this.kind,
    required this.answer,
    this.choices = const [],
    this.showHint = false,
  });

  final ExerciseKind kind;

  /// A single letter, or a word for [ExerciseKind.word].
  final String answer;

  /// Letters offered as options. For words this is the letter bank.
  final List<String> choices;

  /// Whether a send question shows the code to copy.
  final bool showHint;
}

/// Share of correct answers needed to pass a level.
const double passRatio = 0.8;

int correctNeededToPass(int total) => (total * passRatio).ceil();

/// 0 means not passed. Passing earns 1 to 3 stars.
int starsForScore(int correct, int total) {
  if (total == 0 || correct < correctNeededToPass(total)) return 0;
  if (correct == total) return 3;
  return correct / total >= 0.9 ? 2 : 1;
}

class ExerciseGenerator {
  ExerciseGenerator([Random? random]) : _random = random ?? Random();

  final Random _random;

  static const int choiceCount = 4;
  static const int practiceLength = 10;

  /// Words that can be spelled using only [letters].
  static List<String> wordsFor(Iterable<String> letters) {
    final known = letters.toSet();
    return practiceWords
        .where((word) => word.split('').every(known.contains))
        .toList();
  }

  static int lessonLength(int level) => level == 1 ? 6 : min(6 + level, 10);

  /// The exercises of one level. About half of them drill the new letter and the
  /// rest review earlier ones.
  List<Question> lesson(int level) {
    final target = letterForLevel(level);
    final known = learningOrder.sublist(0, level);
    final review = known.sublist(0, known.length - 1);
    final total = lessonLength(level);

    final words = wordsFor(known).where((w) => w.contains(target)).toList()
      ..shuffle(_random);
    final wordCount = level >= 4 ? min(2, words.length) : 0;
    final letterTotal = total - wordCount;

    // The new letter is introduced from easiest to hardest.
    final questions = <Question>[
      _question(ExerciseKind.pick, target, known),
      _question(ExerciseKind.listen, target, known),
      _question(ExerciseKind.send, target, known, showHint: true),
    ];

    final targetShare = review.isEmpty ? letterTotal : (letterTotal / 2).ceil();
    const kinds = [
      ExerciseKind.listen,
      ExerciseKind.read,
      ExerciseKind.send,
      ExerciseKind.pick,
    ];
    final mixed = <Question>[];
    final reviewQueue = <String>[];
    for (var i = questions.length; i < letterTotal; i++) {
      final String letter;
      if (i < targetShare) {
        letter = target;
      } else {
        if (reviewQueue.isEmpty) {
          reviewQueue.addAll(List.of(review)..shuffle(_random));
        }
        letter = reviewQueue.removeLast();
      }
      // Level 1 has a single letter, so reading and listening carry it.
      mixed.add(_question(kinds[i % kinds.length], letter, known));
    }
    mixed.shuffle(_random);

    return [
      ...questions,
      ...mixed,
      for (final word in words.take(wordCount)) _wordQuestion(word, known),
    ];
  }

  /// A free practice round. Letters with lower [accuracy] show up more often.
  List<Question> practice(
    ExerciseKind kind,
    List<String> pool, {
    Map<String, double> accuracy = const {},
  }) {
    assert(pool.length >= 2);
    if (kind == ExerciseKind.word) {
      final words = wordsFor(pool)..shuffle(_random);
      return [
        for (final word in words.take(practiceLength))
          _wordQuestion(word, pool),
      ];
    }

    final questions = <Question>[];
    String? previous;
    for (var i = 0; i < practiceLength; i++) {
      final candidates = pool.where((l) => l != previous).toList();
      final letter = _weighted(candidates, accuracy);
      previous = letter;
      questions.add(_question(kind, letter, pool));
    }
    return questions;
  }

  String _weighted(List<String> letters, Map<String, double> accuracy) {
    final weights = [
      for (final l in letters) 1 + 3 * (1 - (accuracy[l] ?? 0.5)),
    ];
    var roll = _random.nextDouble() * weights.reduce((a, b) => a + b);
    for (var i = 0; i < letters.length; i++) {
      roll -= weights[i];
      if (roll <= 0) return letters[i];
    }
    return letters.last;
  }

  Question _question(
    ExerciseKind kind,
    String answer,
    List<String> known, {
    bool showHint = false,
  }) {
    return Question(
      kind: kind,
      answer: answer,
      choices: kind == ExerciseKind.send ? const [] : _choices(answer, known),
      showHint: showHint,
    );
  }

  /// The answer plus distractors. Known letters are preferred; upcoming ones
  /// fill the gaps in the first levels.
  List<String> _choices(String answer, List<String> known) {
    final others = known.where((l) => l != answer).toList()..shuffle(_random);
    for (final letter in learningOrder) {
      if (others.length >= choiceCount - 1) break;
      if (letter != answer && !others.contains(letter)) others.add(letter);
    }
    return [answer, ...others.take(choiceCount - 1)]..shuffle(_random);
  }

  Question _wordQuestion(String word, List<String> known) {
    const bankSize = 8;
    final bank = word.split('').toSet();
    final extras = known.where((l) => !bank.contains(l)).toList()
      ..shuffle(_random);
    for (final letter in extras) {
      if (bank.length >= bankSize) break;
      bank.add(letter);
    }
    return Question(
      kind: ExerciseKind.word,
      answer: word,
      choices: bank.toList()..sort(),
    );
  }
}
