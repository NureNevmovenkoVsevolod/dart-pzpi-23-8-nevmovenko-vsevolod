/// Текстове подання реєстру вакансій.
library;

import 'package:vacancy_registry/vacancy_analysis.dart';
import 'package:vacancy_registry/vacancy_parsing.dart';

const _defaultTopCount = 5;
const _dateLength = 10;

/// Усі символи імені поштової скриньки, крім першого.
final _hiddenPart = RegExp(r'(?<=^.).+(?=@)');

/// Контакт [contact], у якому ім'я скриньки приховано зірочками.
///
/// Перший символ імені й домен лишаються видимими.
String maskContact(String contact) => contact.replaceAllMapped(
  _hiddenPart,
  (match) => '*' * (match.end - match.start),
);

/// Дата [date] у форматі РРРР-ММ-ДД.
String formatDate(DateTime date) =>
    date.toIso8601String().substring(0, _dateLength);

/// Короткий опис вакансії: посада й компанія.
String formatTitle(Vacancy vacancy) =>
    '${vacancy.position} (${vacancy.company})';

/// Текстовий звіт про перші [topCount] вакансій за зарплатою.
///
/// Якщо [ascending] дорівнює `false`, спершу йдуть найдорожчі. Поля рядка
/// розділяє [separator], вік запису обчислюється станом на [today].
String buildReport(
  List<Vacancy> vacancies, {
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
          formatTitle(vacancy),
          vacancy.level,
          '${vacancy.salaryMin}–${vacancy.salaryMax} USD',
          '${formatDate(vacancy.publishedAt)}, '
              '${ageInDays(vacancy, today: today)} дн.',
          maskContact(vacancy.contact),
        ].join(separator),
      )
      .forEach(buffer.writeln);
  return buffer.toString();
}
