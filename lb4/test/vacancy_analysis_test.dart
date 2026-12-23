import 'package:test/test.dart';
import 'package:vacancy_registry/vacancy_registry.dart';

void main() {
  final today = DateTime.utc(2026, 12, 24);
  late List<Vacancy> vacancies;
  late List<String> errors;

  setUp(() async {
    (:vacancies, :errors) = await importVacancies(
      readLines('data/vacancies.csv'),
      today: today,
    );
  });

  test('імпорт відділяє коректні рядки від відхилених', () {
    expect(vacancies, hasLength(13));
    expect(errors.map((error) => error.split(':').first), [
      'Рядок 4',
      'Рядок 9',
      'Рядок 11',
      'Рядок 13',
      'Рядок 17',
    ]);
  });

  test('агрегує зарплати', () {
    // Середини вилок: 2700, 4400 і 1200.
    final dart = filterVacancies(vacancies, technology: 'dart');
    expect(averageSalary(dart), closeTo(8300 / 3, 1e-9));
    expect(salaryBounds(vacancies), (min: 700, max: 8000));
    expect(averageSalary([]), isNull);
    expect(salaryBounds([]), isNull);
  });

  test('поєднує умови відбору', () {
    final found = filterVacancies(
      vacancies,
      level: Level.senior,
      technology: 'Docker',
      minSalary: 6000,
    );
    expect(found.map((v) => v.position), ['DevOps Engineer']);
  });

  test('групує за рівнем без втрати записів', () {
    final summary = summarizeGroups(groupByLevel(vacancies));
    expect(summary.map((group) => group.level), Level.values);
    expect(summary.fold(0, (sum, group) => sum + group.count), 13);
  });

  test('сортує в обох напрямах', () {
    final cheapest = sortVacancies(vacancies, compareBySalary);
    final newest = sortVacancies(vacancies, compareByDate, ascending: false);
    expect(cheapest.first.position, 'Data Analyst');
    expect(newest.first.company, 'FinTrack');
  });
}
