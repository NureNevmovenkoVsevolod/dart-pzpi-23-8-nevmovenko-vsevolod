/// Конвеєри обробки, групування й сортування вакансій.
library;

import 'package:vacancy_registry/vacancy_parsing.dart';

/// Умова відбору вакансій.
typedef VacancyTest = bool Function(Vacancy vacancy);

/// Коректні вакансії та описи відхилених рядків.
typedef RegistryContent = ({List<Vacancy> vacancies, List<String> errors});

/// Показники групи вакансій.
typedef GroupSummary = ({String name, int count, double averageSalary});

/// Лічильник, який із кожним викликом повертає наступне число від 1.
int Function() makeCounter() {
  var count = 0;
  return () => ++count;
}

/// Умова «опубліковано не раніше ніж за [period] до [today]».
VacancyTest publishedWithin(Duration period, {required DateTime today}) {
  final earliest = today.subtract(period);
  return (vacancy) => !vacancy.publishedAt.isBefore(earliest);
}

/// Умова «стек містить технологію [technology]».
VacancyTest requiresTechnology(String technology) =>
    (vacancy) => vacancy.stack.contains(technology);

/// Розбирає й перевіряє рядки [lines] станом на [today].
///
/// Кожен відхилений рядок потрапляє до `errors` разом зі своїм номером.
RegistryContent loadRegistry(
  Iterable<String> lines, {
  required DateTime today,
}) {
  final nextNumber = makeCounter();
  // toList() потрібен: лінивий map рахував би номери при кожному обході.
  final rows = lines.map((line) {
    final (:vacancy, :error) = parseLine(line);
    final problems = vacancy == null
        ? [?error]
        : validateVacancy(vacancy, today: today);
    return (number: nextNumber(), vacancy: vacancy, problems: problems);
  }).toList();
  return (
    vacancies: [
      for (final row in rows)
        if (row.problems.isEmpty) ?row.vacancy,
    ],
    errors: rows
        .where((row) => row.problems.isNotEmpty)
        .map((row) => 'Рядок ${row.number}: ${row.problems.join('; ')}')
        .toList(),
  );
}

/// Середина зарплатної вилки [vacancy].
double middleSalary(Vacancy vacancy) =>
    (vacancy.salaryMin + vacancy.salaryMax) / 2;

/// Середнє значення середин вилок або `null` для порожнього набору.
double? averageSalary(Iterable<Vacancy> vacancies) => vacancies.isEmpty
    ? null
    : vacancies.map(middleSalary).fold(0.0, (sum, salary) => sum + salary) /
          vacancies.length;

/// Найменша нижня й найбільша верхня межі вилок або `null` без вакансій.
({int min, int max})? salaryBounds(Iterable<Vacancy> vacancies) {
  final first = vacancies.firstOrNull;
  if (first == null) return null;
  return vacancies.fold<({int min, int max})>(
    (min: first.salaryMin, max: first.salaryMax),
    (bounds, vacancy) => (
      min: vacancy.salaryMin < bounds.min ? vacancy.salaryMin : bounds.min,
      max: vacancy.salaryMax > bounds.max ? vacancy.salaryMax : bounds.max,
    ),
  );
}

/// Групи вакансій за рівнем у порядку [levels]; порожніх груп немає.
Map<String, List<Vacancy>> groupByLevel(Iterable<Vacancy> vacancies) => {
  for (final level in levels)
    if (vacancies.any((vacancy) => vacancy.level == level))
      level: vacancies.where((vacancy) => vacancy.level == level).toList(),
};

/// Кількість вакансій і середня зарплата кожної групи з [groups].
List<GroupSummary> summarizeGroups(Map<String, List<Vacancy>> groups) => groups
    .entries
    .map(
      (group) => (
        name: group.key,
        count: group.value.length,
        averageSalary: averageSalary(group.value) ?? 0,
      ),
    )
    .toList();

/// Порівнює вакансії за серединою зарплатної вилки.
int compareBySalary(Vacancy a, Vacancy b) =>
    middleSalary(a).compareTo(middleSalary(b));

/// Порівнює вакансії за датою публікації.
int compareByDate(Vacancy a, Vacancy b) =>
    a.publishedAt.compareTo(b.publishedAt);

/// Новий список вакансій, упорядкований функцією [compare].
///
/// Якщо [ascending] дорівнює `false`, порядок спадний.
List<Vacancy> sortVacancies(
  Iterable<Vacancy> vacancies,
  Comparator<Vacancy> compare, {
  bool ascending = true,
}) => vacancies.toList()..sort(ascending ? compare : (a, b) => compare(b, a));

/// Вік [vacancy] у повних днях станом на [today].
int ageInDays(Vacancy vacancy, {required DateTime today}) =>
    today.difference(vacancy.publishedAt).inDays;
