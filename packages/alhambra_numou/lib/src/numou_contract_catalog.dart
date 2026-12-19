/// Build-time contract metadata for generated Numou API adapters.
///
/// This is an Alhambra-side compatibility model, not a Numou wire DTO and
/// does not imply that a server-side contract-discovery endpoint exists.
final class NumouContractVersion implements Comparable<NumouContractVersion> {
  const NumouContractVersion(this.major, this.minor, this.patch)
      : assert(major >= 0),
        assert(minor >= 0),
        assert(patch >= 0);

  final int major;
  final int minor;
  final int patch;

  static final _pattern = RegExp(r'^(0|[1-9][0-9]*)[.](0|[1-9][0-9]*)[.](0|[1-9][0-9]*)$');

  factory NumouContractVersion.parse(String value) {
    final match = _pattern.firstMatch(value.trim());
    if (match == null) {
      throw FormatException('Expected a semantic contract version.', value);
    }
    return NumouContractVersion(
      int.parse(match.group(1)!),
      int.parse(match.group(2)!),
      int.parse(match.group(3)!),
    );
  }

  @override
  int compareTo(NumouContractVersion other) {
    final majorOrder = major.compareTo(other.major);
    if (majorOrder != 0) return majorOrder;
    final minorOrder = minor.compareTo(other.minor);
    if (minorOrder != 0) return minorOrder;
    return patch.compareTo(other.patch);
  }

  @override
  String toString() => '$major.$minor.$patch';

  @override
  bool operator ==(Object other) =>
      other is NumouContractVersion &&
      major == other.major &&
      minor == other.minor &&
      patch == other.patch;

  @override
  int get hashCode => Object.hash(major, minor, patch);
}

/// One generated or hand-maintained capability contract registered by a host.
final class NumouContractDescriptor {
  NumouContractDescriptor({
    required this.contractId,
    required this.capability,
    required this.version,
    required this.source,
  }) {
    if (contractId.trim().isEmpty) {
      throw ArgumentError.value(contractId, 'contractId', 'Must not be empty.');
    }
    if (capability.trim().isEmpty) {
      throw ArgumentError.value(capability, 'capability', 'Must not be empty.');
    }
    if (source.trim().isEmpty) {
      throw ArgumentError.value(source, 'source', 'Must not be empty.');
    }
  }

  /// Stable, namespaced identifier such as `identity.tenant-selection`.
  final String contractId;

  /// Owning Numou capability; contracts remain independently composable.
  final String capability;

  /// Version of the request/response contract, not the REST route prefix.
  final NumouContractVersion version;

  /// Provenance of the schema artifact (repository path, package URI or URL).
  final String source;
}

/// Minimum contract version required by a generated capability adapter.
final class NumouContractRequirement {
  const NumouContractRequirement({
    required this.contractId,
    required this.minimumVersion,
  });

  final String contractId;
  final NumouContractVersion minimumVersion;
}

/// Result of checking a host's generated contract catalog.
final class NumouContractCompatibility {
  const NumouContractCompatibility({
    required this.compatible,
    this.registered,
    this.reason,
  });

  final bool compatible;
  final NumouContractDescriptor? registered;
  final String? reason;
}

/// Host-owned registry of contracts generated from published Numou schemas.
///
/// It intentionally does not fetch schemas or infer versions from API paths.
/// A host should populate it from pinned, reviewed schema artifacts.
final class NumouContractCatalog {
  NumouContractCatalog(Iterable<NumouContractDescriptor> descriptors)
      : _byId = _index(descriptors);

  final Map<String, NumouContractDescriptor> _byId;

  static Map<String, NumouContractDescriptor> _index(
    Iterable<NumouContractDescriptor> descriptors,
  ) {
    final result = <String, NumouContractDescriptor>{};
    for (final descriptor in descriptors) {
      if (result.containsKey(descriptor.contractId)) {
        throw ArgumentError.value(
          descriptor.contractId,
          'descriptors',
          'Duplicate Numou contract identifier.',
        );
      }
      result[descriptor.contractId] = descriptor;
    }
    return Map.unmodifiable(result);
  }

  Iterable<NumouContractDescriptor> get descriptors => _byId.values;

  NumouContractDescriptor? find(String contractId) => _byId[contractId];

  NumouContractCompatibility check(NumouContractRequirement requirement) {
    final descriptor = find(requirement.contractId);
    if (descriptor == null) {
      return const NumouContractCompatibility(
        compatible: false,
        reason: 'Required contract is not registered.',
      );
    }
    if (descriptor.version.major != requirement.minimumVersion.major) {
      return NumouContractCompatibility(
        compatible: false,
        registered: descriptor,
        reason: 'Contract major versions differ.',
      );
    }
    if (descriptor.version.compareTo(requirement.minimumVersion) < 0) {
      return NumouContractCompatibility(
        compatible: false,
        registered: descriptor,
        reason: 'Registered contract is older than the adapter requirement.',
      );
    }
    return NumouContractCompatibility(
      compatible: true,
      registered: descriptor,
    );
  }

  List<NumouContractCompatibility> checkAll(
    Iterable<NumouContractRequirement> requirements,
  ) =>
      List.unmodifiable(requirements.map(check));
}
