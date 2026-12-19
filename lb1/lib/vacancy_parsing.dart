/// Розбір і перевірка рядків реєстру вакансій.
library;

/// Вакансія: одиниця предметної області.
typedef Vacancy = ({
  String company,
  String position,
  List<String> stack,
  String level,
  int salaryMin,
  int salaryMax,
  DateTime publishedAt,
  String contact,
});

/// Результат розбору рядка: вакансія або опис помилки.
typedef ParseResult = ({Vacancy? vacancy, String? error});

/// Рівні вакансій від найнижчого до найвищого.
const levels = ['Junior', 'Middle', 'Senior', 'Lead'];

/// Найменша правдоподібна місячна зарплата в USD.
const minPlausibleSalary = 300;

/// Найбільша правдоподібна місячна зарплата в USD.
const maxPlausibleSalary = 20000;

const _fieldSeparator = ';';
const _stackSeparator = ',';
const _fieldCount = 7;

final _salaryPattern = RegExp(r'^(?<min>\d+)-(?<max>\d+)$');
final _datePattern = RegExp(r'^\d{4}-\d{2}-\d{2}$');
final _contactPattern = RegExp(r'^[\w.+-]+@[\w-]+(\.[\w-]+)+$');

/// Розбирає рядок [line] у вакансію.
///
/// Якщо рядок пошкоджено, поле `vacancy` дорівнює `null`, а `error` називає
/// причину.
ParseResult parseLine(String line) {
  final fields = line.split(_fieldSeparator).map((f) => f.trim()).toList();
  if (fields.length != _fieldCount) {
    return _failure('полів ${fields.length} замість $_fieldCount');
  }
  final [company, position, stack, level, salary, date, contact] = fields;

  final range = _parseSalary(salary);
  if (range == null) return _failure('некоректна вилка "$salary"');

  final publishedAt = parseDate(date);
  if (publishedAt == null) return _failure('некоректна дата "$date"');

  if (!_contactPattern.hasMatch(contact)) {
    return _failure('некоректний контакт');
  }
  return (
    vacancy: (
      company: company,
      position: position,
      stack: [
        for (final item in stack.split(_stackSeparator))
          if (item.trim().isNotEmpty) item.trim(),
      ],
      level: level,
      salaryMin: range.min,
      salaryMax: range.max,
      publishedAt: publishedAt,
      contact: contact,
    ),
    error: null,
  );
}

/// Дата з тексту [text] у форматі РРРР-ММ-ДД або `null`, якщо її не існує.
///
/// `DateTime.tryParse` мовчки переносить зайві дні й місяці, тому 31 листопада
/// стало б 1 грудня. Зворотне порівняння з текстом відкидає такі дати.
/// Результат у UTC, щоб доба завжди мала 24 години.
DateTime? parseDate(String text) {
  if (!_datePattern.hasMatch(text)) return null;
  final date = DateTime.tryParse('${text}T00:00:00Z');
  return date != null && date.toIso8601String().startsWith(text) ? date : null;
}

/// Порушення допустимих значень у [vacancy] станом на [today].
///
/// Порожній перелік означає, що запис коректний.
List<String> validateVacancy(Vacancy vacancy, {required DateTime today}) => [
  if (vacancy.company.isEmpty) 'не вказано компанію',
  if (vacancy.position.isEmpty) 'не вказано посаду',
  if (vacancy.stack.isEmpty) 'порожній стек технологій',
  if (!levels.contains(vacancy.level)) 'невідомий рівень "${vacancy.level}"',
  if (vacancy.salaryMin > vacancy.salaryMax)
    'нижня межа вилки ${vacancy.salaryMin} більша за верхню '
        '${vacancy.salaryMax}',
  if (vacancy.salaryMin < minPlausibleSalary ||
      vacancy.salaryMax > maxPlausibleSalary)
    'зарплата поза межами $minPlausibleSalary–$maxPlausibleSalary',
  if (vacancy.publishedAt.isAfter(today)) 'дата публікації в майбутньому',
];

({int min, int max})? _parseSalary(String text) {
  final match = _salaryPattern.firstMatch(text);
  if (match == null) return null;
  final min = int.tryParse(match.namedGroup('min') ?? '');
  final max = int.tryParse(match.namedGroup('max') ?? '');
  return min == null || max == null ? null : (min: min, max: max);
}

ParseResult _failure(String error) => (vacancy: null, error: error);
