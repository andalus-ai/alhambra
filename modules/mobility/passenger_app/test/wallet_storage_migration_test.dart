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
  test('copies payment methods into a separate versioned key and retains legacy', () async {
    final prefs = await SharedPreferences.getInstance();
    const legacyKey = PassengerWalletStorageMigration.legacyPaymentMethodsKey;
    const newKey = PassengerWalletStorageMigration.paymentMethodsV1Key;
    const marker = PassengerWalletStorageMigration.paymentMethodsCompletionKey;
    final original = jsonEncode({
      'methods': [
        {'id': 'card', 'label': 'Visa •• 4821', 'subtitle': 'Expires 08/28', 'type': 'card', 'isDefault': true},
        {'id': 'qr', 'label': 'QRIS', 'subtitle': 'Scan to pay', 'type': 'qr'},
      ],
    });
    await prefs.setString(legacyKey, original);
    expect(await PassengerWalletStorageMigration.migratePaymentMethodsIfNeeded(), isTrue);
    expect(prefs.getString(legacyKey), original);
    expect(prefs.getString(marker), '1');
    final migrated = jsonDecode(prefs.getString(newKey)!) as Map;
    expect(migrated['schemaVersion'], 1);
    expect((migrated['methods'] as List), hasLength(2));
  });

  test('rejects malformed payment methods without writing a marker', () async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      PassengerWalletStorageMigration.legacyPaymentMethodsKey,
      jsonEncode({'methods': [{'id': 'bad', 'type': 'unknown'}]}),
    );
    expect(
      PassengerWalletStorageMigration.migratePaymentMethodsIfNeeded,
      throwsFormatException,
    );
    expect(prefs.getString(PassengerWalletStorageMigration.paymentMethodsV1Key), isNull);
    expect(prefs.getString(PassengerWalletStorageMigration.paymentMethodsCompletionKey), isNull);
  });

}
