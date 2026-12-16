# Alhambra Layout Asset Raster

Optional concrete raster adapter for the Layout Builder asset-processing contracts.

## Behavior

- Recognizes PNG, JPEG, GIF, WebP, BMP and TIFF signatures.
- Decodes only the first frame for animated formats; animation preservation is not provided.
- Generates PNG thumbnails (maximum side 320), previews (maximum side 1280) and optimized outputs (maximum side from the processing profile).
- Never upscales. Preserves aspect ratio.
- Enforces source-byte, decoded-pixel, profile-dimension and output-byte limits.
- Checks cooperative cancellation between decode and rendition steps.
- Writes each output through the host callback before returning its metadata.

## Host integration

The host provides an authorized exact-version source reader, a rendition writer, SHA-256 implementation and stable rendition ID factory. The host reader must perform tenant authorization and MIME/signature policy before returning bytes. This adapter independently recognizes supported raster signatures but cannot establish authorization or malware safety.

Run decoding in a bounded worker/isolate with OS/process memory and CPU limits. The decoded-pixel check occurs after the decoder allocates its image; it is not a substitute for an isolated decoder or upstream resource controls. Hosts must also cap concurrent jobs and source bytes.

All outputs are PNG for predictable preview support. The original source remains immutable. Reprocessing under another profile version creates new rendition IDs.
