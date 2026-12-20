/// Текстове подання реєстру вакансій.
library;

import 'package:vacancy_registry/vacancy.dart';
import 'package:vacancy_registry/vacancy_analysis.dart';

const _defaultTopCount = 5;

/// Текстовий звіт про перші [topCount] вакансій за зарплатою.
String buildReport(
  Iterable<Vacancy> vacancies, {
  required DateTime today,
  int topCount = _defaultTopCount,
  bool ascending = false,
  String separator = ' | ',
}) {
  final buffer = StringBuffer();
  sortVacancies(vacancies, compareBySalary, ascending: ascending)
      .take(topCount)
      .map(
        (vacancy) => [
          vacancy,
          '${vacancy.ageInDays(today)} дн.',
          vacancy.maskedContact,
        ].join(separator),
      )
      .forEach(buffer.writeln);
  return buffer.toString();
}
