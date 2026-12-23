import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';
import 'package:vacancy_registry/vacancy_registry.dart';

void main() {
  late Directory directory;
  late StringBuffer out;
  late StringBuffer err;

  Future<int> run(List<String> arguments, {MockClient? client}) => runCli(
    ['--data', directory.path, ...arguments],
    out: out,
    err: err,
    today: DateTime.utc(2026, 12, 24),
    createClient: () =>
        client ?? MockClient((_) => throw http.ClientException('no route')),
  );

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('vacancies');
    out = StringBuffer();
    err = StringBuffer();
    await run(['import', 'data/vacancies.csv']);
  });
  tearDown(() => directory.delete(recursive: true));

  test('import звітує про відхилені рядки в потік помилок', () {
    expect('$out', contains('Імпортовано: 13, відхилено: 5'));
    expect('$err', contains('Рядок 4: полів 6 замість 7'));
  });

  test('list застосовує опції', () async {
    out.clear();
    final code = await run(['list', '-l', 'Senior', '-s', '6000']);
    expect(code, 0);
    expect('$out', contains('DevOps Engineer'));
    expect('$out', contains('Знайдено: 1'));
  });

  test('некоректні аргументи дають код 64', () async {
    for (final arguments in [
      ['unknown'],
      ['import'],
      ['list', '--level', 'Guru'],
      ['list', '--min-salary', 'abc'],
    ]) {
      err.clear();
      expect(await run(arguments), exitUsage);
      expect('$err', isNotEmpty);
    }
  });

  test('help виводить довідку', () async {
    out.clear();
    expect(await run(['--help']), 0);
    expect('$out', contains('Available commands'));
  });

  test('відсутній і пошкоджений файли мають різні коди', () async {
    expect(await run(['import', 'missing.csv']), exitNoInput);
    await File('${directory.path}/vacancies.json').writeAsString('{');
    expect(await run(['list']), exitDataError);
  });

  test('stats додає гривні за курсом', () async {
    final code = await run(
      ['stats', '--uah'],
      client: MockClient(
        (_) async => http.Response('[{"rate":40,"exchangedate":"x"}]', 200),
      ),
    );
    expect(code, 0);
    expect('$out', contains('6625 USD (265000 UAH)'));
  });

  test('stats без мережі показує долари й повертає код 69', () async {
    expect(await run(['stats', '--uah']), exitUnavailable);
    expect('$out', contains('6625 USD\n'));
    expect('$err', contains('курс НБУ недоступний'));
  });
}
