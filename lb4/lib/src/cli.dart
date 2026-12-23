/// Команди консольного застосунку.
library;

import 'dart:io';

import 'package:args/command_runner.dart';
import 'package:http/http.dart' as http;
import 'package:vacancy_registry/src/exchange_rate.dart';
import 'package:vacancy_registry/src/level.dart';
import 'package:vacancy_registry/src/publication_status.dart';
import 'package:vacancy_registry/src/vacancy_analysis.dart';
import 'package:vacancy_registry/src/vacancy_import.dart';
import 'package:vacancy_registry/src/vacancy_store.dart';

/// Каталог даних за замовчуванням.
const defaultDataDirectory = 'data';

/// Код завершення: некоректні аргументи.
const exitUsage = 64;

/// Код завершення: пошкоджені дані.
const exitDataError = 65;

/// Код завершення: файл недоступний.
const exitNoInput = 66;

/// Код завершення: зовнішній сервіс недоступний.
const exitUnavailable = 69;

/// Поточна дата в UTC без часу.
DateTime currentDate() {
  final now = DateTime.now();
  return DateTime.utc(now.year, now.month, now.day);
}

/// Виконує команду з аргументів [arguments] і повертає код завершення.
///
/// Результат виводиться в [out], помилки — в [err]. HTTP-клієнт створює
/// [createClient].
Future<int> runCli(
  List<String> arguments, {
  required StringSink out,
  required StringSink err,
  required DateTime today,
  http.Client Function() createClient = http.Client.new,
}) async {
  final runner = _Runner(out)
    ..addCommand(_ImportCommand(out, err, today))
    ..addCommand(_ListCommand(out, today))
    ..addCommand(_StatsCommand(out, err, createClient));
  try {
    return await runner.run(arguments) ?? 0;
  } on UsageException catch (error) {
    err.writeln(error);
    return exitUsage;
  } on FormatException catch (error) {
    err.writeln('Помилка: файл даних пошкоджено: ${error.message}');
    return exitDataError;
  } on FileSystemException catch (error) {
    err.writeln('Помилка: файл "${error.path}" недоступний');
    return exitNoInput;
  }
}

class _Runner extends CommandRunner<int> {
  _Runner(this._out) : super('vacancy_registry', 'Реєстр вакансій.') {
    argParser.addOption(
      'data',
      abbr: 'd',
      help: 'Каталог із файлом vacancies.json.',
      defaultsTo: defaultDataDirectory,
    );
  }

  final StringSink _out;

  @override
  void printUsage() => _out.writeln(usage);
}

abstract class _RegistryCommand(final StringSink out) extends Command<int> {
  Future<VacancyStore> openStore() =>
      VacancyStore.open(globalResults?.option('data') ?? defaultDataDirectory);

  @override
  void printUsage() => out.writeln(usage);
}

class _ImportCommand(super.out, final StringSink err, final DateTime today)
    extends _RegistryCommand {
  @override
  String get name => 'import';

  @override
  String get description => 'Імпортує вакансії з текстового файлу.';

  @override
  String get invocation => 'vacancy_registry import <файл>';

  @override
  Future<int> run() async {
    final path = switch (argResults?.rest) {
      [final path] => path,
      _ => usageException('Вкажіть один файл.'),
    };
    final store = await openStore();
    final (:vacancies, :errors) = await importVacancies(
      readLines(path),
      today: today,
    );
    await store.addAll(vacancies);
    out.writeln(
      'Імпортовано: ${vacancies.length}, відхилено: ${errors.length}',
    );
    errors.forEach(err.writeln);
    return 0;
  }
}

class _ListCommand extends _RegistryCommand {
  _ListCommand(super.out, this.today) {
    argParser
      ..addOption(
        'level',
        abbr: 'l',
        help: 'Рівень вакансії.',
        allowed: Level.values.map((level) => level.label),
      )
      ..addOption('technology', abbr: 't', help: 'Технологія зі стеку.')
      ..addOption('min-salary', abbr: 's', help: 'Бажана зарплата в USD.')
      ..addOption(
        'sort',
        help: 'Порядок: спершу найдорожчі або найновіші.',
        allowed: ['salary', 'date'],
        defaultsTo: 'date',
      );
  }

  final DateTime today;

  @override
  String get name => 'list';

  @override
  String get description => 'Показує вакансії за умовами.';

  @override
  Future<int> run() async {
    final level = argResults?.option('level');
    final salary = argResults?.option('min-salary');
    final minSalary = int.tryParse(salary ?? '');
    if (salary != null && minSalary == null) {
      usageException('Зарплата має бути цілим числом: "$salary".');
    }
    final store = await openStore();
    final found = filterVacancies(
      store.all,
      level: level == null ? null : Level.tryParse(level),
      technology: argResults?.option('technology'),
      minSalary: minSalary,
    );
    final compare = argResults?.option('sort') == 'salary'
        ? compareBySalary
        : compareByDate;
    for (final vacancy in sortVacancies(found, compare, ascending: false)) {
      final status = vacancy.statusOn(today);
      out
        ..writeln('$vacancy | ${vacancy.maskedContact}')
        ..writeln('  ${status.describe()} — ${recommendAction(status)}');
    }
    out.writeln('Знайдено: ${found.length}');
    return 0;
  }
}

class _StatsCommand extends _RegistryCommand {
  _StatsCommand(super.out, this.err, this.createClient) {
    argParser.addFlag(
      'uah',
      help: 'Додати суми в гривнях за курсом НБУ.',
      negatable: false,
    );
  }

  final StringSink err;
  final http.Client Function() createClient;

  @override
  String get name => 'stats';

  @override
  String get description => 'Показує статистику зарплат за рівнями.';

  @override
  Future<int> run() async {
    final vacancies = (await openStore()).all;
    out.writeln(
      'Вакансій: ${vacancies.length}, '
      'компаній: ${companiesOf(vacancies).all.length}',
    );
    if (salaryBounds(vacancies) case (:final min, :final max)) {
      out.writeln('Межі зарплат: $min–$max USD');
    }

    ExchangeRate? rate;
    var exitCode = 0;
    if (argResults?.flag('uah') ?? false) {
      final client = createClient();
      try {
        rate = await fetchExchangeRate(client);
        out.writeln('Курс НБУ на ${rate.date}: ${rate.rate} UAH/USD');
      } on ExchangeRateException catch (error) {
        err.writeln('Помилка: $error');
        exitCode = exitUnavailable;
      } finally {
        client.close();
      }
    }
    for (final (:level, :count, :averageSalary) in summarizeGroups(
      groupByLevel(vacancies),
    )) {
      final uah = rate == null
          ? ''
          : ' (${rate.toUah(averageSalary).toStringAsFixed(0)} UAH)';
      out.writeln(
        '${level.label}: $count, у середньому '
        '${averageSalary.toStringAsFixed(0)} USD$uah',
      );
    }
    return exitCode;
  }
}
