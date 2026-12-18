# Calibrated physical image sizing (M14k)

## Scope

M14k derives physical width and height for the complete source image from the
existing two-point calibration, and extends the shared physical-size inspector
with proportional resizing. It does not create another canvas or transform
engine.

## Behavior

- `LayoutImageCalibration.physicalDimensions` converts trusted source pixel
  width/height to millimetres using the calibrated mm/source-pixel scale.
- `LayoutImagePhysicalDimensions` is a validated computed value, not another
  persisted document field.
- Aspect-ratio locking uses the source pixel ratio when calibration is present;
  otherwise it preserves the current physical width/height ratio.
- "Use calibrated source size" emits the physical dimensions of the complete
  source rendition.
- Unlocked width and height edits remain independent.
- The callback emits one complete `Size` in millimetres per submitted edit.

## Coordinate and crop rules

The calibration and computed dimensions refer to the original immutable source
rendition. The crop rectangle changes which source pixels are visible; it does
not change the physical dimensions of the original image. If a host needs the
physical extent of a cropped region, it must derive that separately from the
crop fractions rather than silently redefining the source calibration.

## Host responsibilities

The host supplies calibration only when it belongs to the exact immutable
asset version currently selected. On asset-version/rendition change, it must
invalidate or require recalibration. The host maps emitted millimetres to
selected-node geometry and commits one atomic document/history operation.
This feature does not persist, authorize or mutate documents, and never changes
Restaurant floor scale.

## Validation

Pure-Dart tests cover physical dimensions and aspect ratio. Widget tests cover
locked proportional resize, unlocked resize and the calibrated-size action.
Flutter format, analyze and tests must run in CI or a Flutter-enabled checkout;
no local SDK execution is claimed.
