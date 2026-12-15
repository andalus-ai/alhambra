import 'dart:convert';

import 'package:alhambra_layout_core/layout_core.dart';
import 'package:test/test.dart';

void main() {
  group('CanonicalLayoutCodec', () {
    final document = LayoutDocument(id: 'floor-main', nodes: [
      LayoutNode(
        id: 'node-table-1',
        kind: 'restaurant.table',
        kindVersion: 2,
        domainEntityId: 'table-domain-1',
        name: 'Window table',
        groupId: 'group-a',
        isVisible: false,
        isLocked: true,
        geometry: const LayoutRect(left: 12.5, top: 20, width: 80, height: 60),
        properties: {
          'vendor': {'shape': 'round', 'seats': 4},
        },
      ),
      LayoutNode(
        id: 'node-label',
        kind: 'text.label',
        geometry: const LayoutRect(left: 2, top: 3, width: 100, height: 20),
      ),
    ]);

    test('round-trips all canonical document and node fields', () {
      final encoded = CanonicalLayoutCodec.encode(document);
      expect(encoded['schema'], canonicalLayoutSchema);
      expect(encoded['schemaVersion'], canonicalLayoutSchemaVersion);
      final decoded = CanonicalLayoutCodec.decode(encoded);
      expect(decoded.id, document.id);
      expect(decoded.revision, 0);
      expect(decoded.nodes, document.nodes);
      expect(decoded.nodeById('node-table-1')!.properties, {
        'vendor': {'shape': 'round', 'seats': 4},
      });
    });

    test('string encoding is valid JSON and supports pretty output', () {
      final source = CanonicalLayoutCodec.encodeString(document, pretty: true);
      expect(jsonDecode(source), CanonicalLayoutCodec.encode(document));
      expect(source, contains('\n'));
      expect(
        CanonicalLayoutCodec.decodeString(source).nodes,
        document.nodes,
      );
    });

    test('defaults visibility and locking for early canonical v1 payloads', () {
      final payload = {
        'schema': canonicalLayoutSchema,
        'schemaVersion': 1,
        'document': {
          'id': 'minimal',
          'nodes': [
            {
              'id': 'n1',
              'kind': 'shape.rect',
              'geometry': {'left': 0, 'top': 0, 'width': 10, 'height': 20},
            },
          ],
        },
      };
      final decoded = CanonicalLayoutCodec.decode(payload);
      expect(decoded.nodes.single.isVisible, isTrue);
      expect(decoded.nodes.single.isLocked, isFalse);
    });

    test('rejects unknown schema and unsupported versions', () {
      expect(
        () => CanonicalLayoutCodec.decode({'schema': 'other', 'schemaVersion': 1}),
        throwsFormatException,
      );
      expect(
        () => CanonicalLayoutCodec.decode({
          'schema': canonicalLayoutSchema,
          'schemaVersion': 2,
          'document': {'id': 'x', 'nodes': []},
        }),
        throwsUnsupportedError,
      );
    });

    test('rejects malformed geometry, node fields and duplicate IDs', () {
      final badGeometry = {
        'schema': canonicalLayoutSchema,
        'schemaVersion': 1,
        'document': {
          'id': 'bad',
          'nodes': [
            {
              'id': 'n1',
              'kind': 'shape.rect',
              'geometry': {'left': 0, 'top': 0, 'width': -1, 'height': 2},
            },
          ],
        },
      };
      expect(() => CanonicalLayoutCodec.decode(badGeometry), throwsFormatException);

      final duplicateIds = {
        'schema': canonicalLayoutSchema,
        'schemaVersion': 1,
        'document': {
          'id': 'duplicate',
          'nodes': [
            {
              'id': 'n1',
              'kind': 'shape.rect',
              'geometry': {'left': 0, 'top': 0, 'width': 1, 'height': 1},
            },
            {
              'id': 'n1',
              'kind': 'shape.rect',
              'geometry': {'left': 2, 'top': 2, 'width': 1, 'height': 1},
            },
          ],
        },
      };
      expect(() => CanonicalLayoutCodec.decode(duplicateIds), throwsFormatException);
    });

    test('does not serialize local revision, selection or editor history', () {
      final changed = document.renameNode('node-label', 'Caption');
      final payload = CanonicalLayoutCodec.encode(changed);
      final data = payload['document'] as Map<String, Object?>;
      expect(data.containsKey('revision'), isFalse);
      expect(data.containsKey('selection'), isFalse);
      expect(data.containsKey('history'), isFalse);
    });
  });
}
