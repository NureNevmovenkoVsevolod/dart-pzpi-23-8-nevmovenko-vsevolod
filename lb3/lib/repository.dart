/// Узагальнене сховище сутностей.
library;

import 'package:vacancy_registry/identifiable.dart';

/// Сховище сутностей за їхнім ідентифікатором.
class Repository<T extends Identifiable> {
  final Map<String, T> _items = {};

  /// Усі сутності в порядку додавання.
  Iterable<T> get all => _items.values;

  /// Додає [item] або замінює сутність із таким самим ідентифікатором.
  void add(T item) => _items[item.id] = item;

  /// Сутність з ідентифікатором [id] або `null`.
  T? findById(String id) => _items[id];

  /// Вилучає сутність [id] і повертає її або `null`.
  T? remove(String id) => _items.remove(id);

  /// Сутності, які задовольняють умову [test].
  Iterable<T> where(bool Function(T item) test) => all.where(test);
}
