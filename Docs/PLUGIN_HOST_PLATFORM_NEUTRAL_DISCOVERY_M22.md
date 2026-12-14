# Platform-neutral compiled plugin discovery M22

## Problem

The starter host is built from trusted, compiled plugin implementations, but it
was constructing `DiscoveredPlugin` values with `Directory('.')`. The runtime's
public discovery model therefore exposed `dart:io` even when no filesystem
discovery was needed.

## Changes

- Extract `DiscoveredPlugin` into a platform-neutral model with an opaque
  `directoryPath` string.
- Keep dependency ordering and startup planning independent of filesystem APIs.
- Move actual filesystem scanning into
  `plugin_loader_platform_io.dart`.
- Select a no-filesystem implementation on platforms without `dart:io`.
  Its scan operation returns an empty list; it does not pretend browser
  sandboxes can enumerate host plugin directories.
- Migrate the starter and runtime/host tests to construct compiled plugin
  descriptors without importing `dart:io`.

## Host contract

A compiled-plugin host supplies manifests and compiled plugin instances
explicitly. Filesystem discovery is an optional host capability and is not
required to activate those compiled plugins. A web host must use a trusted
compiled plugin bundle or another explicit, authenticated delivery mechanism;
it must not attempt to discover or execute arbitrary downloaded Dart code.

## Compatibility

The `DiscoveredPlugin.directory` field is replaced by `directoryPath`. This is
a source-level API change for callers constructing discovery records. The
string is descriptive location metadata only; it is not opened by the startup
coordinator. Filesystem consumers must use their platform-specific adapter.

## Verification limits

This milestone isolates the known filesystem dependency in the plugin loader
and removes it from the starter composition root. It does not certify the
entire transitive runtime, Gantt module, or starter for web. The existing
Plugin Host Starter pull-request workflow now includes a Flutter web release
build gate; any remaining unsupported imports must be fixed at their owning
package boundary before claiming web support.

## Security

Compiled plugins remain trusted host code. A path string is not proof of
publisher identity, signature validity, permission, or authorization.
Capability checks and navigation visibility do not replace backend
authorization.
