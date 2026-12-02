import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app.dart';
import '../theme/app_theme.dart';

/// The telegraph key: a short press sends a dot and a long press sends a dash.
/// The space bar works too.
///
/// The ring around the knob fills while the key is held. A full ring means the
/// press now counts as a dash.
class TelegraphKey extends StatefulWidget {
  const TelegraphKey({
    super.key,
    required this.onSymbol,
    this.onPressStart,
    this.onPressCancel,
    this.enabled = true,
    this.size = 168,
  });

  /// Called on release with `.` or `-`.
  final ValueChanged<String> onSymbol;

  final VoidCallback? onPressStart;

  /// Called when a press ends without sending a signal.
  final VoidCallback? onPressCancel;

  final bool enabled;
  final double size;

  @override
  State<TelegraphKey> createState() => _TelegraphKeyState();
}

class _TelegraphKeyState extends State<TelegraphKey>
    with SingleTickerProviderStateMixin {
  late final AnimationController _hold = AnimationController(vsync: this);
  late AppScope _scope;

  /// Time of the press in progress, or null when the key is up.
  Duration? _pressedAt;
  int? _pointer;

  bool get _isDown => _pressedAt != null;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scope = AppScope.of(context);
    if (_scope.progress.soundOn) {
      _scope.player.output.prepareKey(_scope.progress.pitch);
    }
  }

  @override
  void didUpdateWidget(TelegraphKey oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.enabled && _isDown) _cancel();
  }

  @override
  void dispose() {
    if (_isDown) _scope.player.output.keyUp();
    _hold.dispose();
    super.dispose();
  }

  void _press(Duration time) {
    if (!widget.enabled || _isDown) return;
    widget.onPressStart?.call();
    _scope.player.stop();
    final progress = _scope.progress;
    if (progress.soundOn) _scope.player.output.keyDown(progress.pitch);
    if (progress.hapticsOn) HapticFeedback.lightImpact();
    _hold
      ..duration = progress.dashThreshold
      ..forward(from: 0);
    setState(() => _pressedAt = time);
  }

  void _release(Duration time) {
    final start = _pressedAt;
    if (start == null) return;
    final long = time - start >= _scope.progress.dashThreshold;
    _cancel();
    widget.onSymbol(long ? '-' : '.');
  }

  void _cancel() {
    _scope.player.output.keyUp();
    _pointer = null;
    _hold
      ..stop()
      ..value = 0;
    setState(() => _pressedAt = null);
  }

  void _abandon() {
    _cancel();
    widget.onPressCancel?.call();
  }

  /// A tap from a screen reader, which cannot hold the key.
  void _send(String symbol) {
    if (!widget.enabled) return;
    widget.onPressStart?.call();
    widget.onSymbol(symbol);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (event.logicalKey != LogicalKeyboardKey.space) {
      return KeyEventResult.ignored;
    }
    if (event is KeyDownEvent) _press(event.timeStamp);
    if (event is KeyUpEvent) _release(event.timeStamp);
    return KeyEventResult.handled;
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.size;
    return Focus(
      autofocus: true,
      onKeyEvent: _onKey,
      onFocusChange: (focused) {
        if (!focused && _isDown && mounted) _abandon();
      },
      child: Semantics(
        button: true,
        enabled: widget.enabled,
        label: 'Telegraph key',
        hint: 'Tap for a dot, long press for a dash',
        onTap: () => _send('.'),
        onLongPress: () => _send('-'),
        excludeSemantics: true,
        // Claims vertical drags so a wobbly finger does not scroll the page.
        child: GestureDetector(
          onVerticalDragStart: (_) {},
          child: Listener(
            onPointerDown: (e) {
              if (_pointer != null) return;
              _pointer = e.pointer;
              _press(e.timeStamp);
            },
            onPointerUp: (e) {
              if (e.pointer == _pointer) _release(e.timeStamp);
            },
            onPointerCancel: (e) {
              if (e.pointer == _pointer && _isDown) _abandon();
            },
            child: Opacity(
              opacity: widget.enabled ? 1 : 0.45,
              child: SizedBox.square(
                dimension: size,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Positioned.fill(
                      child: AnimatedBuilder(
                        animation: _hold,
                        builder: (context, _) => CircularProgressIndicator(
                          value: _hold.value,
                          strokeWidth: 6,
                          color: _hold.isCompleted
                              ? AppColors.kelp
                              : AppColors.paper,
                          backgroundColor: AppColors.abyss,
                        ),
                      ),
                    ),
                    Container(
                      width: size - 28,
                      height: size - 28,
                      margin: EdgeInsets.only(top: _isDown ? 8 : 0),
                      padding: const EdgeInsets.all(18),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.lamp,
                        boxShadow: [
                          BoxShadow(
                            color: AppColors.lampShade,
                            offset: Offset(0, _isDown ? 2 : 10),
                          ),
                        ],
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          'Tap or hold',
                          style: AppType.display(20, color: AppColors.ink),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
