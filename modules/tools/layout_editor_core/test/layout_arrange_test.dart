import 'package:alhambra_layout_core/layout_core.dart';
import 'package:alhambra_layout_editor_core/layout_editor_core.dart';
import 'package:test/test.dart';

LayoutNode node(String id, double x, double y, double w, double h) => LayoutNode(
      id: id,
      kind: 'generic.box',
      geometry: LayoutRect(left: x, top: y, width: w, height: h),
      domainEntityId: 'entity-$id',
    );

LayoutDocument fixture() => LayoutDocument(
      id: 'arrange',
      nodes: [
        node('a', 0, 10, 20, 10),
        node('b', 50, 30, 30, 20),
        node('c', 120, 50, 10, 30),
      ],
    );

void main() {
  test('aligns selected nodes left without changing sizes or entity links', () {
    final before = fixture();
    final after = LayoutArrange.align(
      before,
      ['a', 'b', 'c'],
      LayoutAlignmentCommand.left,
    );
    expect(after.revision, before.revision + 1);
    expect(after.nodeById('a')!.geometry.left, 0);
    expect(after.nodeById('b')!.geometry.left, 0);
    expect(after.nodeById('c')!.geometry.left, 0);
    expect(after.nodeById('b')!.geometry.width, 30);
    expect(after.nodeById('b')!.domainEntityId, 'entity-b');
  });

  test('distributes equal horizontal edge gaps and preserves outer nodes', () {
    final before = fixture();
    final after = LayoutArrange.distribute(
      before,
      ['c', 'a', 'b'],
      LayoutDistributionAxis.horizontal,
    );
    expect(after.revision, 1);
    expect(after.nodeById('a')!.geometry.left, 0);
    expect(after.nodeById('b')!.geometry.left, 55);
    expect(after.nodeById('c')!.geometry.left, 120);
    expect(after.nodeById('b')!.geometry.width, 30);
  });

  test('distributes vertically with stable outer bounds', () {
    final before = fixture();
    final after = LayoutArrange.distribute(
      before,
      ['a', 'b', 'c'],
      LayoutDistributionAxis.vertical,
    );
    expect(after.nodeById('a')!.geometry.top, 10);
    expect(after.nodeById('b')!.geometry.top, 30);
    expect(after.nodeById('c')!.geometry.top, 50);
  });

  test('group resize scales positions and sizes in one revision', () {
    final before = fixture();
    final after = LayoutArrange.resizeGroup(
      before,
      ['a', 'b', 'c'],
      const LayoutRect(left: 10, top: 20, width: 260, height: 140),
    );
    expect(after.revision, 1);
    expect(after.nodeById('a')!.geometry,
        const LayoutRect(left: 10, top: 20, width: 40, height: 20));
    expect(after.nodeById('b')!.geometry,
        const LayoutRect(left: 110, top: 60, width: 60, height: 40));
    expect(after.nodeById('c')!.geometry,
        const LayoutRect(left: 250, top: 100, width: 20, height: 60));
  });

  test('group resize rejects minimum-size violations atomically', () {
    final before = fixture();
    expect(
      () => LayoutArrange.resizeGroup(
        before,
        ['a', 'b', 'c'],
        const LayoutRect(left: 0, top: 0, width: 30, height: 30),
      ),
      throwsArgumentError,
    );
    expect(before.revision, 0);
    expect(before.nodeById('a')!.geometry.width, 20);
  });

  test('fewer than three nodes cannot be distributed', () {
    final before = fixture();
    expect(
      LayoutArrange.distribute(
        before,
        ['a', 'b'],
        LayoutDistributionAxis.horizontal,
      ),
      same(before),
    );
  });

  test('empty or single-node selection is a no-op for arrange', () {
    final before = fixture();
    expect(
      LayoutArrange.align(before, ['a'], LayoutAlignmentCommand.right),
      same(before),
    );
  });
}
