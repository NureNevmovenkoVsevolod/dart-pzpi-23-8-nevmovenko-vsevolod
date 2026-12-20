/// Вакансія та компанія — сутності реєстру.
library;

import 'package:vacancy_registry/date_extension.dart';
import 'package:vacancy_registry/identifiable.dart';
import 'package:vacancy_registry/level.dart';
import 'package:vacancy_registry/publication_status.dart';

/// Найменша правдоподібна місячна зарплата в USD.
const minPlausibleSalary = 300;

/// Найбільша правдоподібна місячна зарплата в USD.
const maxPlausibleSalary = 20000;

const _fieldSeparator = ';';
const _stackSeparator = ',';
const _fieldCount = 7;

final _salaryPattern = RegExp(r'^(?<min>\d+)-(?<max>\d+)$');
final _datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');
final _contactPattern = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');

/// Вакансія компанії.
class const Vacancy({
  /// Назва компанії.
  required final String company,

  /// Назва посади.
  required final String position,

  /// Стек технологій.
  required final List<String> stack,

  /// Рівень вакансії.
  required final Level level,

  /// Нижня межа зарплатної вилки в USD.
  required final int salaryMin,

  /// Верхня межа зарплатної вилки в USD.
  required final int salaryMax,

  /// Дата публікації в UTC.
  required final DateTime publishedAt,
  @override required final String contact,
}) extends Identifiable with Contactable {
  /// Створює вакансію з готових значень.
  this;

  /// Розбирає рядок [line] реєстру.
  ///
  /// Кидає [FormatException] з причиною, якщо рядок пошкоджено.
  factory Vacancy.fromCsv(String line) {
    final fields = line.split(_fieldSeparator).map((f) => f.trim()).toList();
    if (fields.length != _fieldCount) {
      throw FormatException('полів ${fields.length} замість $_fieldCount');
    }
    final [company, position, stack, levelName, salary, date, contact] = fields;
    final (:min, :max) = _parseSalary(salary);
    final level = Level.tryParse(levelName);
    if (level == null) throw FormatException('невідомий рівень "$levelName"');
    if (!_contactPattern.hasMatch(contact)) {
      throw const FormatException('некоректний контакт');
    }
    return Vacancy(
      company: company,
      position: position,
      stack: List.unmodifiable([
        for (final item in stack.split(_stackSeparator))
          if (item.trim().isNotEmpty) item.trim(),
      ]),
      level: level,
      salaryMin: min,
      salaryMax: max,
      publishedAt: _parseDate(date),
      contact: contact,
    );
  }

  /// Повертає наявну вакансію для вже розібраного рядка [line].
  ///
  /// Новий рядок розбирає [Vacancy.fromCsv].
  factory Vacancy.cached(String line) => _cache[line] ??= Vacancy.fromCsv(line);

  static final Map<String, Vacancy> _cache = {};

  @override
  String get id => '$company/$position/${publishedAt.isoDate}';

  /// Середина зарплатної вилки.
  double get middleSalary => (salaryMin + salaryMax) / 2;

  /// Посада й компанія.
  String get title => '$position ($company)';

  /// Вік запису в повних днях станом на [today].
  int ageInDays(DateTime today) => publishedAt.daysUntil(today);

  /// Стан публікації на [today].
  PublicationStatus statusOn(DateTime today) =>
      PublicationStatus.fromAge(ageInDays(today));

  /// Порушення допустимих значень станом на [today].
  List<String> validate({required DateTime today}) => [
    if (company.isEmpty) 'не вказано компанію',
    if (position.isEmpty) 'не вказано посаду',
    if (stack.isEmpty) 'порожній стек технологій',
    if (salaryMin > salaryMax)
      'нижня межа вилки $salaryMin більша за верхню $salaryMax',
    if (salaryMin < minPlausibleSalary || salaryMax > maxPlausibleSalary)
      'зарплата поза межами $minPlausibleSalary–$maxPlausibleSalary',
    if (publishedAt.isAfter(today)) 'дата публікації в майбутньому',
  ];

  Object get _values => (
    company,
    position,
    stack.join(_stackSeparator),
    level,
    salaryMin,
    salaryMax,
    publishedAt,
    contact,
  );

  @override
  bool operator ==(Object other) =>
      other is Vacancy && other._values == _values;

  @override
  int get hashCode => _values.hashCode;

  @override
  String toString() =>
      '$title, ${level.label}, $salaryMin–$salaryMax USD, '
      '${publishedAt.isoDate}';
}

/// Компанія, яка публікує вакансії.
class const Company(
  /// Назва компанії.
  final String name,
  @override final String contact,
) extends Identifiable with Contactable {
  /// Створює компанію з назвою [name] і адресою [contact].
  this;

  @override
  String get id => name;
}

({int min, int max}) _parseSalary(String text) {
  final match = _salaryPattern.firstMatch(text);
  final min = int.tryParse(match?.namedGroup('min') ?? '');
  final max = int.tryParse(match?.namedGroup('max') ?? '');
  if (min == null || max == null) {
    throw FormatException('некоректна вилка "$text"');
  }
  return (min: min, max: max);
}

DateTime _parseDate(String text) {
  final date = _datePattern.hasMatch(text)
      ? DateTime.tryParse('${text}T00:00:00Z')
      : null;
  // tryParse переносить зайві дні: 31 листопада стає 1 грудня.
  if (date == null || date.isoDate != text) {
    throw FormatException('некоректна дата "$text"');
  }
  return date;
}
