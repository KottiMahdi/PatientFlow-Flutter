int? timeOfDayToMinutes(String value) {
  final match = RegExp(
    r'^\s*(\d{1,2}):(\d{2})(?:\s*([ap]m))?\s*$',
    caseSensitive: false,
  ).firstMatch(value);

  if (match == null) return null;

  var hour = int.parse(match.group(1)!);
  final minute = int.parse(match.group(2)!);
  final meridiem = match.group(3)?.toLowerCase();

  if (minute > 59) return null;

  if (meridiem != null) {
    if (hour < 1 || hour > 12) return null;
    hour %= 12;
    if (meridiem == 'pm') hour += 12;
  } else if (hour > 23) {
    return null;
  }

  return hour * 60 + minute;
}

int compareTimeOfDayStrings(String left, String right) {
  final leftMinutes = timeOfDayToMinutes(left);
  final rightMinutes = timeOfDayToMinutes(right);

  if (leftMinutes == null && rightMinutes == null) {
    return left.compareTo(right);
  }
  if (leftMinutes == null) return 1;
  if (rightMinutes == null) return -1;
  return leftMinutes.compareTo(rightMinutes);
}
