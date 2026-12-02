/// Morse alphabet, learning order and timing rules (International Morse code).
library;

/// The 26 letters, in alphabetical order.
const Map<String, String> letterCodes = {
  'A': '.-',
  'B': '-...',
  'C': '-.-.',
  'D': '-..',
  'E': '.',
  'F': '..-.',
  'G': '--.',
  'H': '....',
  'I': '..',
  'J': '.---',
  'K': '-.-',
  'L': '.-..',
  'M': '--',
  'N': '-.',
  'O': '---',
  'P': '.--.',
  'Q': '--.-',
  'R': '.-.',
  'S': '...',
  'T': '-',
  'U': '..-',
  'V': '...-',
  'W': '.--',
  'X': '-..-',
  'Y': '-.--',
  'Z': '--..',
};

const Map<String, String> digitCodes = {
  '0': '-----',
  '1': '.----',
  '2': '..---',
  '3': '...--',
  '4': '....-',
  '5': '.....',
  '6': '-....',
  '7': '--...',
  '8': '---..',
  '9': '----.',
};

const Map<String, String> punctuationCodes = {
  '.': '.-.-.-',
  ',': '--..--',
  '?': '..--..',
  '!': '-.-.--',
  '/': '-..-.',
  '=': '-...-',
  '@': '.--.-.',
  "'": '.----.',
  ':': '---...',
  '-': '-....-',
};

const Map<String, String> allCodes = {
  ...letterCodes,
  ...digitCodes,
  ...punctuationCodes,
};

/// One level per letter. Shorter signals come first, following the Morse tree.
const List<String> learningOrder = [
  'E', 'T', //
  'I', 'A', 'N', 'M',
  'S', 'U', 'R', 'W', 'D', 'K', 'G', 'O',
  'H', 'V', 'F', 'L', 'P', 'J', 'B', 'X', 'C', 'Y', 'Z', 'Q',
];

int get levelCount => learningOrder.length;

/// The letter taught by a 1-based [level].
String letterForLevel(int level) => learningOrder[level - 1];

/// Spoken rhythms. Capital syllables are dashes.
const Map<String, String> memoryAids = {
  'A': 'a-PART',
  'B': 'BEAU-ti-ful-ly',
  'C': 'CO-ca CO-la',
  'D': 'DOG did it',
  'E': 'eh',
  'F': 'get a FIRE-man',
  'G': 'GOOD GRA-vy',
  'H': 'hip-pi-ty hop',
  'I': 'i-vy',
  'J': 'a BIG BAD WOLF',
  'K': 'KAN-ga-ROO',
  'L': 'li-NO-le-um',
  'M': 'MA-MA',
  'N': 'NA-vy',
  'O': 'OH MY GOSH',
  'P': 'a PIZ-ZA pie',
  'Q': 'GOD SAVE the QUEEN',
  'R': 'ro-TA-ted',
  'S': 'si-si-si',
  'T': 'TALL',
  'U': 'u-ni-FORM',
  'V': 'vic-to-ry VEE',
  'W': 'the WORLD WAR',
  'X': 'CROSS at the DOOR',
  'Y': "YOU'RE a COOL DUDE",
  'Z': 'ZINC ZOO-keep-er',
};

/// Radio operator rhythm for a single letter code, e.g. `.-` is "di-dah".
String spokenRhythm(String code) {
  final parts = <String>[
    for (var i = 0; i < code.length; i++)
      if (code[i] == '-') 'dah' else if (i == code.length - 1) 'dit' else 'di',
  ];
  return parts.join('-');
}

/// Screen reader friendly name for a code, e.g. "dot dash".
String describeCode(String code) => code
    .split('')
    .map(
      (c) => switch (c) {
        '.' => 'dot',
        '-' => 'dash',
        '/' => 'word space',
        _ => '',
      },
    )
    .where((word) => word.isNotEmpty)
    .join(' ');

/// Converts text to Morse. Letters are separated by a space and words by ` / `.
/// Characters without a Morse code are skipped.
String encodeMorse(String text) {
  return text
      .toUpperCase()
      .split(RegExp(r'\s+'))
      .map(
        (word) => word
            .split('')
            .map((c) => allCodes[c])
            .whereType<String>()
            .join(' '),
      )
      .where((word) => word.isNotEmpty)
      .join(' / ');
}

/// Replaces look-alike characters (pasted dots and dashes) with `.` and `-`,
/// and collapses line breaks and repeated spaces.
String normalizeMorse(String input) => input
    .replaceAll('…', '...')
    .replaceAll(RegExp('[—–−_]'), '-')
    .replaceAll('·', '.')
    .replaceAll('•', '.')
    .replaceAll(RegExp(r'\s+'), ' ')
    .trim();

/// Whether [input] contains only Morse symbols and separators.
bool looksLikeMorse(String input) {
  final normalized = normalizeMorse(input).trim();
  return normalized.contains(RegExp(r'[.\-]')) &&
      RegExp(r'^[.\-/\s]+$').hasMatch(normalized);
}

/// Converts Morse back to text. Unknown symbols become `?`.
String decodeMorse(String input) {
  final reverse = {for (final e in allCodes.entries) e.value: e.key};
  return normalizeMorse(input)
      .split('/')
      .map(
        (word) => word
            .trim()
            .split(RegExp(r'\s+'))
            .where((s) => s.isNotEmpty)
            .map((s) => reverse[s] ?? '?')
            .join(),
      )
      .where((word) => word.isNotEmpty)
      .join(' ');
}

/// A stretch of tone ([on]) or silence, measured in timing units.
class Signal {
  const Signal(this.units, {required this.on});

  final int units;
  final bool on;

  @override
  bool operator ==(Object other) =>
      other is Signal && other.units == units && other.on == on;

  @override
  int get hashCode => Object.hash(units, on);

  @override
  String toString() => '${on ? 'on' : 'off'}($units)';
}

/// Standard timing: dot 1 unit, dash 3. Gaps are 1 unit inside a letter,
/// 3 between letters and 7 between words.
List<Signal> signalsFor(String code) {
  final signals = <Signal>[];
  var gap = 1;
  for (final symbol in code.split('')) {
    switch (symbol) {
      case '.' || '-':
        if (signals.isNotEmpty) signals.add(Signal(gap, on: false));
        signals.add(Signal(symbol == '.' ? 1 : 3, on: true));
        gap = 1;
      case ' ':
        if (gap < 3) gap = 3;
      case '/':
        gap = 7;
    }
  }
  return signals;
}
