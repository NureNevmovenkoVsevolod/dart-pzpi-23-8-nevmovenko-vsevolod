import 'package:test/test.dart';
import 'package:vacancy_registry/vacancy_analysis.dart';
import 'package:vacancy_registry/vacancy_data.dart';

void main() {
  final today = DateTime.utc(2026, 12, 24);
  final (:vacancies, :errors) = loadRegistry(rawVacancies, today: today);

  test('відділяє коректні записи від відхилених', () {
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
    final dart = vacancies.where(requiresTechnology('Dart'));
    // Середини вилок: 2700, 4400 і 1200.
    expect(averageSalary(dart), closeTo(8300 / 3, 1e-9));
    expect(salaryBounds(vacancies), (min: 700, max: 8000));
    expect(averageSalary([]), isNull);
    expect(salaryBounds([]), isNull);
  });

  test('групує за рівнем без втрати записів', () {
    final summary = summarizeGroups(groupByLevel(vacancies));
    expect(summary.map((group) => group.name), [
      'Junior',
      'Middle',
      'Senior',
      'Lead',
    ]);
    expect(summary.fold(0, (sum, group) => sum + group.count), 13);
    expect(summary.last.averageSalary, 6625);
  });

  test('сортує в обох напрямах і не змінює вихідний список', () {
    final before = vacancies.toList();
    final cheapest = sortVacancies(vacancies, compareBySalary);
    final newest = sortVacancies(vacancies, compareByDate, ascending: false);
    expect(cheapest.first.position, 'Data Analyst');
    expect(newest.first.company, 'FinTrack');
    expect(vacancies, before);
  });

  test('рахує вік і відбирає свіжі вакансії включно з межею', () {
    final fresh = vacancies.where(
      publishedWithin(const Duration(days: 22), today: today),
    );
    final ages = fresh.map((v) => ageInDays(v, today: today));
    expect(ages, contains(22));
    expect(ages, everyElement(lessThanOrEqualTo(22)));
  });

  test('лічильники незалежні', () {
    final first = makeCounter()..call();
    final second = makeCounter();
    expect((first(), second()), (2, 1));
  });
}
