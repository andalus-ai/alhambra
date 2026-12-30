import 'package:alhambra_commerce_pos_storage/alhambra_commerce_pos_storage.dart';
import 'package:test/test.dart';

void main() {
  test('absent is distinct from an existing empty snapshot', () {
    const absent = POSOrderSaveOutboxSnapshotAbsent();
    final present = POSOrderSaveOutboxSnapshotPresent(const {});

    expect(absent, isA<POSOrderSaveOutboxSnapshotReadResult>());
    expect(present, isA<POSOrderSaveOutboxSnapshotReadResult>());
    expect(present.snapshot, isEmpty);
  });

  test('present snapshot is immutable', () {
    final source = <String, Object?>{'schemaVersion': 1};
    final result = POSOrderSaveOutboxSnapshotPresent(source);
    source['schemaVersion'] = 2;

    expect(result.snapshot['schemaVersion'], 1);
    expect(
      () => result.snapshot['schemaVersion'] = 3,
      throwsUnsupportedError,
    );
  });

  test('unknown is an explicit inconclusive result', () {
    const unknown = POSOrderSaveOutboxSnapshotUnknown();
    expect(unknown, isA<POSOrderSaveOutboxSnapshotReadResult>());
    expect(unknown, isNot(isA<POSOrderSaveOutboxSnapshotAbsent>()));
  });
}
