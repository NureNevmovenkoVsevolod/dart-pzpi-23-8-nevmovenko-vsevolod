/// Рівні вакансій.
library;

/// Рівень вакансії, від найнижчого до найвищого.
enum Level {
  /// Початковий рівень.
  junior('Junior', 0),

  /// Середній рівень.
  middle('Middle', 1),

  /// Старший рівень.
  senior('Senior', 3),

  /// Керівник команди.
  lead('Lead', 5);

  const Level(this.label, this.minYears);

  /// Назва рівня у вхідних даних і звіті.
  final String label;

  /// Орієнтовний мінімальний досвід у роках.
  final int minYears;

  /// Рівень із назвою [label] або `null`, якщо такого немає.
  static Level? tryParse(String label) =>
      values.where((level) => level.label == label).firstOrNull;

  /// Чи цей рівень не нижчий за [other].
  bool isAtLeast(Level other) => index >= other.index;
}
