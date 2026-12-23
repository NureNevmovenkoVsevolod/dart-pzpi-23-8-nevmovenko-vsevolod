/// HTTP-сервіс реєстру вакансій.
library;

import 'dart:convert';

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';
import 'package:vacancy_registry/src/level.dart';
import 'package:vacancy_registry/src/vacancy.dart';
import 'package:vacancy_registry/src/vacancy_analysis.dart';
import 'package:vacancy_registry/src/vacancy_store.dart';

const _created = 201;
const _conflict = 409;
const _headers = {'content-type': 'application/json; charset=utf-8'};

/// Обробник запитів до [store] з журналом у [log].
///
/// Дату для перевірки нових вакансій повертає [today].
Handler buildHandler(
  VacancyStore store, {
  required DateTime Function() today,
  required void Function(String message) log,
}) => const Pipeline()
    .addMiddleware(
      logRequests(logger: (message, isError) => log(message.trimRight())),
    )
    .addHandler(buildRouter(store, today: today).call);

/// Маршрути сервісу: перелік, одна вакансія, створення.
Router buildRouter(VacancyStore store, {required DateTime Function() today}) =>
    Router(notFoundHandler: (_) => _error(404, 'маршрут не знайдено'))
      ..get('/items', (Request request) => _list(store, request))
      ..get('/items/<id>', (Request _, String id) => _findOne(store, id))
      ..post('/items', (Request request) => _create(store, request, today()));

Response _list(VacancyStore store, Request request) {
  final query = request.url.queryParameters;
  final levelName = query['level'];
  final salary = query['minSalary'];
  final level = Level.tryParse(levelName ?? '');
  final minSalary = int.tryParse(salary ?? '');
  if (levelName != null && level == null) {
    return _error(400, 'невідомий рівень "$levelName"');
  }
  if (salary != null && minSalary == null) {
    return _error(400, 'minSalary має бути цілим числом');
  }
  final found = filterVacancies(
    store.all,
    level: level,
    technology: query['technology'],
    minSalary: minSalary,
  );
  return _json(200, [for (final vacancy in found) vacancy.toJson()]);
}

Response _findOne(VacancyStore store, String id) {
  final vacancy = store.findById(Uri.decodeComponent(id));
  return vacancy == null
      ? _error(404, 'вакансію не знайдено')
      : _json(200, vacancy.toJson());
}

Future<Response> _create(
  VacancyStore store,
  Request request,
  DateTime today,
) async {
  final Object? json;
  try {
    json = jsonDecode(await request.readAsString());
  } on FormatException {
    return _error(400, 'тіло не є коректним JSON');
  }
  if (json is! Map<String, Object?>) {
    return _error(400, "очікувався об'єкт JSON");
  }
  final Vacancy vacancy;
  try {
    vacancy = Vacancy.fromJson(json);
  } on FormatException catch (error) {
    return _error(400, error.message);
  }
  final problems = vacancy.validate(today: today);
  if (problems.isNotEmpty) return _error(400, problems.join('; '));
  if (store.findById(vacancy.id) != null) {
    return _error(_conflict, 'така вакансія вже є');
  }
  await store.addAll([vacancy]);
  return _json(_created, vacancy.toJson());
}

Response _json(int status, Object body) =>
    Response(status, body: jsonEncode(body), headers: _headers);

Response _error(int status, String message) =>
    _json(status, {'error': message});
