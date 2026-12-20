import 'package:test/test.dart';
import 'package:vacancy_registry/vacancy_analysis.dart';
import 'package:vacancy_registry/vacancy_data.dart';
import 'package:vacancy_registry/vacancy_report.dart';

void main() {
  final today = DateTime.utc(2026, 12, 24);
  final vacancies = loadRegistry(rawVacancies, today: today).vacancies;

  test('приховує ім\'я скриньки, крім першого символу', () {
    expect(maskContact('hr@agrocloud.example'), 'h*@agrocloud.example');
    expect(maskContact('a@b.example'), 'a@b.example');
  });

  test('формує звіт зі значеннями за замовчуванням', () {
    final lines = buildReport(vacancies, today: today).trim().split('\n');
    expect(lines, hasLength(5));
    expect(
      lines.first,
      'Engineering Manager (CyberGuard) | Lead | 6000–8000 USD | '
      '2026-12-08, 16 дн. | h*@cyberguard.example',
    );
  });

  test('ураховує іменовані параметри', () {
    final report = buildReport(
      vacancies,
      today: today,
      topCount: 1,
      ascending: true,
      separator: '; ',
    );
    expect(report, startsWith('Data Analyst (AgroCloud); Junior; '));
    expect(report.trim(), isNot(contains('\n')));
  });
}
