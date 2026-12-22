import 'package:test/test.dart';
import 'package:vacancy_registry/level.dart';
import 'package:vacancy_registry/market_statistics.dart';

void main() {
  test('ізоляти дають той самий результат, що й головний', () async {
    const count = 1001;
    expect(await medianSalaries(count: count), {
      for (final level in Level.values)
        level: medianSalary(level, count: count),
    });
  });
}
