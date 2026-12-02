import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/morse.dart';
import '../logic/progress_store.dart';
import 'tone.dart';
import 'tone_output.dart';

/// Plays Morse code and reports, in step with the sound, whether the lamp is lit
/// and how many dots and dashes have been sent.
///
/// Every playback has an owner, usually a screen's state object, so that one
/// screen never animates or stops another screen's playback.
class MorsePlayer extends ChangeNotifier {
  MorsePlayer({required this.output, required this.settings});

  final ToneOutput output;
  final ProgressStore settings;

  final List<Timer> _timers = [];
  Completer<void>? _done;
  Object? _owner;
  int _run = 0;
  int _sent = 0;
  bool _lampOn = false;

  bool isPlaying(Object owner) => _done != null && identical(_owner, owner);

  bool isLampOn(Object owner) => _lampOn && identical(_owner, owner);

  /// Dots and dashes sent so far, or null when [owner] is not playing.
  int? sentCount(Object owner) => isPlaying(owner) ? _sent : null;

  /// Plays [code]. Completes when playback ends or is stopped.
  Future<void> play(String code, {required Object owner}) async {
    _cancel();
    final run = ++_run;
    final done = _done = Completer<void>();
    _owner = owner;
    _sent = 0;
    notifyListeners();

    final signals = signalsFor(code);
    final unit = settings.unit;
    if (settings.soundOn) {
      await output.playClip(buildClip(signals, unit, settings.pitch));
    } else {
      await output.stopClip();
    }
    if (run != _run) return;

    var at = Duration.zero;
    for (final signal in signals) {
      final length = unit * signal.units;
      if (signal.on) {
        _timers
          ..add(
            Timer(at, () {
              _lampOn = true;
              _sent++;
              notifyListeners();
            }),
          )
          ..add(
            Timer(at + length, () {
              _lampOn = false;
              notifyListeners();
            }),
          );
      }
      at += length;
    }
    _timers.add(
      Timer(at, () {
        _cancel();
        notifyListeners();
      }),
    );
    return done.future;
  }

  /// Stops playback. With an [owner], only that owner's playback is stopped.
  void stop([Object? owner]) {
    if (_done == null || (owner != null && !identical(_owner, owner))) return;
    _run++;
    _cancel();
    unawaited(output.stopClip());
    // Deferred because screens call this while they are being disposed.
    scheduleMicrotask(notifyListeners);
  }

  void _cancel() {
    for (final timer in _timers) {
      timer.cancel();
    }
    _timers.clear();
    _lampOn = false;
    final done = _done;
    _done = null;
    done?.complete();
  }

  @override
  void dispose() {
    _cancel();
    super.dispose();
  }
}
