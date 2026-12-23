import 'dart:convert';

import 'package:test/test.dart';
import 'package:vacancy_registry/vacancy_registry.dart';

const validLine =
    'Orion;QA;Dart, Selenium;Middle;1500-2500;2026-12-01;qa@orion.example';

void main() {
  final today = DateTime.utc(2026, 12, 24);

  test('розбирає коректний рядок', () {
    final vacancy = Vacancy.fromCsv(validLine);
    expect(vacancy.stack, ['Dart', 'Selenium']);
    expect(vacancy.level, Level.middle);
    expect(vacancy.middleSalary, 2000);
    expect(vacancy.publishedAt, DateTime.utc(2026, 12));
    expect('$vacancy', 'QA (Orion), Middle, 1500–2500 USD, 2026-12-01');
    expect(() => vacancy.stack.add('Go'), throwsUnsupportedError);
  });

  test('називає причину для кожного виду пошкоджень', () {
    Matcher failsWith(String reason) => throwsA(
      isFormatException.having((e) => e.message, 'message', contains(reason)),
    );
    void Function() parse(String from, String to) =>
        () => Vacancy.fromCsv(validLine.replaceFirst(from, to));
    expect(() => Vacancy.fromCsv(''), failsWith('полів 1 замість 7'));
    expect(parse('1500-2500;', ''), failsWith('полів 6 замість 7'));
    expect(parse('1500-2500', 'від 1500'), failsWith('вилка'));
    expect(parse('2500', '9' * 30), failsWith('вилка'));
    expect(parse('Middle', 'Guru'), failsWith('рівень'));
    expect(parse('2026-12-01', '2026-13-01'), failsWith('дата'));
    expect(parse('2026-12-01', '2026-11-31'), failsWith('дата'));
    expect(parse('qa@orion.example', 'qa'), failsWith('контакт'));
  });

  test('перевіряє межі значень', () {
    List<String> problems(String from, String to) =>
        Vacancy.fromCsv(validLine.replaceFirst(from, to))
            .validate(today: today);
    expect(problems('', ''), isEmpty);
    expect(problems('1500', '3000'), [contains('більша за верхню')]);
    expect(problems('2500', '99999'), [contains('поза межами')]);
    expect(problems('2026-12-01', '2027-01-01'), [contains('майбутньому')]);
    expect(problems('Dart, Selenium', ','), [contains('порожній стек')]);
  });

  group('JSON', () {
    test('відновлює ту саму вакансію після серіалізації', () {
      final vacancy = Vacancy.fromCsv(validLine);
      final json = jsonDecode(jsonEncode(vacancy)) as Map<String, Object?>;
      expect(json['id'], 'orion-qa-2026-12-01');
      expect(Vacancy.fromJson(json), vacancy);
    });

    test('відхиляє відсутні поля й хибні типи', () {
      final json = Vacancy.fromCsv(validLine).toJson();
      for (final broken in [
        {...json}..remove('company'),
        {...json, 'salaryMin': '1500'},
        {...json, 'level': 'Guru'},
        {
          ...json,
          'stack': [1],
        },
        {...json, 'publishedAt': '2026-11-31'},
        {...json, 'contact': 'qa'},
      ]) {
        expect(() => Vacancy.fromJson(broken), throwsFormatException);
      }
    });
  });

  test('порівнює вакансії за значенням', () {
    final first = Vacancy.fromCsv(validLine);
    final second = Vacancy.fromCsv(validLine);
    final other = Vacancy.fromCsv(validLine.replaceFirst('Selenium', 'Go'));
    expect(first, second);
    expect({first, second}, hasLength(1));
    expect(first, isNot(other));
  });

  test('приховує контакт вакансії й компанії', () {
    expect(Vacancy.fromCsv(validLine).maskedContact, 'q*@orion.example');
    expect(
      const Company('Orion', 'hr@orion.example').contactCard,
      'Orion: h*@orion.example',
    );
    expect(const Company('A', 'a@b.example').maskedContact, 'a@b.example');
  });
}
