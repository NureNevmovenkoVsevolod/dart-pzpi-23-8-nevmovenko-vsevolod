import 'dart:io';

import 'package:vacancy_registry/vacancy_registry.dart';

Future<void> main(List<String> arguments) async {
  exitCode = await runCli(
    arguments,
    out: stdout,
    err: stderr,
    today: currentDate(),
  );
}
