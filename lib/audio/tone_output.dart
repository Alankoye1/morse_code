import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

import 'tone.dart';

/// The speaker. Implementations never throw: when audio is unavailable the app
/// keeps working with its lamp and tape.
abstract class ToneOutput {
  /// Plays a WAV clip, replacing any clip already playing.
  Future<void> playClip(Uint8List wav);

  Future<void> stopClip();

  /// Loads the key tone ahead of the first press.
  Future<void> prepareKey(int pitch);

  /// Starts a steady tone that lasts until [keyUp].
  Future<void> keyDown(int pitch);

  void keyUp();
}

/// Produces no sound. Used by tests.
class SilentToneOutput implements ToneOutput {
  @override
  Future<void> playClip(Uint8List wav) async {}

  @override
  Future<void> stopClip() async {}

  @override
  Future<void> prepareKey(int pitch) async {}

  @override
  Future<void> keyDown(int pitch) async {}

  @override
  void keyUp() {}
}

class SoLoudToneOutput implements ToneOutput {
  final SoLoud _soloud = SoLoud.instance;

  Future<bool>? _ready;

  AudioSource? _clip;
  int _clipTicket = 0;

  Future<AudioSource?>? _keySource;
  int? _keyPitch;
  SoundHandle? _keyHandle;
  int _press = 0;
  bool _held = false;

  static const _attack = Duration(milliseconds: 5);
  static const _release = Duration(milliseconds: 8);
  static const _shortestTap = Duration(milliseconds: 60);

  Future<bool> _ensureReady() => _ready ??= _init();

  Future<bool> _init() async {
    try {
      if (!_soloud.isInitialized) {
        // A small buffer keeps the key tone responsive.
        await _soloud.init(bufferSize: 1024, channels: Channels.mono);
      }
      return true;
    } catch (error) {
      debugPrint('Audio is unavailable: $error');
      _ready = null;
      return false;
    }
  }

  @override
  Future<void> playClip(Uint8List wav) async {
    final ticket = ++_clipTicket;
    if (!await _ensureReady()) return;
    try {
      await _disposeClip();
      final source = await _soloud.loadMem('clip_$ticket.wav', wav);
      if (ticket != _clipTicket) {
        await _soloud.disposeSource(source);
        return;
      }
      _clip = source;
      await _soloud.play(source);
    } catch (error) {
      debugPrint('Could not play the clip: $error');
    }
  }

  @override
  Future<void> stopClip() async {
    _clipTicket++;
    try {
      await _disposeClip();
    } catch (error) {
      debugPrint('Could not stop the clip: $error');
    }
  }

  Future<void> _disposeClip() async {
    final clip = _clip;
    _clip = null;
    if (clip != null && _soloud.isInitialized) {
      await _soloud.disposeSource(clip);
    }
  }

  @override
  Future<void> prepareKey(int pitch) => _loadKey(pitch);

  Future<AudioSource?> _loadKey(int pitch) {
    if (_keyPitch == pitch && _keySource != null) return _keySource!;
    final previous = _keySource;
    _keyPitch = pitch;
    return _keySource = () async {
      if (!await _ensureReady()) {
        _keyPitch = null;
        return null;
      }
      try {
        final old = await previous;
        if (old != null) await _soloud.disposeSource(old);
        return await _soloud.loadMem('key_$pitch.wav', buildLoop(pitch));
      } catch (error) {
        debugPrint('Could not load the key tone: $error');
        _keyPitch = null;
        return null;
      }
    }();
  }

  @override
  Future<void> keyDown(int pitch) async {
    final press = ++_press;
    _held = true;
    final source = await _loadKey(pitch);
    if (source == null || press != _press) return;
    try {
      final handle = await _soloud.play(source, volume: 0, looping: true);
      _soloud.fadeVolume(handle, 1, _attack);
      if (press == _press && _held) {
        _keyHandle = handle;
      } else {
        // Released before the tone started: still sound a short blip.
        _soloud.scheduleStop(handle, _shortestTap);
      }
    } catch (error) {
      debugPrint('Could not sound the key: $error');
    }
  }

  @override
  void keyUp() {
    _held = false;
    final handle = _keyHandle;
    _keyHandle = null;
    if (handle == null) return;
    try {
      _soloud.fadeVolume(handle, 0, _release);
      _soloud.scheduleStop(handle, _release * 2);
    } catch (error) {
      debugPrint('Could not release the key: $error');
    }
  }
}
