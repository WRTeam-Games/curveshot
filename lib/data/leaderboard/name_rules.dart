/// Name entry rules: length, allowed characters and a simple profanity
/// filter. Pure Dart.
abstract final class NameRules {
  /// Longest name.
  static const int maxLength = 12;

  /// Name used when nobody types one.
  static const String guest = 'Guest';

  static final RegExp _allowed = RegExp(r'^[A-Za-z0-9 ._\-]+$');

  // Short, common English insults and slurs, matched after removing
  // spaces, punctuation and common letter swaps (0→o, 1→i, 3→e, 4→a, 5→s,
  // 7→t, @→a, $→s).
  static const List<String> _blocked = [
    'fuck',
    'fuk',
    'fck',
    'shit',
    'sh1t',
    'bitch',
    'bastard',
    'cunt',
    'dick',
    'cock',
    'pussy',
    'penis',
    'vagina',
    'slut',
    'whore',
    'fag',
    'nigg',
    'nigga',
    'retard',
    'rape',
    'nazi',
    'hitler',
    'twat',
    'wank',
    'arse',
    'asshole',
    'dildo',
    'porn',
    'sex',
    'tits',
    'boob',
    'cum',
    'jizz',
    'kkk',
    'piss',
    'spic',
    'chink',
    'kike',
    'paki',
    'tranny',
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
    final n = _normalize(name);
    return _blocked.any(n.contains);
  }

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
