/// Стани публікації вакансії.
library;

/// Кількість днів, протягом яких вакансія вважається новою.
const freshDays = 14;

/// Кількість днів, протягом яких вакансія лишається актуальною.
const activeDays = 60;

/// За скільки днів до завершення строку варто нагадати про оновлення.
const reminderDays = 7;

/// Стан публікації, який залежить від її віку.
sealed class const PublicationStatus(
  /// Вік публікації в днях.
  final int age,
) {
  /// Створює стан для віку [age].
  this;

  /// Визначає стан за віком [age] у днях.
  factory PublicationStatus.fromAge(int age) => switch (age) {
    <= freshDays => Fresh(age),
    <= activeDays => Active(age),
    _ => Expired(age),
  };

  /// Короткий опис стану.
  String describe();
}

/// Нова публікація.
class const Fresh(super.age) extends PublicationStatus {
  /// Створює стан нової публікації.
  this;

  @override
  String describe() => 'нова, $age дн.';
}

/// Актуальна публікація.
class const Active(super.age) extends PublicationStatus {
  /// Створює стан актуальної публікації.
  this;

  /// Кількість днів до завершення строку.
  int get daysLeft => activeDays - age;

  @override
  String describe() => 'актуальна, лишилося $daysLeft дн.';
}

/// Застаріла публікація.
class const Expired(super.age) extends PublicationStatus {
  /// Створює стан застарілої публікації.
  this;

  @override
  String describe() => 'застаріла на ${age - activeDays} дн.';
}

/// Рекомендована дія для вакансії у стані [status].
String recommendAction(PublicationStatus status) => switch (status) {
  Fresh() => 'показувати першою',
  Active(:final daysLeft) when daysLeft <= reminderDays =>
    'нагадати про оновлення',
  Active() => 'лишити в реєстрі',
  Expired() => 'перенести в архів',
};
