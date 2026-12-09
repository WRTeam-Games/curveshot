/// Name entry rules: length, allowed characters and a simple profanity
/// filter. Pure Dart.
abstract final class NameRules {
  /// Longest name.
  static const int maxLength = 12;

  /// Name used when nobody types one.
  static const String guest = 'Guest';

  static final RegExp _allowed = RegExp(r'^[A-Za-z0-9 ._\-]+$');

  // Insults and slurs blocked wherever they appear, matched after removing
  // spaces, punctuation and common letter swaps (0→o, 1→i, 3→e, 4→a, 5→s,
  // 7→t, 8→b, @→a, $→s). None of these turns up inside ordinary names.
  static const List<String> _anywhere = [
    'fuck',
    'fuk',
    'fck',
    'bitch',
    'bastard',
    'cunt',
    'pussy',
    'penis',
    'vagina',
    'slut',
    'whore',
    'nigg',
    'retard',
    'nazi',
    'hitler',
    'twat',
    'wank',
    'asshole',
    'dildo',
    'porn',
    'jizz',
    'kkk',
    'chink',
    'kike',
    'tranny',
  ];

  // Short words that also hide inside real names (Shital, Arsenal,
  // Hancock, Essex, Dickson, Pakiza, Spicer, Grape): blocked only as a
  // whole word, or with one of [_rudeEndings] after them.
  static const List<String> _wholeWord = [
    'shit',
    'dick',
    'cock',
    'arse',
    'sex',
    'cum',
    'spic',
    'paki',
    'rape',
    'tits',
    'boob',
    'piss',
    'fag',
  ];

  static const List<String> _rudeEndings = [
    's',
    'y',
    'ty',
    'ed',
    'ing',
    'head',
    'face',
    'hole',
    'bag',
    'ist',
    'ot',
    'got',
  ];

  static String _normalize(String s) {
    final lower = s.toLowerCase();
    final b = StringBuffer();
    for (final ch in lower.split('')) {
      b.write(switch (ch) {
        '0' => 'o',
        '1' || '!' || '|' => 'i',
        '3' => 'e',
        '4' || '@' => 'a',
        '5' || r'$' => 's',
        '7' => 't',
        '8' => 'b',
        _ => RegExp('[a-z]').hasMatch(ch) ? ch : '',
      });
    }
    return b.toString();
  }

  /// Trims [raw] and collapses inner spaces.
  static String clean(String raw) => raw.trim().replaceAll(RegExp(r'\s+'), ' ');

  /// True when [name] contains a blocked word.
  static bool isProfane(String name) {
    final joined = _normalize(name);
    if (_anywhere.any(joined.contains)) return true;
    // Each word on its own, and the whole name run together ("S H I T").
    final words = {
      joined,
      for (final w in name.split(RegExp(r'[\s._\-]+'))) _normalize(w),
    };
    return words.any(_isRudeWord);
  }

  static bool _isRudeWord(String word) => _wholeWord.any(
    (bad) =>
        word == bad ||
        (word.startsWith(bad) &&
            _rudeEndings.contains(word.substring(bad.length))),
  );

  /// Null when [raw] is a valid name, otherwise a short message to show.
  static String? validate(String raw) {
    final name = clean(raw);
    if (name.isEmpty) return 'Type a name';
    if (name.length > maxLength) return 'Up to $maxLength characters';
    if (!_allowed.hasMatch(name)) return 'Letters and numbers only';
    if (isProfane(name)) return 'Please pick another name';
    return null;
  }
}
