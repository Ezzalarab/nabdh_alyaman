/// "yyyy-MM-dd HH:mm" in the phone's time, kept left-to-right inside Arabic
/// text. Text that is not a date is returned as it came.
String formatNotificationDate(String raw) {
  final date = DateTime.tryParse(raw)?.toLocal();
  if (date == null) return raw;
  String two(int n) => n.toString().padLeft(2, '0');
  return '\u2066${date.year}-${two(date.month)}-${two(date.day)} '
      '${two(date.hour)}:${two(date.minute)}\u2069';
}
