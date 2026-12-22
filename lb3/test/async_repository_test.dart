import 'dart:async';

import 'package:test/test.dart';
import 'package:vacancy_registry/async_repository.dart';
import 'package:vacancy_registry/vacancy.dart';

const _missingId = 'немає';

void main() {
  const first = Company('Orion', 'hr@orion.example');
  const second = Company('Lviv Games', 'jobs@lviv.example');
  late AsyncRepository<Company> repository;

  setUp(() async {
    repository = AsyncRepository(
      latency: Duration.zero,
      interval: Duration.zero,
    );
    await repository.save(first);
    await repository.save(second);
  });

  group('операції сховища', () {
    test('завантажує збережену сутність', () async {
      expect(await repository.load(first.id), same(first));
      expect(await repository.load(_missingId), isNull);
    });

    test('видаляє сутність і повертає її', () async {
      expect(await repository.delete(first.id), same(first));
      expect(await repository.load(first.id), isNull);
    });

    test('повідомляє про видалення відсутньої сутності', () async {
      await expectLater(
        repository.delete(_missingId),
        throwsA(
          isA<EntityNotFoundException>().having((e) => e.id, 'id', _missingId),
        ),
      );
    });

    test('зберігає результати групи, у якій одна операція невдала', () async {
      await expectLater(
        [first.id, _missingId, second.id].map(repository.delete).wait,
        throwsA(
          isA<ParallelWaitError<List<Company?>, List<AsyncError?>>>()
              .having((e) => e.values, 'values', [first, null, second])
              .having(
                (e) => e.errors[1]?.error,
                'error',
                isA<EntityNotFoundException>(),
              ),
        ),
      );
    });
  });

  group('потік сутностей', () {
    test('видає сутності в порядку збереження', () async {
      await expectLater(
        repository.watchAll(),
        emitsInOrder([first, second, emitsDone]),
      );
    });

    test('не переривається через зміну сховища', () async {
      final seen = <Company>[];
      await for (final company in repository.watchAll()) {
        seen.add(company);
        if (company == first) await repository.delete(second.id);
      }
      expect(seen, [first, second]);
    });
  });

  group('події', () {
    Matcher saved(Company item) =>
        isA<Saved<Company>>().having((event) => event.item, 'item', same(item));

    test('надходять по порядку, навіть якщо сталися до підписки', () async {
      await repository.delete(first.id);
      repository.close();
      await expectLater(
        repository.events,
        emitsInOrder([
          saved(first),
          saved(second),
          isA<Deleted<Company>>(),
          emitsDone,
        ]),
      );
    });

    test('не надходять після скасування підписки', () async {
      final received = <RepositoryEvent<Company>>[];
      final subscription = repository.events.listen(received.add);
      await pumpEventQueue();
      await subscription.cancel();
      await repository.delete(first.id);
      await pumpEventQueue();
      expect(received, [saved(first), saved(second)]);
    });

    test('допускають лише одну підписку', () async {
      final subscription = repository.events.listen((_) {});
      addTearDown(subscription.cancel);
      expect(() => repository.events.listen((_) {}), throwsStateError);
    });
  });
}
