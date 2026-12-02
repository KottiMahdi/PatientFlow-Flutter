import 'package:flutter_test/flutter_test.dart';
import 'package:management_cabinet_medical_mobile/core/utils/time_utils.dart';

void main() {
  test('converts 12-hour times to minutes since midnight', () {
    expect(timeOfDayToMinutes('12:15 AM'), 15);
    expect(timeOfDayToMinutes('12:15 PM'), 12 * 60 + 15);
    expect(timeOfDayToMinutes('3:05 pm'), 15 * 60 + 5);
  });

  test('supports 24-hour times and rejects malformed values', () {
    expect(timeOfDayToMinutes('00:10'), 10);
    expect(timeOfDayToMinutes('23:59'), 23 * 60 + 59);
    expect(timeOfDayToMinutes('24:00'), isNull);
    expect(timeOfDayToMinutes('1:60 AM'), isNull);
    expect(timeOfDayToMinutes('unknown'), isNull);
  });

  test('sorts valid times chronologically and invalid values last', () {
    final times = ['12:00 PM', '9:30 AM', '12:00 AM', 'bad'];

    times.sort(compareTimeOfDayStrings);

    expect(times, ['12:00 AM', '9:30 AM', '12:00 PM', 'bad']);
  });
}
