# Restaurant spatial validation (M13d)

**Status:** M13d validation API and focused tests are implemented in a draft PR. Runtime host integration and package CI verification remain outstanding.

## API

Exported by `ky_restaurant.dart`:

- `RestaurantSpatialValidator`: pure-Dart validation over a validated spatial document.
- `RestaurantSpatialValidationPolicy`: explicit optional physical-policy settings in millimetres.
- `RestaurantValidationFinding`: stable rule code, severity, message and related object/area/floor IDs.
- `RestaurantValidationReport`: immutable findings, severity counts and `canPublish`.

## Findings

| Rule code | Meaning | Default severity |
| --- | --- | --- |
| `area.outside_floor` | Area bounds exceed parent floor | error |
| `area.overlap` | Same-floor areas overlap (opt-in) | warning |
| `object.outside_area` | Placed object's rotated AABB exceeds its area | error |
| `object.overlap` | Two object AABBs intersect | warning |
| `table.duplicate_code` | Duplicate case-insensitive table code | error |
| `seat.duplicate_label` | Repeated non-empty seat label on one table | warning |
| `table.width_below_policy` | Table width below host-configured minimum | warning |
| `table.height_below_policy` | Table height below host-configured minimum | warning |
| `table.capacity_unseated` | Capacity exceeds currently modeled seat identities | info |
| `door.approach_obstructed` | Configured door approach zone intersects another object | warning |
| `aisle.below_configured_width` | Pairwise object gap below configured minimum | warning |

Errors and blocking findings prevent `report.canPublish`; warnings and info do not. The report is advisory and does not itself authorize publishing.

## Policy configuration

No universal aisle width, accessible route, table size or door clearance is hard-coded. The host supplies applicable values in millimetres:

- `minimumAisleWidthMm`
- `minimumDoorApproachWidthMm` and `doorApproachDepthMm`
- `minimumTableWidthMm` and `minimumTableHeightMm`
- `overlapSeverity`
- `checkAreaOverlap`

These settings should be selected by venue type and applicable local requirements, then versioned with the host's validation policy.

## Geometry limitations (important)

- Rotated objects are checked using a conservative axis-aligned bounding box (AABB). This can produce false-positive overlap/containment findings; it is not polygon collision detection.
- The door approach check currently assumes approach in the area's positive Y direction. It is a configurable obstruction check, not a complete door-swing, egress or accessibility assessment.
- The aisle rule checks pairwise gaps between object bounds where their projections overlap. It is a screening heuristic, not a navigable-path graph or proof of continuous accessible route width.
- Walls, door swing arcs, stairs, ramps, emergency exits, occupancy limits, turning circles, slopes and jurisdiction-specific code requirements need dedicated geometry/policy models before a venue can claim regulatory compliance.
- The validator uses the current spatial schema and does not mutate or persist documents.

## Integration contract

1. Run the validator on the current draft and display findings in a validation panel/overlay.
2. Selecting a finding should focus its related object(s) or area using shared editor selection APIs.
3. Keep warnings visible but non-blocking unless the host explicitly configures a stricter severity.
4. The publish application service must re-run validation against the exact revision being published, apply host authorization and reservation checks, and atomically persist the published revision plus audit/outbox records.
5. Never treat a client-generated `canPublish` flag as a security boundary; server-side validation is authoritative.

## Tests

Focused tests cover area/object containment, overlap severity, configured aisle and door checks, table size policy and informational capacity findings. Tests are authored in `test/spatial/restaurant_spatial_validator_test.dart`; they have not been executed locally in this environment. CI must establish formatting, analysis and test status.

## Next

- **M13e:** accessible alignment/distribution and keyboard-operable commands using shared editor APIs.
- **M14:** asset definitions, custom shapes, furniture library, image/background references and calibration.
- **M15:** safe versioned import/export.
- **M16:** host-backed draft/publish and server-side validation integration.
