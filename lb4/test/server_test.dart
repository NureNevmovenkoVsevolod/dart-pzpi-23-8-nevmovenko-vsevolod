import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:test/test.dart';
import 'package:vacancy_registry/vacancy_registry.dart';

void main() {
  final today = DateTime.utc(2026, 12, 24);
  final body = {
    'company': 'Їжак',
    'position': 'Dart Developer',
    'stack': ['Dart'],
    'level': 'Middle',
    'salaryMin': 2000,
    'salaryMax': 3000,
    'publishedAt': '2026-12-20',
    'contact': 'hr@yizhak.example',
  };
  late Directory directory;
  late Handler handler;
  late List<String> log;

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('vacancies');
    final store = await VacancyStore.open(directory.path);
    final imported = await importVacancies(
      readLines('data/vacancies.csv'),
      today: today,
    );
    await store.addAll(imported.vacancies);
    log = [];
    handler = buildHandler(store, today: () => today, log: log.add);
  });
  tearDown(() => directory.delete(recursive: true));

  Future<List<Object?>> send(String method, String path, [Object? body]) async {
    final response = await handler(
      Request(
        method,
        Uri.parse('http://localhost/$path'),
        body: body is String || body == null ? body : jsonEncode(body),
      ),
    );
    expect(response.headers['content-type'], 'application/json; charset=utf-8');
    return [response.statusCode, jsonDecode(await response.readAsString())];
  }

  test('GET /items фільтрує за параметрами', () async {
    expect(await send('GET', 'items'), [200, hasLength(13)]);
    expect(
      await send('GET', 'items?level=Senior&technology=dart&minSalary=5000'),
      [
        200,
        [containsPair('company', 'FinTrack')],
      ],
    );
  });

  test('GET /items повертає 400 на хибні параметри', () async {
    expect((await send('GET', 'items?level=Guru')).first, 400);
    expect((await send('GET', 'items?minSalary=abc')).first, 400);
  });

  test('GET /items/<id> повертає вакансію або 404', () async {
    final found = await send(
      'GET',
      'items/fintrack-backend-developer-2026-12-21',
    );
    expect(found, [200, containsPair('salaryMax', 5000)]);
    expect((await send('GET', 'items/none')).first, 404);
    expect((await send('GET', 'unknown')).first, 404);
  });

  test('POST /items створює вакансію та зберігає її у файл', () async {
    final created = await send('POST', 'items', body);
    expect(created, [201, containsPair('company', 'Їжак')]);
    final id = 'їжак-dart-developer-2026-12-20';
    expect((await send('GET', 'items/${Uri.encodeComponent(id)}')).first, 200);
    final reopened = await VacancyStore.open(directory.path);
    expect(reopened.findById(id), isNotNull);
    expect((await send('POST', 'items', body)).first, 409);
  });

  test('POST /items повертає 400 на некоректне тіло', () async {
    for (final broken in [
      '',
      '{',
      '[]',
      {...body}..remove('level'),
      {...body, 'salaryMin': 9000},
      {...body, 'publishedAt': '2027-01-01'},
    ]) {
      expect(await send('POST', 'items', broken), [
        400,
        containsPair('error', isNotEmpty),
      ]);
    }
    expect(await send('GET', 'items'), [200, hasLength(13)]);
  });

  test('журнал містить метод, код і шлях', () async {
    await send('GET', 'items/none');
    expect(log.single, allOf(contains('GET'), contains('404')));
  });
}
