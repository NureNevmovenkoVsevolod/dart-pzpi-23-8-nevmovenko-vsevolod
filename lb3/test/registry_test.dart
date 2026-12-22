import 'package:test/test.dart';
import 'package:vacancy_registry/level.dart';
import 'package:vacancy_registry/vacancy_analysis.dart';
import 'package:vacancy_registry/vacancy_data.dart';
import 'package:vacancy_registry/vacancy_report.dart';

void main() {
  final today = DateTime.utc(2026, 12, 24);
  final (vacancies: repository, :errors) = loadRegistry(
    rawVacancies,
    today: today,
  );
  final vacancies = repository.all;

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

  test('шукає за ідентифікатором і не дублює однакові', () {
    final vacancy = vacancies.first;
    repository.add(vacancy);
    expect(vacancies, hasLength(13));
    expect(repository.findById(vacancy.id), same(vacancy));
    expect(repository.findById('немає'), isNull);
    expect(companiesOf(vacancies).all, hasLength(9));
  });

  test('агрегує зарплати', () {
    final dart = repository.where(requiresTechnology('Dart'));
    // Середини вилок: 2700, 4400 і 1200.
    expect(averageSalary(dart), closeTo(8300 / 3, 1e-9));
    expect(salaryBounds(vacancies), (min: 700, max: 8000));
    expect(averageSalary([]), isNull);
    expect(salaryBounds([]), isNull);
  });

  test('групує за рівнем без втрати записів', () {
    final summary = summarizeGroups(groupByLevel(vacancies));
    expect(summary.map((group) => group.level), Level.values);
    expect(summary.fold(0, (sum, group) => sum + group.count), 13);
    expect(summary.last.averageSalary, 6625);
  });

  test('сортує в обох напрямах', () {
    final cheapest = sortVacancies(vacancies, compareBySalary);
    final newest = sortVacancies(vacancies, compareByDate, ascending: false);
    expect(cheapest.first.position, 'Data Analyst');
    expect(newest.first.company, 'FinTrack');
  });

  test('формує звіт', () {
    final lines = buildReport(vacancies, today: today).trim().split('\n');
    expect(lines, hasLength(5));
    expect(
      lines.first,
      'Engineering Manager (CyberGuard), Lead, 6000–8000 USD, 2026-12-08 | '
      '16 дн. | h*@cyberguard.example',
    );
    final single = buildReport(
      vacancies,
      today: today,
      topCount: 1,
      ascending: true,
      separator: '; ',
    );
    expect(single.trim(), startsWith('Data Analyst (AgroCloud), Junior'));
    expect(single.trim(), isNot(contains('\n')));
  });
}
