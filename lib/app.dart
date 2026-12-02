import 'package:flutter/material.dart';

import 'audio/morse_player.dart';
import 'logic/progress_store.dart';
import 'screens/home_shell.dart';
import 'theme/app_theme.dart';

/// Gives every screen access to saved progress and the Morse player.
class AppScope extends InheritedWidget {
  const AppScope({
    super.key,
    required this.progress,
    required this.player,
    required super.child,
  });

  final ProgressStore progress;
  final MorsePlayer player;

  static AppScope of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!;

  @override
  bool updateShouldNotify(AppScope oldWidget) =>
      progress != oldWidget.progress || player != oldWidget.player;
}

class DitDahApp extends StatefulWidget {
  const DitDahApp({
    super.key,
    required this.progress,
    required this.player,
    this.home = const HomeShell(),
  });

  final ProgressStore progress;
  final MorsePlayer player;
  final Widget home;

  @override
  State<DitDahApp> createState() => _DitDahAppState();
}

class _DitDahAppState extends State<DitDahApp> {
  late final AppLifecycleListener _lifecycle = AppLifecycleListener(
    onInactive: () => widget.player.stop(),
  );

  @override
  void initState() {
    super.initState();
    _lifecycle; // Start listening.
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      progress: widget.progress,
      player: widget.player,
      child: MaterialApp(
        title: 'Dit Dah',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: widget.home,
      ),
    );
  }
}
