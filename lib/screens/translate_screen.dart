import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../app.dart';
import '../audio/morse_player.dart';
import '../data/morse.dart';
import '../theme/app_theme.dart';
import '../widgets/common.dart';
import '../widgets/paper_tape.dart';
import '../widgets/signal_lamp.dart';

/// Turns text into Morse and Morse back into text.
class TranslateScreen extends StatefulWidget {
  const TranslateScreen({super.key});

  @override
  State<TranslateScreen> createState() => _TranslateScreenState();
}

class _TranslateScreenState extends State<TranslateScreen> {
  /// Keeps the generated audio at a reasonable length.
  static const _maxLength = 200;

  final _input = TextEditingController();
  late MorsePlayer _player;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _player = AppScope.of(context).player;
  }

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  Future<void> _copy(String value) async {
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('Copied')));
  }

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final input = _input.text;
    final fromMorse = looksLikeMorse(input);
    final code = fromMorse ? normalizeMorse(input) : encodeMorse(input);
    final output = fromMorse ? decodeMorse(input) : code;

    return PageFrame(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
        children: [
          Text('Translate', style: AppType.display(34)),
          const SizedBox(height: 4),
          Text(
            'Type words, or type dots and dashes. Put a space between letters '
            'and / between words.',
            style: text.bodyMedium,
          ),
          const SizedBox(height: 16),
          TextField(
            controller: _input,
            minLines: 2,
            maxLines: 5,
            maxLength: _maxLength,
            autocorrect: false,
            enableSuggestions: false,
            smartDashesType: SmartDashesType.disabled,
            style: text.bodyLarge,
            decoration: InputDecoration(
              hintText: 'Hello world',
              filled: true,
              fillColor: AppColors.abyss,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: BorderSide.none,
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
                borderSide: const BorderSide(color: AppColors.lamp, width: 2),
              ),
              suffixIcon: input.isEmpty
                  ? null
                  : IconButton(
                      tooltip: 'Clear text',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _player.stop(this);
                        setState(_input.clear);
                      },
                    ),
            ),
            onChanged: (_) {
              _player.stop(this);
              setState(() {});
            },
          ),
          const SizedBox(height: 8),
          ListenableBuilder(
            listenable: _player,
            builder: (context, _) {
              final playing = _player.isPlaying(this);
              return Column(
                children: [
                  PaperTape(
                    code: code,
                    revealed: _player.sentCount(this),
                    placeholder: 'Your message prints here',
                    markSize: 8,
                  ),
                  const SizedBox(height: 24),
                  SignalLamp(
                    lit: _player.isLampOn(this),
                    size: 110,
                    semanticLabel: playing ? 'Stop' : 'Play message',
                    onTap: () => _toggle(code, playing),
                  ),
                  const SizedBox(height: 20),
                  KeyButton.label(
                    playing ? 'Stop' : 'Play message',
                    icon: playing
                        ? Icons.stop_rounded
                        : Icons.play_arrow_rounded,
                    onPressed: code.isEmpty
                        ? null
                        : () => _toggle(code, playing),
                  ),
                ],
              );
            },
          ),
          if (output.isNotEmpty) ...[
            const SizedBox(height: 28),
            Row(
              children: [
                Expanded(
                  child: Text(
                    fromMorse ? 'Text' : 'Morse code',
                    style: text.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Copy result',
                  icon: const Icon(Icons.copy_rounded),
                  onPressed: () => _copy(output),
                ),
              ],
            ),
            SelectableText(
              output,
              style: text.bodyLarge?.copyWith(
                fontSize: fromMorse ? 22 : 24,
                letterSpacing: fromMorse ? 0 : 2,
              ),
            ),
          ] else if (input.trim().isNotEmpty) ...[
            const SizedBox(height: 28),
            Text(
              'None of these characters have a Morse code. Use letters, '
              'numbers or common punctuation.',
              style: text.bodyLarge,
            ),
          ],
        ],
      ),
    );
  }

  void _toggle(String code, bool playing) {
    if (playing) {
      _player.stop(this);
    } else if (code.isNotEmpty) {
      FocusManager.instance.primaryFocus?.unfocus();
      _player.play(code, owner: this);
    }
  }
}
