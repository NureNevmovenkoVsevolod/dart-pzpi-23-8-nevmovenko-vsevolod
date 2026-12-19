import 'package:vacancy_registry/vacancy_analysis.dart';
import 'package:vacancy_registry/vacancy_data.dart';
import 'package:vacancy_registry/vacancy_report.dart';

const _technology = 'Dart';
const _freshPeriod = Duration(days: 14);
const _shortListLength = 3;

void main() {
  final now = DateTime.now();
  // Лише дата й UTC: вік у днях не залежить від години та переведення часу.
  final today = DateTime.utc(now.year, now.month, now.day);
  final (:vacancies, :errors) = loadRegistry(rawVacancies, today: today);

  print('Реєстр вакансій станом на ${formatDate(today)}');
  print('Рядків: ${rawVacancies.length}, коректних: ${vacancies.length}');
  print('\nВідхилено:');
  errors.forEach(print);

  final dart = vacancies.where(requiresTechnology(_technology));
  print('\nВакансії зі стеком $_technology:');
  dart.map(formatTitle).forEach(print);
  print('Середня зарплата: ${_formatSalary(averageSalary(dart))}');

  if (salaryBounds(vacancies) case (:final min, :final max)) {
    print('Межі зарплат у реєстрі: $min–$max USD');
  }

  print('\nЗа рівнями:');
  for (final (:name, :count, :averageSalary) in summarizeGroups(
    groupByLevel(vacancies),
  )) {
    print('$name: $count, у середньому ${_formatSalary(averageSalary)}');
  }

  print('\nНайвищі зарплати:');
  print(buildReport(vacancies, today: today));
  print('Найнижчі зарплати:');
  print(
    buildReport(
      vacancies,
      today: today,
      topCount: _shortListLength,
      ascending: true,
    ),
  );

  final fresh = vacancies.where(publishedWithin(_freshPeriod, today: today));
  print('Опубліковано за останні ${_freshPeriod.inDays} днів, спершу нові:');
  sortVacancies(fresh, compareByDate, ascending: false)
      .map(
        (vacancy) =>
            '${formatTitle(vacancy)} — ${ageInDays(vacancy, today: today)} дн.',
      )
      .forEach(print);
}

String _formatSalary(double? salary) =>
    salary == null ? 'немає даних' : '${salary.toStringAsFixed(0)} USD';
