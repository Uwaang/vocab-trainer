/// Study days run from 04:00 to 04:00 local time and are written `yyyy-MM-dd`.
abstract final class StudyDay {
  static const boundaryHour = 4;

  /// The study day that contains [instant] (any time zone; converted to local).
  static String of(DateTime instant) {
    final local = instant.toLocal();
    final shifted = DateTime(local.year, local.month, local.day, local.hour - boundaryHour, local.minute);
    return _format(shifted.year, shifted.month, shifted.day);
  }

  /// The local moment at which [day] starts (04:00).
  static DateTime startOf(String day) {
    final d = _parse(day);
    return DateTime(d.year, d.month, d.day, boundaryHour);
  }

  /// The moment the study day containing [instant] ends, in UTC.
  ///
  /// A card is due today when its due time is before this moment.
  static DateTime endOf(DateTime instant) => startOf(addDays(of(instant), 1)).toUtc();

  static String addDays(String day, int days) {
    final d = _parse(day);
    final shifted = DateTime.utc(d.year, d.month, d.day + days);
    return _format(shifted.year, shifted.month, shifted.day);
  }

  /// Whole days from [from] to [to]; negative when [to] is earlier.
  static int daysBetween(String from, String to) => _parse(to).difference(_parse(from)).inDays;

  /// The Monday of the week (Monday to Sunday) that contains [day].
  static String weekStartOf(String day) => addDays(day, 1 - _parse(day).weekday);

  static DateTime _parse(String day) {
    final parts = day.split('-').map(int.parse).toList();
    return DateTime.utc(parts[0], parts[1], parts[2]);
  }

  static String _format(int year, int month, int day) =>
      '${year.toString().padLeft(4, '0')}-${month.toString().padLeft(2, '0')}-${day.toString().padLeft(2, '0')}';
}
