import 'package:alhambra_commerce_pos_crypto/alhambra_commerce_pos_crypto.dart';
import 'package:test/test.dart';

void main() {
  group('POSOutboxKeyReference', () {
    test('requires an opaque non-empty ID and positive version', () {
      expect(
        () => POSOutboxKeyReference(id: ' ', version: 1),
        throwsArgumentError,
      );
      expect(
        () => POSOutboxKeyReference(id: 'store-key', version: 0),
        throwsArgumentError,
      );
    });

    test('compares by stable ID and version', () {
      expect(
        POSOutboxKeyReference(id: 'key-1', version: 2),
        POSOutboxKeyReference(id: 'key-1', version: 2),
      );
      expect(
        POSOutboxKeyReference(id: 'key-1', version: 2),
        isNot(POSOutboxKeyReference(id: 'key-1', version: 3)),
      );
    });
  });

  group('POSOutboxCryptoCapabilities', () {
    test('accepts only the reviewed AES-256-GCM profile', () {
      final capabilities = POSOutboxCryptoCapabilities(
        platform: 'android',
        algorithm: kPOSOutboxAes256Gcm,
      );

      expect(capabilities.keyBits, 256);
      expect(capabilities.nonceBytes, 12);
      expect(capabilities.tagBytes, 16);
      expect(
        () => POSOutboxCryptoCapabilities(
          platform: 'android',
          algorithm: 'AES-CBC',
        ),
        throwsArgumentError,
      );
      expect(
        () => POSOutboxCryptoCapabilities(
          platform: 'android',
          algorithm: kPOSOutboxAes256Gcm,
          nonceBytes: 16,
        ),
        throwsArgumentError,
      );
    });
  });

  group('POSOutboxEncryptedPayload', () {
    test('copies input and returned byte arrays defensively', () {
      final nonce = List<int>.filled(12, 1);
      final ciphertext = <int>[2, 3, 4];
      final tag = List<int>.filled(16, 5);
      final payload = POSOutboxEncryptedPayload(
        nonce: nonce,
        ciphertext: ciphertext,
        tag: tag,
      );

      nonce[0] = 9;
      ciphertext[0] = 9;
      tag[0] = 9;
      expect(payload.nonce.first, 1);
      expect(payload.ciphertext.first, 2);
      expect(payload.tag.first, 5);

      final exposed = payload.ciphertext;
      exposed[0] = 8;
      expect(payload.ciphertext.first, 2);
    });

    test('rejects invalid nonce, tag and byte values', () {
      expect(
        () => POSOutboxEncryptedPayload(
          nonce: List<int>.filled(11, 0),
          ciphertext: const [],
          tag: List<int>.filled(16, 0),
        ),
        throwsArgumentError,
      );
      expect(
        () => POSOutboxEncryptedPayload(
          nonce: List<int>.filled(12, 0),
          ciphertext: const [],
          tag: List<int>.filled(15, 0),
        ),
        throwsArgumentError,
      );
      expect(
        () => POSOutboxEncryptedPayload(
          nonce: List<int>.filled(12, 0),
          ciphertext: const [256],
          tag: List<int>.filled(16, 0),
        ),
        throwsArgumentError,
      );
    });
  });

  test('crypto failures expose only stable sanitized codes', () {
    const error = POSOutboxCryptoException(
      POSOutboxCryptoErrorCode.authenticationFailed,
    );

    expect(error.code, POSOutboxCryptoErrorCode.authenticationFailed);
    expect(error.toString(), contains('authenticationFailed'));
    expect(error.toString(), isNot(contains('plaintext')));
  });
}
