/// Асинхронне сховище сутностей і події його змін.
library;

import 'dart:async';

import 'package:vacancy_registry/identifiable.dart';
import 'package:vacancy_registry/repository.dart';

/// Типова затримка однієї операції.
const defaultLatency = Duration(milliseconds: 300);

/// Типовий інтервал між сутностями в потоці.
const defaultInterval = Duration(milliseconds: 100);

/// Помилка звернення до сутності, якої немає у сховищі.
class const EntityNotFoundException(
  /// Ідентифікатор, який не знайдено.
  final String id,
) implements Exception {
  /// Створює помилку для ідентифікатора [id].
  this;

  @override
  String toString() => 'сутність "$id" не знайдено';
}

/// Зміна вмісту сховища.
sealed class const RepositoryEvent<T extends Identifiable>(
  /// Сутність, якої стосується зміна.
  final T item,
) {
  /// Створює подію для сутності [item].
  this;
}

/// Сутність збережено.
class const Saved<T extends Identifiable>(super.item)
    extends RepositoryEvent<T> {
  /// Створює подію збереження.
  this;
}

/// Сутність видалено.
class const Deleted<T extends Identifiable>(super.item)
    extends RepositoryEvent<T> {
  /// Створює подію видалення.
  this;
}

/// Сховище, кожна операція якого триває [latency].
class AsyncRepository<T extends Identifiable>({
  /// Затримка однієї операції.
  final Duration latency = defaultLatency,

  /// Інтервал між сутностями у [watchAll].
  final Duration interval = defaultInterval,
}) {
  /// Створює порожнє сховище.
  this;

  final Repository<T> _items = Repository<T>();
  final StreamController<RepositoryEvent<T>> _events = StreamController();

  /// Події змін; потік допускає одну підписку.
  Stream<RepositoryEvent<T>> get events => _events.stream;

  /// Повертає сутність [id] або `null`.
  Future<T?> load(String id) async {
    await Future<void>.delayed(latency);
    return _items.findById(id);
  }

  /// Зберігає [item] і повідомляє про це в [events].
  Future<void> save(T item) async {
    await Future<void>.delayed(latency);
    _items.add(item);
    _events.add(Saved(item));
  }

  /// Видаляє сутність [id] і повертає її.
  ///
  /// Кидає [EntityNotFoundException], якщо сутності немає.
  Future<T> delete(String id) async {
    await Future<void>.delayed(latency);
    final item = _items.remove(id);
    if (item == null) throw EntityNotFoundException(id);
    _events.add(Deleted(item));
    return item;
  }

  /// Видає по одній сутності, наявні на момент підписки.
  Stream<T> watchAll() async* {
    for (final item in _items.all.toList()) {
      await Future<void>.delayed(interval);
      yield item;
    }
  }

  /// Завершує потік [events].
  void close() => unawaited(_events.close());
}
