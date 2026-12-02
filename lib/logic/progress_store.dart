import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/morse.dart';

/// Level progress, answer history and settings, saved on the device.
class ProgressStore extends ChangeNotifier {
  ProgressStore(this._prefs) {
    _read();
  }

  static Future<ProgressStore> load() async =>
      ProgressStore(await SharedPreferences.getInstance());

  static const int minWpm = 5;
  static const int maxWpm = 25;
  static const int minPitch = 400;
  static const int maxPitch = 800;

  static const _starsKey = 'stars';
  static const _historyKey = 'history';
  static const _wpmKey = 'wpm';
  static const _pitchKey = 'pitch';
  static const _soundKey = 'sound';
  static const _hapticsKey = 'haptics';
  static const _guideKey = 'seenGuide';

  final SharedPreferences _prefs;

  final Map<String, int> _stars = {};

  /// Per letter: [correct answers, total answers].
  final Map<String, List<int>> _history = {};

  int _wpm = 12;
  int _pitch = 600;
  bool _soundOn = true;
  bool _hapticsOn = true;
  bool _seenGuide = false;

  int get wpm => _wpm;
  int get pitch => _pitch;
  bool get soundOn => _soundOn;
  bool get hapticsOn => _hapticsOn;
  bool get seenGuide => _seenGuide;

  /// Length of one timing unit (one dot) at the chosen speed.
  Duration get unit => Duration(microseconds: 1200000 ~/ _wpm);

  /// A key press at least this long counts as a dash. Kept within a range that
  /// is comfortable for a beginner's hand.
  Duration get dashThreshold =>
      Duration(milliseconds: (2400 / _wpm).round().clamp(180, 320));

  int starsFor(int level) => _stars[letterForLevel(level)] ?? 0;

  bool isPassed(int level) => starsFor(level) > 0;

  bool isUnlocked(int level) =>
      level == 1 || isPassed(level) || isPassed(level - 1);

  /// The first level still to pass, or null when all are done.
  int? get nextLevel {
    for (var level = 1; level <= levelCount; level++) {
      if (!isPassed(level)) return level;
    }
    return null;
  }

  List<String> get learnedLetters => [
    for (var level = 1; level <= levelCount; level++)
      if (isPassed(level)) letterForLevel(level),
  ];

  int get totalStars => _stars.values.fold(0, (sum, s) => sum + s);

  /// Share of correct answers per practised letter.
  Map<String, double> get accuracy => {
    for (final e in _history.entries) e.key: e.value[0] / e.value[1],
  };

  /// Up to five letters answered often enough to judge and still shaky.
  List<String> get weakLetters {
    final scores = accuracy;
    final weak =
        _history.keys
            .where((l) => _history[l]![1] >= 3 && scores[l]! < 0.8)
            .toList()
          ..sort((a, b) => scores[a]!.compareTo(scores[b]!));
    return weak.take(5).toList();
  }

  void recordAnswer(String letter, {required bool correct}) {
    final entry = _history.putIfAbsent(letter, () => [0, 0]);
    if (correct) entry[0]++;
    entry[1]++;
    _prefs.setString(_historyKey, jsonEncode(_history));
    notifyListeners();
  }

  /// Saves a level result, keeping the best star count.
  void completeLevel(int level, int stars) {
    if (stars <= starsFor(level)) return;
    _stars[letterForLevel(level)] = stars;
    _prefs.setString(_starsKey, jsonEncode(_stars));
    notifyListeners();
  }

  set wpm(int value) {
    _wpm = value.clamp(minWpm, maxWpm);
    _prefs.setInt(_wpmKey, _wpm);
    notifyListeners();
  }

  set pitch(int value) {
    _pitch = value.clamp(minPitch, maxPitch);
    _prefs.setInt(_pitchKey, _pitch);
    notifyListeners();
  }

  set soundOn(bool value) {
    _soundOn = value;
    _prefs.setBool(_soundKey, value);
    notifyListeners();
  }

  set hapticsOn(bool value) {
    _hapticsOn = value;
    _prefs.setBool(_hapticsKey, value);
    notifyListeners();
  }

  void markGuideSeen() {
    if (_seenGuide) return;
    _seenGuide = true;
    _prefs.setBool(_guideKey, true);
    notifyListeners();
  }

  /// Clears levels and answer history. Settings are kept.
  Future<void> resetProgress() async {
    _stars.clear();
    _history.clear();
    notifyListeners();
    await _prefs.remove(_starsKey);
    await _prefs.remove(_historyKey);
  }

  void _read() {
    _wpm = (_prefs.getInt(_wpmKey) ?? _wpm).clamp(minWpm, maxWpm);
    _pitch = (_prefs.getInt(_pitchKey) ?? _pitch).clamp(minPitch, maxPitch);
    _soundOn = _prefs.getBool(_soundKey) ?? _soundOn;
    _hapticsOn = _prefs.getBool(_hapticsKey) ?? _hapticsOn;
    _seenGuide = _prefs.getBool(_guideKey) ?? _seenGuide;
    _readMap(_starsKey, (letter, value) {
      if (value is int) _stars[letter] = value.clamp(0, 3);
    });
    _readMap(_historyKey, (letter, value) {
      if (value case [
        final int right,
        final int total,
      ] when total > 0 && right >= 0 && right <= total) {
        _history[letter] = [right, total];
      }
    });
  }

  /// Reads a saved JSON map. Damaged data is ignored so the app still starts.
  void _readMap(String key, void Function(String, Object?) add) {
    final raw = _prefs.getString(key);
    if (raw == null) return;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return;
      for (final e in decoded.entries) {
        if (letterCodes.containsKey(e.key)) add(e.key, e.value);
      }
    } on FormatException catch (error) {
      debugPrint('Ignoring unreadable saved data "$key": $error');
    }
  }
}
