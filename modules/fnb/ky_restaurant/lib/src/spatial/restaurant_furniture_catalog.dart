import 'package:alhambra_layout_core/layout_core.dart';

/// Restaurant furniture groupings are presentation/catalog metadata only.
enum RestaurantFurnitureCategory {
  seating,
  service,
  storage,
  divider,
  decor,
}

/// A reusable furniture template; placing it creates a visual furniture
/// placement, never a table, seat, order or inventory entity.
class RestaurantFurniturePreset {
  const RestaurantFurniturePreset({
    required this.reference,
    required this.name,
    required this.category,
    required this.defaultWidthMm,
    required this.defaultHeightMm,
    required this.shape,
    this.description,
  });

  final LayoutAssetReference reference;
  final String name;
  final RestaurantFurnitureCategory category;
  final double defaultWidthMm;
  final double defaultHeightMm;
  final LayoutAssetReference shape;
  final String? description;

  RestaurantFurniturePreset validated() {
    reference.validate();
    shape.validate();
    if (name.trim().isEmpty ||
        !defaultWidthMm.isFinite ||
        !defaultHeightMm.isFinite ||
        defaultWidthMm <= 0 ||
        defaultHeightMm <= 0) {
      throw ArgumentError('Furniture presets need a name and positive millimetre dimensions.');
    }
    return this;
  }
}

/// Built-in normalized vector shapes and Restaurant furniture presets.
///
/// These definitions are immutable starter templates. User-created assets
/// must be stored by the host and referenced by versioned asset identity.
abstract final class RestaurantFurnitureCatalog {
  static const rectangle = LayoutAssetReference(
    assetId: 'alhambra.shape.rectangle',
    version: 1,
  );
  static const roundedRectangle = LayoutAssetReference(
    assetId: 'alhambra.shape.rounded_rectangle',
    version: 1,
  );
  static const ellipse = LayoutAssetReference(
    assetId: 'alhambra.shape.ellipse',
    version: 1,
  );
  static const chairBack = LayoutAssetReference(
    assetId: 'alhambra.shape.chair_back',
    version: 1,
  );
  static const chairSeat = LayoutAssetReference(
    assetId: 'alhambra.shape.chair_seat',
    version: 1,
  );

  static final List<LayoutShapeDefinition> shapes = List.unmodifiable([
    LayoutShapeDefinition(
      reference: rectangle,
      displayName: 'Rectangle',
      commands: const [
        LayoutPathCommand(operation: LayoutPathOperation.moveTo, x1: 0, y1: 0),
        LayoutPathCommand(operation: LayoutPathOperation.lineTo, x1: 1, y1: 0),
        LayoutPathCommand(operation: LayoutPathOperation.lineTo, x1: 1, y1: 1),
        LayoutPathCommand(operation: LayoutPathOperation.lineTo, x1: 0, y1: 1),
        LayoutPathCommand(operation: LayoutPathOperation.close),
      ],
    ).validated(),
    LayoutShapeDefinition(
      reference: roundedRectangle,
      displayName: 'Rounded rectangle',
      commands: const [
        LayoutPathCommand(operation: LayoutPathOperation.moveTo, x1: 0.12, y1: 0),
        LayoutPathCommand(operation: LayoutPathOperation.lineTo, x1: 0.88, y1: 0),
        LayoutPathCommand(operation: LayoutPathOperation.quadraticTo, x1: 1, y1: 0, x2: 1, y2: 0.12),
        LayoutPathCommand(operation: LayoutPathOperation.lineTo, x1: 1, y1: 0.88),
        LayoutPathCommand(operation: LayoutPathOperation.quadraticTo, x1: 1, y1: 1, x2: 0.88, y2: 1),
        LayoutPathCommand(operation: LayoutPathOperation.lineTo, x1: 0.12, y1: 1),
        LayoutPathCommand(operation: LayoutPathOperation.quadraticTo, x1: 0, y1: 1, x2: 0, y2: 0.88),
        LayoutPathCommand(operation: LayoutPathOperation.lineTo, x1: 0, y1: 0.12),
        LayoutPathCommand(operation: LayoutPathOperation.quadraticTo, x1: 0, y1: 0, x2: 0.12, y2: 0),
        LayoutPathCommand(operation: LayoutPathOperation.close),
      ],
    ).validated(),
    LayoutShapeDefinition(
      reference: ellipse,
      displayName: 'Ellipse',
      commands: const [
        LayoutPathCommand(operation: LayoutPathOperation.moveTo, x1: 0.5, y1: 0),
        LayoutPathCommand(operation: LayoutPathOperation.cubicTo, x1: 0.776, y1: 0, x2: 1, y2: 0.224, x3: 1, y3: 0.5),
        LayoutPathCommand(operation: LayoutPathOperation.cubicTo, x1: 1, y1: 0.776, x2: 0.776, y2: 1, x3: 0.5, y3: 1),
        LayoutPathCommand(operation: LayoutPathOperation.cubicTo, x1: 0.224, y1: 1, x2: 0, y2: 0.776, x3: 0, y3: 0.5),
        LayoutPathCommand(operation: LayoutPathOperation.cubicTo, x1: 0, y1: 0.224, x2: 0.224, y2: 0, x3: 0.5, y3: 0),
        LayoutPathCommand(operation: LayoutPathOperation.close),
      ],
    ).validated(),
    LayoutShapeDefinition(
      reference: chairBack,
      displayName: 'Chair back',
      commands: const [
        LayoutPathCommand(operation: LayoutPathOperation.moveTo, x1: 0.1, y1: 0),
        LayoutPathCommand(operation: LayoutPathOperation.lineTo, x1: 0.9, y1: 0),
        LayoutPathCommand(operation: LayoutPathOperation.lineTo, x1: 0.9, y1: 1),
        LayoutPathCommand(operation: LayoutPathOperation.lineTo, x1: 0.1, y1: 1),
        LayoutPathCommand(operation: LayoutPathOperation.close),
      ],
    ).validated(),
    LayoutShapeDefinition(
      reference: chairSeat,
      displayName: 'Chair seat',
      commands: const [
        LayoutPathCommand(operation: LayoutPathOperation.moveTo, x1: 0, y1: 0),
        LayoutPathCommand(operation: LayoutPathOperation.lineTo, x1: 1, y1: 0),
        LayoutPathCommand(operation: LayoutPathOperation.lineTo, x1: 1, y1: 1),
        LayoutPathCommand(operation: LayoutPathOperation.lineTo, x1: 0, y1: 1),
        LayoutPathCommand(operation: LayoutPathOperation.close),
      ],
    ).validated(),
  ]);

  static final List<RestaurantFurniturePreset> presets = List.unmodifiable([
    _preset('chair', 'Chair', RestaurantFurnitureCategory.seating, 450, 450, chairSeat),
    _preset('armchair', 'Armchair', RestaurantFurnitureCategory.seating, 800, 800, roundedRectangle),
    _preset('sofa', 'Sofa', RestaurantFurnitureCategory.seating, 1800, 850, roundedRectangle),
    _preset('booth', 'Booth', RestaurantFurnitureCategory.seating, 1800, 1200, roundedRectangle),
    _preset('counter', 'Counter', RestaurantFurnitureCategory.service, 1800, 650, rectangle),
    _preset('bar', 'Bar counter', RestaurantFurnitureCategory.service, 2400, 700, rectangle),
    _preset('service-station', 'Service station', RestaurantFurnitureCategory.service, 900, 700, rectangle),
    _preset('storage-cabinet', 'Storage cabinet', RestaurantFurnitureCategory.storage, 900, 500, rectangle),
    _preset('room-divider', 'Room divider', RestaurantFurnitureCategory.divider, 1200, 100, rectangle),
    _preset('planter', 'Planter', RestaurantFurnitureCategory.decor, 600, 600, ellipse),
  ]);

  static RestaurantFurniturePreset byId(String assetId) =>
      presets.firstWhere((item) => item.reference.assetId == assetId);

  static RestaurantFurniturePreset _preset(
    String id,
    String name,
    RestaurantFurnitureCategory category,
    double width,
    double height,
    LayoutAssetReference shape,
  ) =>
      RestaurantFurniturePreset(
        reference: LayoutAssetReference(
          assetId: 'alhambra.restaurant.furniture.$id',
          version: 1,
        ),
        name: name,
        category: category,
        defaultWidthMm: width,
        defaultHeightMm: height,
        shape: shape,
      ).validated();
}
