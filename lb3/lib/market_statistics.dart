/// Важкі обчислення над згенерованим ринком зарплат.
library;

import 'dart:isolate';
import 'dart:math';

import 'package:vacancy_registry/level.dart';
import 'package:vacancy_registry/vacancy.dart';

/// Медіана [count] згенерованих зарплат рівня [level].
int medianSalary(Level level, {required int count}) {
  final random = Random(level.index);
  final range = maxPlausibleSalary - minPlausibleSalary + 1;
  final salaries = List.generate(
    count,
    (_) => minPlausibleSalary + random.nextInt(range),
  )..sort();
  return salaries[count ~/ 2];
}

/// Медіани всіх рівнів, кожна обчислена в окремому ізоляті.
Future<Map<Level, int>> medianSalaries({required int count}) async {
  final medians = await [
    for (final level in Level.values)
      Isolate.run(() => medianSalary(level, count: count)),
  ].wait;
  return Map.fromIterables(Level.values, medians);
}
