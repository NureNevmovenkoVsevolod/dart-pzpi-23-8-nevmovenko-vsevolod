/// Імпорт вакансій із текстового файлу.
library;

import 'dart:convert';
import 'dart:io';

import 'package:vacancy_registry/src/vacancy.dart';

/// Прийняті вакансії та описи відхилених рядків.
typedef ImportResult = ({List<Vacancy> vacancies, List<String> errors});

/// Читає файл [path] рядок за рядком, не завантажуючи його цілком.
Stream<String> readLines(String path) =>
    File(path)
        .openRead()
        .transform(utf8.decoder)
        .transform(const LineSplitter());

/// Розбирає й перевіряє рядки [lines] станом на [today].
Future<ImportResult> importVacancies(
  Stream<String> lines, {
  required DateTime today,
}) async {
  final vacancies = <Vacancy>[];
  final errors = <String>[];
  var number = 0;
  await for (final line in lines) {
    number++;
    try {
      final vacancy = Vacancy.fromCsv(line);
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
