/// Курс долара від Національного банку України.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Адреса відкритого API НБУ з курсом долара.
final Uri exchangeRateUri = Uri.https(
  'bank.gov.ua',
  '/NBUStatService/v1/statdirectory/exchange',
  {'valcode': 'USD', 'json': ''},
);

const _timeout = Duration(seconds: 10);

/// Помилка отримання курсу.
class const ExchangeRateException(
  /// Причина помилки.
  final String message,
) implements Exception {
  /// Створює помилку з причиною [message].
  this;

  @override
  String toString() => 'курс НБУ недоступний: $message';
}

/// Офіційний курс гривні до долара.
class const ExchangeRate(
  /// Кількість гривень за один долар.
  final double rate,

  /// Дата курсу у форматі ДД.ММ.РРРР.
  final String date,
) {
  /// Створює курс [rate] на дату [date].
  this;

  /// Відновлює курс з об'єкта [json].
  factory ExchangeRate.fromJson(Map<String, Object?> json) => ExchangeRate(
    (json['rate'] as num).toDouble(),
    json['exchangedate'] as String,
  );

  /// Сума [usd] у гривнях.
  double toUah(double usd) => usd * rate;
}

/// Отримує поточний курс через [client].
///
/// Кидає [ExchangeRateException], якщо немає з'єднання, код відповіді не 2xx
/// або тіло відповіді некоректне.
Future<ExchangeRate> fetchExchangeRate(http.Client client) async {
  final http.Response response;
  try {
    response = await client.get(exchangeRateUri).timeout(_timeout);
  } on http.ClientException catch (error) {
    throw ExchangeRateException("немає з'єднання (${error.message})");
  } on IOException {
    throw const ExchangeRateException("немає з'єднання");
  } on TimeoutException {
    throw const ExchangeRateException('час очікування вичерпано');
  }
  if (response.statusCode < 200 || response.statusCode >= 300) {
    throw ExchangeRateException('код відповіді ${response.statusCode}');
  }
  try {
    final json = jsonDecode(utf8.decode(response.bodyBytes));
    return ExchangeRate.fromJson(
      (json as List<Object?>).firstOrNull as Map<String, Object?>,
    );
  } on FormatException {
    throw const ExchangeRateException('відповідь не є коректним JSON');
  } on TypeError {
    throw const ExchangeRateException('неочікувана структура відповіді');
  }
}
