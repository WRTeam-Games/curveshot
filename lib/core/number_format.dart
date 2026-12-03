/// Groups the digits of [n] in threes with commas, so big scores read at a
/// glance: `12345` becomes `12,345`, `-1500` becomes `-1,500`.
String groupDigits(int n) {
  final digits = n.abs().toString();
  final b = StringBuffer();
  if (n < 0) b.write('-');
  for (var i = 0; i < digits.length; i++) {
    if (i > 0 && (digits.length - i) % 3 == 0) b.write(',');
    b.write(digits[i]);
  }
  return b.toString();
}
