import 'package:intl/intl.dart';

DateTime? parseToUtcPlus7(String raw) {
  final trimmed = raw.trim();
  if (trimmed.isEmpty) return null;

  DateTime? parsed = DateTime.tryParse(trimmed);
  if (parsed == null && trimmed.contains(' ')) {
    parsed = DateTime.tryParse(trimmed.replaceFirst(' ', 'T'));
  }
  if (parsed == null) return null;

  final hasTz = trimmed.endsWith('Z') ||
      trimmed.endsWith('z') ||
      RegExp(r'[+-]\d{2}:?\d{2}$').hasMatch(trimmed);

  final utcDt = hasTz
      ? parsed.toUtc()
      : DateTime.utc(
          parsed.year,
          parsed.month,
          parsed.day,
          parsed.hour,
          parsed.minute,
          parsed.second,
          parsed.millisecond,
        );

  return utcDt.add(const Duration(hours: 7));
}

String formatWibDateTime(String raw) {
  final wib = parseToUtcPlus7(raw);
  if (wib == null) return raw.isEmpty ? '-' : raw;
  return '${DateFormat('dd/MM/yyyy HH:mm').format(wib)} WIB';
}
