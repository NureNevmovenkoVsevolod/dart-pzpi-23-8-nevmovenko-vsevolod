/// Сховище вакансій у файлі JSON.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:vacancy_registry/src/repository.dart';
import 'package:vacancy_registry/src/vacancy.dart';

const _fileName = 'vacancies.json';

/// Вакансії в пам'яті, які зберігаються у файлі JSON.
class VacancyStore {
  VacancyStore._(this._file);

  final File _file;
  final Repository<Vacancy> _items = Repository<Vacancy>();
  Future<void> _lastWrite = Future.value();

  /// Відкриває сховище в каталозі [directory].
  ///
  /// Якщо файлу немає, сховище порожнє. Кидає [FormatException], якщо файл
  /// пошкоджено.
  static Future<VacancyStore> open(String directory) async {
    final store = VacancyStore._(File(p.join(directory, _fileName)));
    if (await store._file.exists()) {
      final json = jsonDecode(await store._file.readAsString());
      if (json is! List<Object?>) {
        throw const FormatException('очікувався масив вакансій');
      }
      for (final item in json) {
        if (item is! Map<String, Object?>) {
          throw const FormatException("очікувався об'єкт вакансії");
        }
        store._items.add(Vacancy.fromJson(item));
      }
    }
    return store;
  }

  /// Усі вакансії в порядку додавання.
  Iterable<Vacancy> get all => _items.all;

  /// Вакансія з ідентифікатором [id] або `null`.
  Vacancy? findById(String id) => _items.findById(id);

  /// Додає [vacancies] і записує сховище у файл.
  ///
  /// Вакансія з наявним ідентифікатором замінює попередню.
  Future<void> addAll(Iterable<Vacancy> vacancies) async {
    vacancies.forEach(_items.add);
    // Записи виконуються по черзі.
    final previous = _lastWrite;
    final done = Completer<void>();
    _lastWrite = done.future;
    await previous;
    try {
      await _write();
    } finally {
      done.complete();
    }
  }

  Future<void> _write() async {
    await _file.parent.create(recursive: true);
    // Перейменування не лишає недописаного файлу.
    final temporary = File('${_file.path}.tmp');
    await temporary.writeAsString(
      const JsonEncoder.withIndent('  ')
          .convert([for (final vacancy in all) vacancy.toJson()]),
    );
    await temporary.rename(_file.path);
  }
}
