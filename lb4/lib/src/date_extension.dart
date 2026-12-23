/// Методи розширення для дат.
library;

const _dateLength = 10;

/// Подання дати й відлік днів.
extension CalendarDate on DateTime {
  /// Дата у форматі РРРР-ММ-ДД.
  String get isoDate => toIso8601String().substring(0, _dateLength);

  /// Кількість повних днів до [other].
  int daysUntil(DateTime other) => other.difference(this).inDays;
}
