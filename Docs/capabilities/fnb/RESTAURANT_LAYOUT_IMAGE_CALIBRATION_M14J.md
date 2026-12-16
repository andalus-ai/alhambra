# Visual image calibration editor (M14j)

## Purpose

M14j adds direct manipulation for the two reference points in the shared image-scale calibration contract. It is a reusable Flutter editor component, not a Restaurant-only canvas or a second gesture/viewport engine.

## Behavior

- Renders a host-resolved preview of the complete, original source rendition.
- Draws a measurement line and draggable A/B handles.
- Stores coordinates as normalized source-image fractions; screen size, zoom, crop, node bounds and Restaurant floor scale never become calibration data.
- Emits transient valid calibration previews while dragging and exactly one committed value at gesture completion.
- Shows source-pixel distance, known millimetres and derived mm/pixel.
- Supports touch and mouse drag through Flutter gestures and exposes semantic labels for the handles.

## Host responsibilities

The host must provide the full uncropped preview for the exact immutable asset version and trusted source pixel dimensions. It must keep the known physical distance and rendition calibration bound to that same asset version. On commit, the host maps the value to the selected image placement and performs one atomic document/history operation. Do not update Restaurant floor scale.

The preview is deliberately not an image loader. Reuse the existing LayoutAssetPreview/resolved-image pipeline. The component does not persist, authorize, upload, decode or resolve assets.

## Boundaries and follow-ups

M14j does not implement crop-aware marker placement on a cropped-only preview, physical-size-locked resizing, an on-canvas rotation handle, or selected-node document mutation. A host should show the original source for calibration; crop is a separate presentation operation. Keyboard marker positioning and full assistive-technology review remain follow-up accessibility work.

## Validation

Widget tests cover normalized drag conversion, one commit per gesture, disabled interaction and invalid source dimensions. Flutter format, analyze and tests must run in CI or a Flutter-enabled checkout before merge; no local SDK execution is claimed.
