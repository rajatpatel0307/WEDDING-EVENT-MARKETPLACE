/// Exact decimal/JSON-money parsing. Arithmetic on financial totals remains on
/// the server; this type only preserves and formats the returned minor units.
class MoneyValue {
  const MoneyValue(this.minor);
  final int minor;
  static MoneyValue? parse(Object? value) {
    if (value == null) return null;
    final text = value.toString();
    final match = RegExp(r'^(-?)(\d+)(?:\.(\d+))?$').firstMatch(text);
    if (match == null) throw const FormatException('Invalid money.');
    final fraction = match.group(3) ?? '';
    if (fraction.length > 2 &&
        fraction.substring(2).replaceAll('0', '').isNotEmpty) {
      throw const FormatException('Money has unsupported precision.');
    }
    final amount =
        int.parse(match.group(2)!) * 100 +
        int.parse('${fraction}00'.substring(0, 2));
    return MoneyValue(match.group(1) == '-' ? -amount : amount);
  }

  String get decimal =>
      '${minor < 0 ? '-' : ''}${minor.abs() ~/ 100}.${(minor.abs() % 100).toString().padLeft(2, '0')}';
}
