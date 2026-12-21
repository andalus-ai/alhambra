import 'dart:convert';

import 'package:alhambra_finance_wallet/alhambra_finance_wallet.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Opt-in migration of the Passenger demo wallet. The legacy key is retained
/// as a rollback copy; the new payload is verified before its marker is set.
/// This does not make local preferences an authoritative ledger.
final class PassengerWalletStorageMigration {
  const PassengerWalletStorageMigration._();

  static const legacyKey = 'wallet_state';
  static const versionedKey = 'wallet_state_v1';
  static const completionKey = 'wallet_migration_v1';
  static const legacyPaymentMethodsKey = 'wallet_payment_methods';
  static const paymentMethodsV1Key = 'passenger_payment_methods_v1';
  static const paymentMethodsCompletionKey = 'passenger_payment_methods_migration_v1';

  static Future<bool> migrateIfNeeded() async {
    final preferences = await SharedPreferences.getInstance();
    if (preferences.getString(completionKey) == '1') {
      return preferences.getString(versionedKey) != null;
    }
    final existing = preferences.getString(versionedKey);
    if (existing != null) {
      final decoded = _decodeObject(existing);
      if (decoded['schemaVersion'] != LegacyWalletMigration.schemaVersion) {
        throw const FormatException('Unsupported Passenger wallet schema version.');
      }
      await preferences.setString(completionKey, '1');
      return true;
    }
    final encodedLegacy = preferences.getString(legacyKey);
    if (encodedLegacy == null || encodedLegacy.isEmpty) return false;
    final migrated = LegacyWalletMigration.migrate(_decodeObject(encodedLegacy));
    final encoded = jsonEncode(migrated);
    if (!await preferences.setString(versionedKey, encoded)) {
      throw StateError('Could not persist the versioned Passenger wallet.');
    }
    if (preferences.getString(versionedKey) != encoded) {
      throw StateError('Versioned Passenger wallet read-back verification failed.');
    }
    if (!await preferences.setString(completionKey, '1')) {
      throw StateError('Could not persist Passenger wallet migration marker.');
    }
    return true;
  }

  /// Copies legacy payment methods to their own versioned key.
  /// The old key is retained for rollback and old-app compatibility.
  static Future<bool> migratePaymentMethodsIfNeeded() async {
    final preferences = await SharedPreferences.getInstance();
    if (preferences.getString(paymentMethodsCompletionKey) == '1') {
      return preferences.getString(paymentMethodsV1Key) != null;
    }
    final existing = preferences.getString(paymentMethodsV1Key);
    if (existing != null) {
      final decoded = _decodeObject(existing);
      if (decoded['schemaVersion'] != 1) {
        throw const FormatException('Unsupported payment-method schema version.');
      }
      await preferences.setString(paymentMethodsCompletionKey, '1');
      return true;
    }
    final legacy = preferences.getString(legacyPaymentMethodsKey);
    if (legacy == null || legacy.isEmpty) return false;
    final decoded = _decodeObject(legacy);
    final methods = decoded['methods'];
    if (methods is! List) {
      throw const FormatException('Legacy payment methods must contain a methods list.');
    }
    const supportedTypes = {'cash', 'card', 'bankTransfer', 'qr', 'wallet', 'corporate'};
    final normalized = <Map<String, Object?>>[];
    for (var index = 0; index < methods.length; index++) {
      final raw = methods[index];
      if (raw is! Map) {
        throw FormatException('Payment method $index must be an object.');
      }
      final method = Map<String, Object?>.from(raw);
      final id = method['id'];
      final label = method['label'];
      final subtitle = method['subtitle'];
      final type = method['type'];
      final isDefault = method['isDefault'];
      if (id is! String || id.trim().isEmpty || label is! String ||
          subtitle is! String || type is! String ||
          !supportedTypes.contains(type) ||
          (isDefault != null && isDefault is! bool)) {
        throw FormatException('Payment method $index has invalid fields.');
      }
      normalized.add({
        'id': id,
        'label': label,
        'subtitle': subtitle,
        'type': type,
        'isDefault': isDefault ?? false,
      });
    }
    final encoded = jsonEncode({'schemaVersion': 1, 'methods': normalized});
    if (!await preferences.setString(paymentMethodsV1Key, encoded) ||
        preferences.getString(paymentMethodsV1Key) != encoded) {
      throw StateError('Payment-method migration write verification failed.');
    }
    if (!await preferences.setString(paymentMethodsCompletionKey, '1')) {
      throw StateError('Could not persist payment-method migration marker.');
    }
    return true;
  }

  static Map<String, Object?> _decodeObject(String encoded) {
    final decoded = jsonDecode(encoded);
    if (decoded is! Map) {
      throw const FormatException('Passenger wallet payload must be a JSON object.');
    }
    return Map<String, Object?>.from(decoded);
  }
}
