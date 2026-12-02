import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app.dart';
import 'audio/morse_player.dart';
import 'audio/tone_output.dart';
import 'logic/progress_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  LicenseRegistry.addLicense(_fontLicenses);

  final progress = await ProgressStore.load();
  final player = MorsePlayer(output: SoLoudToneOutput(), settings: progress);

  runApp(DitDahApp(progress: progress, player: player));
}

Stream<LicenseEntry> _fontLicenses() async* {
  for (final (package, file) in const [
    ('Bricolage Grotesque', 'assets/fonts/Bricolage-OFL.txt'),
    ('Atkinson Hyperlegible', 'assets/fonts/Atkinson-OFL.txt'),
  ]) {
    yield LicenseEntryWithLineBreaks([
      package,
    ], await rootBundle.loadString(file));
  }
}
