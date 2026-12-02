import 'package:flutter/material.dart';

import '../app.dart';
import '../logic/progress_store.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/paper_tape.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  static const _sample = '... --- ...';

  late AppScope _scope;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _scope = AppScope.of(context);
  }

  @override
  void dispose() {
    _scope.player.stop(this);
    super.dispose();
  }

  Future<void> _confirmReset() async {
    final reset = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset all progress?'),
        content: const Text(
          'Your stars, unlocked levels and answer history will be deleted. '
          'This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Keep progress'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text(
              'Reset progress',
              style: TextStyle(color: AppColors.flare),
            ),
          ),
        ],
      ),
    );
    if (reset != true || !mounted) return;
    await _scope.progress.resetProgress();
    if (!mounted) return;
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('Progress reset')));
  }

  @override
  Widget build(BuildContext context) {
    final progress = _scope.progress;
    final player = _scope.player;
    final text = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: SafeArea(
        child: PageFrame(
          child: ListenableBuilder(
            listenable: progress,
            builder: (context, _) => ListView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
              children: [
                Text(
                  'Speed: ${progress.wpm} words per minute',
                  style: text.titleMedium,
                ),
                Text(
                  'Beginners do well between 8 and 12.',
                  style: text.bodyMedium,
                ),
                Slider(
                  value: progress.wpm.toDouble(),
                  min: ProgressStore.minWpm.toDouble(),
                  max: ProgressStore.maxWpm.toDouble(),
                  divisions: ProgressStore.maxWpm - ProgressStore.minWpm,
                  label: '${progress.wpm}',
                  semanticFormatterCallback: (v) =>
                      '${v.round()} words per minute',
                  onChanged: (v) => progress.wpm = v.round(),
                ),
                const SizedBox(height: 16),
                Text(
                  'Tone pitch: ${progress.pitch} Hz',
                  style: text.titleMedium,
                ),
                Slider(
                  value: progress.pitch.toDouble(),
                  min: ProgressStore.minPitch.toDouble(),
                  max: ProgressStore.maxPitch.toDouble(),
                  divisions:
                      (ProgressStore.maxPitch - ProgressStore.minPitch) ~/ 50,
                  label: '${progress.pitch}',
                  semanticFormatterCallback: (v) => '${v.round()} hertz',
                  onChanged: (v) => progress.pitch = v.round(),
                ),
                const SizedBox(height: 8),
                ListenableBuilder(
                  listenable: player,
                  builder: (context, _) => PaperTape(
                    code: _sample,
                    revealed: player.sentCount(this),
                    markSize: 10,
                    height: 60,
                  ),
                ),
                const SizedBox(height: 16),
                KeyButton.label(
                  'Play SOS',
                  icon: Icons.play_arrow_rounded,
                  secondary: true,
                  onPressed: () => player.play(_sample, owner: this),
                ),
                const SizedBox(height: 24),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Sound'),
                  subtitle: const Text('The lamp still flashes when off'),
                  value: progress.soundOn,
                  onChanged: (v) {
                    player.stop();
                    progress.soundOn = v;
                  },
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: const Text('Vibration'),
                  subtitle: const Text('Buzz on key presses and answers'),
                  value: progress.hapticsOn,
                  onChanged: (v) => progress.hapticsOn = v,
                ),
                const Divider(height: 40),
                TextButton.icon(
                  icon: const Icon(
                    Icons.delete_forever_rounded,
                    color: AppColors.flare,
                  ),
                  label: const Text(
                    'Reset progress',
                    style: TextStyle(color: AppColors.flare),
                  ),
                  onPressed: _confirmReset,
                ),
                TextButton(
                  onPressed: () => showLicensePage(
                    context: context,
                    applicationName: 'Dit Dah',
                  ),
                  child: const Text('Licences'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
