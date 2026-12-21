import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:passenger_app/repositories/wallet_storage_migration.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  Map<String, Object?> legacy() => {
    'balance': 245000.0,
    'autoTopUpEnabled': false,
    'autoTopUpThreshold': 50000.0,
    'transactions': [{
      'id': 't1',
      'label': 'Top up',
      'amount': 200000.0,
      'date': '2026-12-20T10:00:00.000',
      'type': 'topUp',
    }],
  };

  test('writes and verifies v1 while retaining legacy rollback data', () async {
    final prefs = await SharedPreferences.getInstance();
    final original = jsonEncode(legacy());
    await prefs.setString(PassengerWalletStorageMigration.legacyKey, original);
    expect(await PassengerWalletStorageMigration.migrateIfNeeded(), isTrue);
    expect(prefs.getString(PassengerWalletStorageMigration.legacyKey), original);
    expect(prefs.getString(PassengerWalletStorageMigration.completionKey), '1');
    final migrated = jsonDecode(prefs.getString(PassengerWalletStorageMigration.versionedKey)!) as Map;
    expect(migrated['schemaVersion'], 1);
    expect(migrated['balance']['coefficient'], '245000');
  });

  test('is idempotent after completion', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(PassengerWalletStorageMigration.legacyKey, jsonEncode(legacy()));
    expect(await PassengerWalletStorageMigration.migrateIfNeeded(), isTrue);
    final first = prefs.getString(PassengerWalletStorageMigration.versionedKey);
    expect(await PassengerWalletStorageMigration.migrateIfNeeded(), isTrue);
    expect(prefs.getString(PassengerWalletStorageMigration.versionedKey), first);
  });

  test('does not write v1 or marker for invalid legacy data', () async {
    final prefs = await SharedPreferences.getInstance();
    final invalid = legacy()..['balance'] = 245000.25;
    await prefs.setString(PassengerWalletStorageMigration.legacyKey, jsonEncode(invalid));
    expect(PassengerWalletStorageMigration.migrateIfNeeded, throwsFormatException);
    expect(prefs.getString(PassengerWalletStorageMigration.versionedKey), isNull);
    expect(prefs.getString(PassengerWalletStorageMigration.completionKey), isNull);
  });

  test('returns false when no legacy wallet exists', () async {
    expect(await PassengerWalletStorageMigration.migrateIfNeeded(), isFalse);
  });
}
