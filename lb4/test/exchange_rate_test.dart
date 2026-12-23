import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:test/test.dart';
import 'package:vacancy_registry/vacancy_registry.dart';

void main() {
  Matcher failsWith(String reason) => throwsA(
    isA<ExchangeRateException>().having(
      (e) => e.message,
      'message',
      contains(reason),
    ),
  );

  Future<ExchangeRate> fetch(String body, [int status = 200]) =>
      fetchExchangeRate(
        MockClient((_) async => http.Response.bytes(utf8.encode(body), status)),
      );

  test('перетворює відповідь на модель', () async {
    final rate = await fetch('[{"rate":44.5,"exchangedate":"24.12.2026"}]');
    expect(rate.date, '24.12.2026');
    expect(rate.toUah(1000), closeTo(44500, 1e-6));
  });

  test("розрізняє відсутність з'єднання", () async {
    for (final error in [
      http.ClientException('no route'),
      const SocketException('no route'),
    ]) {
      await expectLater(
        fetchExchangeRate(MockClient((_) => throw error)),
        failsWith("з'єднання"),
      );
    }
  });

  test('перевіряє код відповіді', () async {
    await expectLater(fetch('[]', 503), failsWith('503'));
  });

  test('відхиляє некоректне тіло', () async {
    await expectLater(fetch('<html>'), failsWith('JSON'));
    await expectLater(fetch('[]'), failsWith('структура'));
    await expectLater(fetch('[{"rate":"44"}]'), failsWith('структура'));
  });
}
