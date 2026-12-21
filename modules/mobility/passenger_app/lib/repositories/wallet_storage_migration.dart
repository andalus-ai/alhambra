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

  static Map<String, Object?> _decodeObject(String encoded) {
    final decoded = jsonDecode(encoded);
    if (decoded is! Map) {
      throw const FormatException('Passenger wallet payload must be a JSON object.');
    }
    return Map<String, Object?>.from(decoded);
  }
}
