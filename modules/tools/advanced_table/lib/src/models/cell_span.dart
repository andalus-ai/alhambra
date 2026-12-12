/// Describes how many grid columns/rows a single cell occupies.
///
/// Used identically by header cells (grouped headers) and body cells
/// (merged cells), so both are rendered by the same [SpannedGrid] engine.
class CellSpan {
  final int colSpan;
  final int rowSpan;

  const CellSpan({this.colSpan = 1, this.rowSpan = 1})
      : assert(colSpan >= 1),
        assert(rowSpan >= 1);

  static const CellSpan single = CellSpan();

  bool get isSingle => colSpan == 1 && rowSpan == 1;

  @override
  bool operator ==(Object other) =>
      other is CellSpan && other.colSpan == colSpan && other.rowSpan == rowSpan;

  @override
  int get hashCode => Object.hash(colSpan, rowSpan);
}
