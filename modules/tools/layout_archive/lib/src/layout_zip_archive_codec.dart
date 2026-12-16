import 'dart:convert';
import 'dart:typed_data';

import 'package:alhambra_layout_core/layout_core.dart';
import 'package:archive/archive.dart';

/// ZIP entry containing the M20 portable package JSON index.
const layoutPackageIndexEntry = 'layout/package.json';

/// Resource limits applied by the in-memory ZIP adapter.
final class LayoutArchiveLimits {
  const LayoutArchiveLimits({
    this.maxArchiveBytes = 64 * 1024 * 1024,
    this.maxIndexBytes = 4 * 1024 * 1024,
    this.maxAssetBytes = 32 * 1024 * 1024,
    this.maxTotalExpandedBytes = 128 * 1024 * 1024,
    this.maxAssetCount = 512,
    this.maxEntryCount = 513,
  });

  final int maxArchiveBytes;
  final int maxIndexBytes;
  final int maxAssetBytes;
  final int maxTotalExpandedBytes;
  final int maxAssetCount;
  final int maxEntryCount;

  void validate() {
    if (maxArchiveBytes <= 0 ||
        maxIndexBytes <= 0 ||
        maxAssetBytes <= 0 ||
        maxTotalExpandedBytes <= 0 ||
        maxAssetCount <= 0 ||
        maxEntryCount <= 0) {
      throw ArgumentError('All archive limits must be positive.');
    }
  }
}

/// A preview produced by decoding and validating an archive.
///
/// This is an in-memory staging result only. It does not write files, persist
/// documents, reserve IDs or activate the imported layout.
final class LayoutArchiveImportPreview {
  const LayoutArchiveImportPreview({
    required this.package,
    required this.archiveByteLength,
    required this.expandedByteLength,
    required this.assetCount,
  });

  final LayoutPortablePackage package;
  final int archiveByteLength;
  final int expandedByteLength;
  final int assetCount;
}

/// ZIP serialization for the M20 portable layout package.
///
/// The ZIP contains one JSON index and one binary entry per stable asset ID.
/// Asset IDs are UTF-8/base64url encoded before being used in entry names, so
/// IDs can never introduce path separators or traversal segments.
final class LayoutZipArchiveCodec {
  LayoutZipArchiveCodec({this.limits = const LayoutArchiveLimits()}) {
    limits.validate();
  }

  final LayoutArchiveLimits limits;

  /// Encodes a portable package as a ZIP byte array.
  ///
  /// The caller supplies SHA-256 so export applies the same integrity contract
  /// as import without introducing a crypto dependency into either core model.
  Uint8List encode(
    LayoutPortablePackage package, {
    required LayoutSha256Digest sha256,
  }) {
    package.validateIntegrity(sha256: sha256);
    final assets = package.assetBytes;
    if (assets.length > limits.maxAssetCount) {
      throw ArgumentError('Package exceeds the configured asset count limit.');
    }

    final indexBytes = utf8.encode(package.encodeIndex());
    if (indexBytes.length > limits.maxIndexBytes) {
      throw ArgumentError('Package index exceeds the configured size limit.');
    }

    final archive = Archive()
      ..addFile(ArchiveFile(layoutPackageIndexEntry, indexBytes.length, indexBytes));

    var expandedBytes = indexBytes.length;
    for (final entry in assets.entries) {
      final bytes = entry.value;
      if (bytes.length > limits.maxAssetBytes) {
        throw ArgumentError('Asset ${entry.key} exceeds the configured size limit.');
      }
      expandedBytes += bytes.length;
      if (expandedBytes > limits.maxTotalExpandedBytes) {
        throw ArgumentError('Package exceeds the configured expanded size limit.');
      }
      archive.addFile(ArchiveFile(_assetEntryName(entry.key), bytes.length, bytes));
    }

    final encoded = ZipEncoder().encodeBytes(
      archive,
      modified: DateTime.utc(1980, 1, 1),
    );
    if (encoded.length > limits.maxArchiveBytes) {
      throw ArgumentError('Encoded archive exceeds the configured size limit.');
    }
    return encoded;
  }

  /// Decodes a ZIP into a validated import preview.
  ///
  /// No archive entry is extracted to a filesystem path. Only the exact
  /// package index and asset entry names are accepted. ZIP CRC verification,
  /// package structure, byte lengths and declared SHA-256 values are checked.
  LayoutArchiveImportPreview decode(
    List<int> archiveBytes, {
    required LayoutSha256Digest sha256,
  }) {
    if (archiveBytes.length > limits.maxArchiveBytes) {
      throw FormatException('Archive exceeds the configured compressed size limit.');
    }

    final archive = ZipDecoder().decodeBytes(
      archiveBytes,
      verify: true,
      throwOnError: true,
    );
    if (archive.length > limits.maxEntryCount) {
      throw FormatException('Archive contains too many entries.');
    }

    final files = <String, ArchiveFile>{};
    for (final file in archive) {
      if (!file.isFile) {
        throw const FormatException('Directory and non-file ZIP entries are not allowed.');
      }
      if (files.containsKey(file.name)) {
        throw FormatException('Duplicate ZIP entry: ${file.name}');
      }
      files[file.name] = file;
    }

    final indexFile = files.remove(layoutPackageIndexEntry);
    if (indexFile == null) {
      throw const FormatException('ZIP is missing the layout package index.');
    }
    if (indexFile.size > limits.maxIndexBytes) {
      throw const FormatException('Package index exceeds the configured size limit.');
    }
    var expandedBytes = indexFile.size;
    if (expandedBytes > limits.maxTotalExpandedBytes) {
      throw const FormatException('Archive exceeds the configured expanded size limit.');
    }
    final indexBytes = _fileBytes(indexFile);
    if (indexBytes.length != indexFile.size) {
      throw const FormatException('Package index ZIP entry size mismatch.');
    }
    final indexSource = utf8.decode(indexBytes, allowMalformed: false);
    final decodedIndex = jsonDecode(indexSource);
    if (decodedIndex is! Map) {
      throw const FormatException('Package index must be a JSON object.');
    }
    final rawManifest = decodedIndex['assetManifest'];
    if (rawManifest is! Map) {
      throw const FormatException('Package index is missing its asset manifest.');
    }
    final manifest = LayoutAssetManifest.fromJson(
      Map<String, Object?>.from(rawManifest),
    );
    if (manifest.assets.length > limits.maxAssetCount) {
      throw const FormatException('Package exceeds the configured asset count limit.');
    }

    final assetBytes = <String, List<int>>{};
    var expandedBytes = indexBytes.length;
    for (final asset in manifest.assets) {
      final name = _assetEntryName(asset.id);
      final file = files.remove(name);
      if (file == null) {
        throw FormatException('ZIP is missing binary asset entry for ${asset.id}.');
      }
      if (file.size > limits.maxAssetBytes) {
        throw FormatException('Asset ${asset.id} exceeds the configured size limit.');
      }
      expandedBytes += file.size;
      if (expandedBytes > limits.maxTotalExpandedBytes) {
        throw const FormatException('Archive exceeds the configured expanded size limit.');
      }
      final bytes = _fileBytes(file);
      if (bytes.length != file.size) {
        throw FormatException('ZIP entry size mismatch for asset ${asset.id}.');
      }
      expandedBytes += bytes.length;
      if (expandedBytes > limits.maxTotalExpandedBytes) {
        throw const FormatException('Archive exceeds the configured expanded size limit.');
      }
      assetBytes[asset.id] = bytes;
    }

    if (files.isNotEmpty) {
      throw FormatException('Archive contains unexpected entries: ${files.keys.join(', ')}');
    }

    final package = LayoutPortablePackage.fromIndexJson(
      indexSource,
      assetBytes: assetBytes,
    );
    package.validateIntegrity(sha256: sha256);

    return LayoutArchiveImportPreview(
      package: package,
      archiveByteLength: archiveBytes.length,
      expandedByteLength: expandedBytes,
      assetCount: assetBytes.length,
    );
  }
}

String _assetEntryName(String assetId) {
  final encoded = base64Url.encode(utf8.encode(assetId)).replaceAll('=', '');
  return 'layout/assets/$encoded.bin';
}

List<int> _fileBytes(ArchiveFile file) {
  final content = file.content;
  if (content is! List<int>) {
    throw FormatException('ZIP entry ${file.name} has an unsupported content representation.');
  }
  return List<int>.unmodifiable(content);
}
