import 'dart:io';

import 'package:shelf/shelf_io.dart' as io;
import 'package:vacancy_registry/vacancy_registry.dart';

const _defaultPort = 8080;

Future<void> main(List<String> arguments) async {
  final port = int.tryParse(Platform.environment['PORT'] ?? '');
  final store = await VacancyStore.open(
    arguments.firstOrNull ?? defaultDataDirectory,
  );
  final server = await io.serve(
    buildHandler(store, today: currentDate, log: print),
    InternetAddress.loopbackIPv4,
    port ?? _defaultPort,
  );
  print('Сервіс: http://localhost:${server.port}/items');
}
