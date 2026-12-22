import 'package:test/test.dart';
import 'package:vacancy_registry/publication_status.dart';

void main() {
  test('визначає стан на межах строків', () {
    expect(PublicationStatus.fromAge(14), isA<Fresh>());
    expect(PublicationStatus.fromAge(15), isA<Active>());
    expect(PublicationStatus.fromAge(60), isA<Active>());
    expect(PublicationStatus.fromAge(61), isA<Expired>());
  });

  test('описує кожен стан', () {
    expect(const Fresh(3).describe(), 'нова, 3 дн.');
    expect(const Active(22).describe(), 'актуальна, лишилося 38 дн.');
    expect(const Expired(71).describe(), 'застаріла на 11 дн.');
  });

  test('радить дію з урахуванням решти днів', () {
    expect(recommendAction(const Fresh(0)), 'показувати першою');
    expect(recommendAction(const Active(52)), 'лишити в реєстрі');
    expect(recommendAction(const Active(53)), 'нагадати про оновлення');
    expect(recommendAction(const Expired(61)), 'перенести в архів');
  });
}
