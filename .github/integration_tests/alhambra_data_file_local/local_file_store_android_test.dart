import 'dart:io';

import 'package:alhambra_data/alhambra_data.dart';
import 'package:alhambra_data_file_local/alhambra_data_file_local.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'stores files under the Android application documents directory',
    (_) async {
      final documentsDirectory = await getApplicationDocumentsDirectory();
      final store = await LocalFileStore.create();
      final bytes = <int>[0, 1, 2, 127, 128, 254, 255];
      final upload = FileUpload(
        name: 'native-round-trip.bin',
        contentType: 'application/octet-stream',
        bytes: bytes,
      );
      FileReference? reference;

      try {
        reference = await store.upload(upload);

        expect(reference.name, upload.name);
        expect(reference.contentType, upload.contentType);
        expect(reference.size, bytes.length);
        expect(reference.id, isNotEmpty);

        final storedFile = File(
          '${documentsDirectory.path}/alhambra_files/'
          '${reference.id}/${reference.name}',
        );
        expect(await storedFile.exists(), isTrue);
        expect(await storedFile.readAsBytes(), bytes);

        final downloaded = await store.download(reference);
        expect(downloaded.bytes, bytes);
        expect(downloaded.reference, reference);
      } finally {
        if (reference != null) {
          await store.delete(reference);
        }
      }

      if (reference != null) {
        final deletedFile = File(
          '${documentsDirectory.path}/alhambra_files/'
          '${reference.id}/${reference.name}',
        );
        expect(await deletedFile.exists(), isFalse);
      }
    },
  );
}
