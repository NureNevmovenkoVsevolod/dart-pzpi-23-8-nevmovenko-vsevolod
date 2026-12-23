import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:test/test.dart';
import 'package:vacancy_registry/vacancy_registry.dart';

void main() {
  late Directory directory;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('vacancies');
  });
  tearDown(() => directory.delete(recursive: true));

  Vacancy vacancy(String company) => Vacancy.fromCsv(
    '$company;QA;Dart;Middle;1500-2500;2026-12-01;qa@orion.example',
  );

  test('без файлу сховище порожнє', () async {
    final store = await VacancyStore.open(directory.path);
    expect(store.all, isEmpty);
  });

  test('дані доступні після повторного відкриття', () async {
    final store = await VacancyStore.open(directory.path);
    await store.addAll([vacancy('Їжак')]);
    final reopened = await VacancyStore.open(directory.path);
    expect(reopened.all, [vacancy('Їжак')]);
    expect(reopened.findById('їжак-qa-2026-12-01'), isNotNull);
    expect(reopened.findById('немає'), isNull);
  });

  test('одночасні записи не губляться', () async {
    final store = await VacancyStore.open(directory.path);
    await [
      for (var i = 0; i < 20; i++) store.addAll([vacancy('Компанія $i')]),
    ].wait;
    final reopened = await VacancyStore.open(directory.path);
    expect(reopened.all, hasLength(20));
  });

  test('повідомляє про пошкоджений файл', () async {
    final file = File(p.join(directory.path, 'vacancies.json'));
    for (final content in ['[{', '{}', '[1]', '[{"company": "Orion"}]']) {
      await file.writeAsString(content);
      await expectLater(
        VacancyStore.open(directory.path),
        throwsFormatException,
      );
    }
  });
}
