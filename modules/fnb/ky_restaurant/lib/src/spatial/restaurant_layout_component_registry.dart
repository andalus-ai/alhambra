import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:alhambra_layout_core/layout_core.dart';
import 'package:alhambra_layout_editor/layout_editor.dart';
import 'package:flutter/material.dart';

import 'restaurant_spatial_models.dart';

/// Builds the Restaurant-owned renderer contribution for the shared editor.
///
/// The registry is immutable and scoped to an editor instance. Table labels
/// and seat markers are resolved from the supplied Restaurant domain snapshot;
/// node IDs are never treated as table IDs.
abstract final class RestaurantLayoutComponentRegistry {
  static LayoutComponentRegistry fromDocument(
    RestaurantSpatialDocument document,
  ) {
    document.validated();
    final tables = {for (final table in document.tables) table.id: table};
    final seatsByTable = <String, int>{
      for (final table in document.tables) table.id: table.seatIds.length,
    };

    return LayoutComponentRegistry([
      for (final kind in RestaurantSpatialObjectKind.values)
        LayoutComponentRenderer(
          kind: 'restaurant.${kind.name}',
          paint: (canvas, bounds, node, selected, scale) {
            _paintRestaurantNode(
              canvas: canvas,
              bounds: bounds,
              node: node,
              selected: selected,
              scale: scale,
              table: node.domainEntityId == null
                  ? null
                  : tables[node.domainEntityId],
              seatCount: node.domainEntityId == null
                  ? 0
                  : seatsByTable[node.domainEntityId] ?? 0,
            );
          },
        ),
    ]);
  }
}

void _paintRestaurantNode({
  required ui.Canvas canvas,
  required ui.Rect bounds,
  required LayoutNode node,
  required bool selected,
  required double scale,
  required RestaurantTable? table,
  required int seatCount,
}) {
  final rotation = node.properties['rotationDegrees'];
  final degrees = rotation is num ? rotation.toDouble() : 0.0;
  final center = bounds.center;
  canvas.save();
  canvas.translate(center.dx, center.dy);
  canvas.rotate(degrees * math.pi / 180);
  canvas.translate(-center.dx, -center.dy);

  final fill = switch (node.kind) {
    'restaurant.table' => const ui.Color(0xFFD6E8D5),
    'restaurant.wall' => const ui.Color(0xFF475569),
    'restaurant.door' => const ui.Color(0xFFF2C078),
    'restaurant.window' => const ui.Color(0xFFBAE6FD),
    'restaurant.furniture' => const ui.Color(0xFFD6D3D1),
    'restaurant.obstacle' => const ui.Color(0xFFFECACA),
    'restaurant.label' => const ui.Color(0xFFE0E7FF),
    _ => const ui.Color(0xFFE2E8F0),
  };
  final stroke = selected
      ? const ui.Color(0xFF2563EB)
      : const ui.Color(0xFF64748B);
  final paint = ui.Paint()..color = fill;
  final outline = ui.Paint()
    ..color = stroke
    ..style = ui.PaintingStyle.stroke
    ..strokeWidth = (selected ? 3 : 1.5) / math.max(scale, 0.01);

  switch (node.kind) {
    case 'restaurant.table':
      final isRound = (bounds.width - bounds.height).abs() < 1;
      if (isRound) {
        canvas.drawOval(bounds, paint);
        canvas.drawOval(bounds, outline);
      } else {
        final shape = ui.RRect.fromRectAndRadius(
          bounds,
          ui.Radius.circular(
            (math.min(bounds.width, bounds.height) * 0.18).toDouble(),
          ),
        );
        canvas.drawRRect(shape, paint);
        canvas.drawRRect(shape, outline);
      }
      _drawSeats(canvas, bounds, seatCount, scale);
      _drawCenteredText(
        canvas,
        table?.code ??
            (node.domainEntityId == null ? 'Unlinked table' : 'Unknown table'),
        bounds,
        scale,
        const ui.Color(0xFF1F2937),
      );
    case 'restaurant.wall':
      canvas.drawRect(bounds, paint);
      canvas.drawRect(bounds, outline);
    case 'restaurant.door':
      canvas.drawRect(bounds, paint);
      canvas.drawRect(bounds, outline);
      final hinge = ui.Offset(bounds.left, bounds.bottom);
      final radius = (math.min(bounds.width, bounds.height) * 1.8).toDouble();
      canvas.drawArc(
        ui.Rect.fromCircle(center: hinge, radius: radius),
        -math.pi / 2,
        math.pi / 2,
        false,
        outline,
      );
    case 'restaurant.window':
      canvas.drawRect(bounds, paint);
      canvas.drawRect(bounds, outline);
      final middle = bounds.center;
      canvas.drawLine(
        ui.Offset(middle.dx, bounds.top),
        ui.Offset(middle.dx, bounds.bottom),
        outline,
      );
    case 'restaurant.furniture':
      final shape = ui.RRect.fromRectAndRadius(
        bounds,
        const ui.Radius.circular(8),
      );
      canvas.drawRRect(shape, paint);
      canvas.drawRRect(shape, outline);
    case 'restaurant.obstacle':
      canvas.drawRect(bounds, paint);
      canvas.drawRect(bounds, outline);
      canvas.drawLine(bounds.topLeft, bounds.bottomRight, outline);
      canvas.drawLine(bounds.topRight, bounds.bottomLeft, outline);
    case 'restaurant.label':
      _drawCenteredText(
        canvas,
        node.properties['text'] is String
            ? node.properties['text']! as String
            : 'Label',
        bounds,
        scale,
        const ui.Color(0xFF3730A3),
      );
      canvas.drawRect(bounds, outline);
  }
  canvas.restore();
}

void _drawSeats(
  ui.Canvas canvas,
  ui.Rect bounds,
  int count,
  double scale,
) {
  if (count <= 0) return;
  final radius =
      math.max(
        2.0 / math.max(scale, 0.01),
        math.min(bounds.width, bounds.height) * 0.08,
      ).toDouble();
  final orbitX = bounds.width / 2 + radius * 1.7;
  final orbitY = bounds.height / 2 + radius * 1.7;
  final center = bounds.center;
  final seatPaint = ui.Paint()..color = const ui.Color(0xFF64748B);
  for (var index = 0; index < count; index++) {
    final angle = (2 * math.pi * index / count) - math.pi / 2;
    final seatCenter = ui.Offset(
      center.dx + math.cos(angle) * orbitX,
      center.dy + math.sin(angle) * orbitY,
    );
    canvas.drawCircle(seatCenter, radius, seatPaint);
  }
}

void _drawCenteredText(
  ui.Canvas canvas,
  String value,
  ui.Rect bounds,
  double scale,
  ui.Color color,
) {
  final painter = TextPainter(
    text: TextSpan(
      text: value,
      style: TextStyle(
        color: color,
        fontSize: 12 / math.max(scale, 0.01),
        fontWeight: FontWeight.w600,
      ),
    ),
    textDirection: TextDirection.ltr,
    maxLines: 1,
    ellipsis: '…',
  )..layout(maxWidth: bounds.width * 0.8);
  painter.paint(
    canvas,
    ui.Offset(
      bounds.center.dx - painter.width / 2,
      bounds.center.dy - painter.height / 2,
    ),
  );
}
