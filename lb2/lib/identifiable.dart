/// Базовий тип сутностей і домішка для сутностей із контактом.
library;

/// Сутність із власним ідентифікатором.
abstract class Identifiable {
  /// Дозволяє підкласам мати константний конструктор.
  const Identifiable();

  /// Унікальний ідентифікатор.
  String get id;
}

/// Усі символи імені поштової скриньки, крім першого.
final _hiddenPart = RegExp(r'(?<=^.).+(?=@)');

/// Контактні дані сутності.
mixin Contactable on Identifiable {
  /// Адреса електронної пошти.
  String get contact;

  /// Адреса з прихованим іменем скриньки, крім першого символу.
  String get maskedContact => contact.replaceAllMapped(
    _hiddenPart,
    (match) => '*' * (match.end - match.start),
  );

  /// Ідентифікатор сутності разом із прихованою адресою.
  String get contactCard => '$id: $maskedContact';
}
