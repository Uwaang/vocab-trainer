import 'package:flutter_app/core/learning/study_day.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('StudyDay', () {
    test('the day starts at 04:00 local time', () {
      expect(StudyDay.of(DateTime(2026, 3, 10, 3, 59)), '2026-03-09');
      expect(StudyDay.of(DateTime(2026, 3, 10, 4)), '2026-03-10');
      expect(StudyDay.of(DateTime(2026, 3, 1, 1)), '2026-02-28');
      expect(StudyDay.of(DateTime(2026, 1, 1, 2)), '2025-12-31');
    });

    test('endOf is the next 04:00', () {
      expect(StudyDay.endOf(DateTime(2026, 3, 10, 23)), DateTime(2026, 3, 11, 4).toUtc());
      expect(StudyDay.endOf(DateTime(2026, 3, 10, 2)), DateTime(2026, 3, 10, 4).toUtc());
    });

    test('day arithmetic and week starts', () {
      expect(StudyDay.addDays('2026-02-28', 1), '2026-03-01');
      expect(StudyDay.addDays('2026-01-01', -1), '2025-12-31');
      expect(StudyDay.daysBetween('2026-01-30', '2026-02-02'), 3);
      expect(StudyDay.weekStartOf('2026-12-13'), '2026-12-07'); // Sunday
      expect(StudyDay.weekStartOf('2026-12-07'), '2026-12-07'); // Monday
    });
  });
}
