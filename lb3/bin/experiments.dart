import 'dart:async';
import 'dart:isolate';

import 'package:vacancy_registry/async_repository.dart';
import 'package:vacancy_registry/level.dart';
import 'package:vacancy_registry/market_statistics.dart';
import 'package:vacancy_registry/vacancy.dart';
import 'package:vacancy_registry/vacancy_data.dart';

const _latency = Duration(milliseconds: 500);
const _tick = Duration(milliseconds: 10);
const _sampleSize = 3000000;
const _missingId = 'немає';

final List<Vacancy> _vacancies = [
  for (final index in [0, 1, 2]) Vacancy.fromCsv(rawVacancies[index]),
];

int _counter = 0;

Future<void> main() async {
  await _forgottenAwait();
  await _sequentialAndConcurrent();
  await _groupErrors();
  await _uncaughtError();
  await _lazyGenerator();
  await _bufferedEvents();
  await _errorInStream();
  await _subscriptionKinds();
  await _pipeline();
  await _isolates();
  await _isolateMemory();
}

Future<AsyncRepository<Vacancy>> _filledRepository() async {
  final repository = AsyncRepository<Vacancy>(latency: _latency);
  await _vacancies.map(repository.save).wait;
  return repository;
}

Future<void> _forgottenAwait() async {
  print('--- Забутий await');
  final repository = AsyncRepository<Vacancy>();
  final vacancy = _vacancies.first;

  unawaited(repository.save(vacancy).then((_) => print('збережено')));
  final forgotten = repository.load(vacancy.id);
  print(forgotten);
  print('звіт готовий');
  await Future<void>.delayed(defaultLatency * 2);

  await repository.save(vacancy).then((_) => print('збережено'));
  print('з await: ${await repository.load(vacancy.id)}');
  print('звіт готовий');
}

Future<void> _sequentialAndConcurrent() async {
  print('\n--- Послідовно й одночасно');
  final repository = await _filledRepository();
  final watch = Stopwatch()..start();
  for (final vacancy in _vacancies) {
    await repository.load(vacancy.id);
  }
  print('послідовні await: ${watch.elapsedMilliseconds} мс');

  watch.reset();
  await Future.wait(_vacancies.map((v) => repository.load(v.id)));
  print('Future.wait: ${watch.elapsedMilliseconds} мс');
}

Future<void> _groupErrors() async {
  print('\n--- Помилка в групі операцій');
  final ids = [_vacancies.first.id, _missingId, _vacancies.last.id];

  final first = await _filledRepository();
  try {
    await Future.wait(ids.map(first.delete));
  } on EntityNotFoundException catch (error) {
    print('Future.wait: $error');
  }

  final second = await _filledRepository();
  try {
    await ids.map(second.delete).wait;
  } on ParallelWaitError<List<Vacancy?>, List<AsyncError?>> catch (error) {
    print('.wait, результати: ${[for (final v in error.values) v?.title]}');
    print('.wait, помилки: ${[for (final e in error.errors) e?.error]}');
  }
}

Future<void> _uncaughtError() async {
  print('\n--- Неспіймана помилка');
  final repository = AsyncRepository<Vacancy>();
  await runZonedGuarded(() async {
    try {
      unawaited(repository.delete(_missingId));
      print('блок try завершено');
    } on EntityNotFoundException catch (error) {
      print('catch: $error');
    }
    await Future<void>.delayed(defaultLatency * 2);
  }, (error, _) => print('зона: $error'));

  try {
    await repository.delete(_missingId);
  } on EntityNotFoundException catch (error) {
    print('catch після await: $error');
  }
}

Stream<Vacancy> _announcedVacancies() async* {
  print('генератор почав роботу');
  yield* Stream.fromIterable(_vacancies);
}

Future<void> _lazyGenerator() async {
  print('\n--- Лінивий генератор');
  final stream = _announcedVacancies();
  print('потік створено');
  await Future<void>.delayed(_tick);
  print('підписка');
  await for (final vacancy in stream) {
    print(vacancy.title);
  }
}

Future<void> _bufferedEvents() async {
  print('\n--- Події до підписки');
  final repository = await _filledRepository();
  print('операцій: ${_vacancies.length}, підписки ще немає');
  final subscription = repository.events.listen(
    (event) => print(switch (event) {
      Saved(:final item) => 'збережено: ${item.title}',
      Deleted(:final item) => 'видалено: ${item.title}',
    }),
  );
  await repository.delete(_vacancies.first.id);
  await Future<void>.delayed(Duration.zero);
  await subscription.cancel();
  await repository.delete(_vacancies.last.id);
  print('після cancel() подій немає');
  repository.close();
}

Stream<String> _titlesWithError() {
  final controller = StreamController<String>();
  controller
    ..add(_vacancies.first.title)
    ..addError(const EntityNotFoundException(_missingId))
    ..add(_vacancies.last.title);
  unawaited(controller.close());
  return controller.stream;
}

Future<void> _errorInStream() async {
  print('\n--- Помилка в середині потоку');
  try {
    await for (final title in _titlesWithError()) {
      print('await for: $title');
    }
  } on EntityNotFoundException catch (error) {
    print('await for зупинено: $error');
  }

  final done = Completer<void>();
  final subscription = _titlesWithError().listen(
    (title) => print('listen: $title'),
    onError: (Object error) => print('listen, помилка: $error'),
    onDone: done.complete,
    cancelOnError: false,
  );
  await done.future;
  await subscription.cancel();
}

Future<void> _subscriptionKinds() async {
  print('\n--- Одноразова й широкомовна підписка');
  final single = StreamController<String>();
  final first = single.stream.listen(print);
  try {
    single.stream.listen(print);
  } on StateError catch (error) {
    print('друга підписка: $error');
  }
  await first.cancel();
  await single.close();

  final broadcast = StreamController<String>.broadcast()..add('втрачена подія');
  final subscriptions = [
    for (final name in ['А', 'Б'])
      broadcast.stream.listen((title) => print('підписник $name: $title')),
  ];
  broadcast.add(_vacancies.first.title);
  await broadcast.close();
  await subscriptions.map((s) => s.cancel()).wait;
}

Future<void> _pipeline() async {
  print('\n--- Конвеєр над подіями');
  final repository = await _filledRepository();
  await repository.delete(_vacancies.last.id);
  final titles = repository.events
      .where((event) => event is Saved)
      .map((event) => event.item.title)
      .take(2);
  await titles.forEach(print);
  repository.close();
}

Future<void> _isolates() async {
  print('\n--- Ізоляти, $_sampleSize значень на рівень');
  var ticks = 0;
  final timer = Timer.periodic(_tick, (_) => ticks++);
  final watch = Stopwatch()..start();
  for (final level in Level.values) {
    medianSalary(level, count: _sampleSize);
  }
  print('головний ізолят: ${watch.elapsedMilliseconds} мс, таймер: $ticks');

  await Future<void>.delayed(Duration.zero);
  ticks = 0;
  watch.reset();
  for (final level in Level.values) {
    await Isolate.run(() => medianSalary(level, count: _sampleSize));
  }
  print(
    'Isolate.run по черзі: ${watch.elapsedMilliseconds} мс, таймер: $ticks',
  );

  ticks = 0;
  watch.reset();
  final medians = await medianSalaries(count: _sampleSize);
  print('чотири ізоляти: ${watch.elapsedMilliseconds} мс, таймер: $ticks');
  timer.cancel();
  print(medians.map((level, median) => MapEntry(level.label, median)));
}

Future<void> _isolateMemory() async {
  print('\n--- Глобальна змінна в ізоляті');
  final inside = await Isolate.run(() => ++_counter);
  print('в ізоляті: $inside, у головному: $_counter');
}
