import 'package:test/test.dart';
import 'package:vacancy_registry/vacancy_data.dart';
import 'package:vacancy_registry/vacancy_parsing.dart';

const validLine =
    'Orion;QA;Dart, Selenium;Middle;1500-2500;2026-12-01;qa@orion.example';

void main() {
  final today = DateTime.utc(2026, 12, 24);

  test('розбирає коректний рядок', () {
    final vacancy = parseLine(validLine).vacancy;
    expect(vacancy?.stack, ['Dart', 'Selenium']);
    expect((vacancy?.salaryMin, vacancy?.salaryMax), (1500, 2500));
    expect(vacancy?.publishedAt, DateTime.utc(2026, 12));
  });

  test('повертає причину для кожного виду пошкоджень', () {
    String? errorOf(String from, String to) =>
        parseLine(validLine.replaceFirst(from, to)).error;
    expect(parseLine('').error, 'полів 1 замість 7');
    expect(errorOf('1500-2500;', ''), 'полів 6 замість 7');
    expect(errorOf('1500-2500', 'від 1500'), contains('вилка'));
    expect(errorOf('2500', '9' * 30), contains('вилка'));
    expect(errorOf('2026-12-01', '2026-13-01'), contains('дата'));
    expect(errorOf('2026-12-01', '2026-11-31'), contains('дата'));
    expect(errorOf('qa@orion.example', 'qa'), contains('контакт'));
  });

  test('у вхідних даних пошкоджено рядки 4, 9, 13 і 17', () {
    final broken = rawVacancies.indexed
        .where((entry) => parseLine(entry.$2).vacancy == null)
        .map((entry) => entry.$1 + 1);
    expect(broken, [4, 9, 13, 17]);
  });

  test('перевіряє межі значень', () {
    List<String>? problems(String from, String to) {
      final vacancy = parseLine(validLine.replaceFirst(from, to)).vacancy;
      return vacancy == null ? null : validateVacancy(vacancy, today: today);
    }

    expect(problems('', ''), isEmpty);
    expect(problems('1500', '3000'), [contains('більша за верхню')]);
    expect(problems('2500', '99999'), [contains('поза межами')]);
    expect(problems('Middle', 'Guru'), [contains('невідомий рівень')]);
    expect(problems('2026-12-01', '2027-01-01'), [contains('майбутньому')]);
    expect(problems('Dart, Selenium', ','), [contains('порожній стек')]);
  });
}
