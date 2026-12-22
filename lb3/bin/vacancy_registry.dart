import 'package:vacancy_registry/async_repository.dart';
import 'package:vacancy_registry/date_extension.dart';
import 'package:vacancy_registry/level.dart';
import 'package:vacancy_registry/publication_status.dart';
import 'package:vacancy_registry/vacancy.dart';
import 'package:vacancy_registry/vacancy_analysis.dart';
import 'package:vacancy_registry/vacancy_data.dart';
import 'package:vacancy_registry/vacancy_report.dart';

const _technology = 'Dart';

Future<void> main() async {
  final now = DateTime.now();
  // Поточна дата без часу, у UTC.
  final today = DateTime.utc(now.year, now.month, now.day);
  final (vacancies: registry, :errors) = loadRegistry(
    rawVacancies,
    today: today,
  );

  print('Реєстр вакансій станом на ${today.isoDate}');
  print('Рядків: ${rawVacancies.length}, коректних: ${registry.all.length}');
  print('\nВідхилено:');
  errors.forEach(print);

  final repository = AsyncRepository<Vacancy>();
  final subscription = repository.events
      .where((event) => event is Deleted)
      .listen((event) => print('Перенесено в архів: ${event.item.title}'));
  await registry.all.map(repository.save).wait;

  print('\nНадходять зі сховища:');
  final vacancies = <Vacancy>[];
  await for (final vacancy in repository.watchAll()) {
    print(vacancy.title);
    vacancies.add(vacancy);
  }

  final dart = vacancies.where(requiresTechnology(_technology));
  print('\nВакансії зі стеком $_technology:');
  dart.forEach(print);
  print('Середня зарплата: ${_formatSalary(averageSalary(dart))}');

  if (salaryBounds(vacancies) case (:final min, :final max)) {
    print('Межі зарплат у реєстрі: $min–$max USD');
  }

  print('\nЗа рівнями:');
  for (final (:level, :count, :averageSalary) in summarizeGroups(
    groupByLevel(vacancies),
  )) {
    print(
      '${level.label} (досвід від ${level.minYears} р.): $count, '
      'у середньому ${_formatSalary(averageSalary)}',
    );
  }

  print('\nНайвищі зарплати:');
  print(buildReport(vacancies, today: today));

  print('Рівень ${Level.senior.label} і вище:');
  vacancies
      .where((vacancy) => vacancy.level.isAtLeast(Level.senior))
      .map((vacancy) => vacancy.title)
      .forEach(print);

  print('\nСтан публікацій, спершу нові:');
  for (final vacancy in sortVacancies(
    vacancies,
    compareByDate,
    ascending: false,
  )) {
    final status = vacancy.statusOn(today);
    print(
      '${vacancy.title}: ${status.describe()} — ${recommendAction(status)}',
    );
  }

  print('\nКонтакти компаній:');
  companiesOf(vacancies).all.map((c) => c.contactCard).forEach(print);

  print('');
  final expired = vacancies.where((v) => v.statusOn(today) is Expired);
  await expired.map((vacancy) => repository.delete(vacancy.id)).wait;
  repository.close();
  // Чекає на події, які ще не надійшли.
  await subscription.asFuture<void>();
  await subscription.cancel();
}

String _formatSalary(double? salary) =>
    salary == null ? 'немає даних' : '${salary.toStringAsFixed(0)} USD';
