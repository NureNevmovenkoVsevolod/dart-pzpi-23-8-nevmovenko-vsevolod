/// Завантаження, групування й сортування вакансій.
library;

import 'package:vacancy_registry/level.dart';
import 'package:vacancy_registry/repository.dart';
import 'package:vacancy_registry/vacancy.dart';

/// Умова відбору вакансій.
typedef VacancyTest = bool Function(Vacancy vacancy);

/// Коректні вакансії та описи відхилених рядків.
typedef RegistryContent = ({
  Repository<Vacancy> vacancies,
  List<String> errors,
});

/// Показники групи вакансій.
typedef GroupSummary = ({Level level, int count, double averageSalary});

/// Умова «стек містить технологію [technology]».
VacancyTest requiresTechnology(String technology) =>
    (vacancy) => vacancy.stack.contains(technology);

/// Розбирає й перевіряє рядки [lines] станом на [today].
RegistryContent loadRegistry(
  Iterable<String> lines, {
  required DateTime today,
}) {
  final vacancies = Repository<Vacancy>();
  final errors = <String>[];
  for (final (index, line) in lines.indexed) {
    final number = index + 1;
    try {
      final vacancy = Vacancy.cached(line);
      final problems = vacancy.validate(today: today);
      if (problems.isEmpty) {
        vacancies.add(vacancy);
      } else {
        errors.add('Рядок $number: ${problems.join('; ')}');
      }
    } on FormatException catch (error) {
      errors.add('Рядок $number: ${error.message}');
    }
  }
  return (vacancies: vacancies, errors: errors);
}

/// Компанії, які опублікували [vacancies].
Repository<Company> companiesOf(Iterable<Vacancy> vacancies) {
  final companies = Repository<Company>();
  for (final vacancy in vacancies) {
    companies.add(Company(vacancy.company, vacancy.contact));
  }
  return companies;
}

/// Середнє значення середин вилок або `null` для порожнього набору.
double? averageSalary(Iterable<Vacancy> vacancies) => vacancies.isEmpty
    ? null
    : vacancies.fold(0.0, (sum, vacancy) => sum + vacancy.middleSalary) /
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

/// Групи вакансій за рівнем у порядку [Level.values]; порожніх груп немає.
Map<Level, List<Vacancy>> groupByLevel(Iterable<Vacancy> vacancies) => {
  for (final level in Level.values)
    if (vacancies.any((vacancy) => vacancy.level == level))
      level: vacancies.where((vacancy) => vacancy.level == level).toList(),
};

/// Кількість вакансій і середня зарплата кожної групи з [groups].
List<GroupSummary> summarizeGroups(Map<Level, List<Vacancy>> groups) => groups
    .entries
    .map(
      (group) => (
        level: group.key,
        count: group.value.length,
        averageSalary: averageSalary(group.value) ?? 0,
      ),
    )
    .toList();

/// Порівнює вакансії за серединою зарплатної вилки.
int compareBySalary(Vacancy a, Vacancy b) =>
    a.middleSalary.compareTo(b.middleSalary);

/// Порівнює вакансії за датою публікації.
int compareByDate(Vacancy a, Vacancy b) =>
    a.publishedAt.compareTo(b.publishedAt);

/// Новий список вакансій, упорядкований функцією [compare].
List<Vacancy> sortVacancies(
  Iterable<Vacancy> vacancies,
  Comparator<Vacancy> compare, {
  bool ascending = true,
}) => vacancies.toList()..sort(ascending ? compare : (a, b) => compare(b, a));
