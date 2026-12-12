import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:advanced_table/advanced_table.dart';

void main() => runApp(const MyApp());

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true, brightness: Brightness.light),
        darkTheme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true, brightness: Brightness.dark),
        themeMode: ThemeMode.system,
        home: const DemoPage(),
      );
}

class DemoPage extends StatefulWidget {
  const DemoPage({super.key});
  @override
  State<DemoPage> createState() => _DemoPageState();
}

class _DemoPageState extends State<DemoPage> {
  late final AdvancedTableController controller;
  late final InMemoryTableDataSource dataSource;

  @override
  void initState() {
    super.initState();

    // ---- 1. Define columns -------------------------------------------------
    final idCol = TableColumnConfig(
      key: 'id',
      label: 'ID',
      initialWidth: 70,
      resizable: false,
      pin: ColumnPin.left, // frozen while the rest scrolls horizontally
    );
    final nameCol = TableColumnConfig(
      key: 'name',
      label: 'Name',
      initialWidth: 220,
      filterable: true,
    );
    final emailCol = TableColumnConfig(key: 'email', label: 'Email', filterable: true);
    final phoneCol = TableColumnConfig(key: 'phone', label: 'Phone');
    final deptCol = TableColumnConfig(
      key: 'dept',
      label: 'Department',
      filterable: true,
      filterType: FilterType.dropdown,
      filterOptions: const ['Engineering', 'Sales', 'Finance'],
    );
    final salaryCol = TableColumnConfig(
      key: 'salary',
      label: 'Salary',
      filterType: FilterType.number,
      formatter: TableFormatters.currency(),
      editable: true, // double-tap, or Enter while keyboard-focused, to edit
      validator: (value) {
        final n = int.tryParse(value.toString());
        if (n == null) return 'Must be a whole number';
        if (n < 0) return 'Must be positive';
        return null;
      },
    );
    final actionsCol = TableColumnConfig(
      key: 'actions',
      label: 'Actions',
      initialWidth: 90,
      resizable: false,
      sortable: false,
      pin: ColumnPin.right, // frozen on the trailing edge
      cellBuilder: (context, row) => IconButton(
        icon: const Icon(Icons.more_vert, size: 18),
        onPressed: () {},
      ),
    );

    // ---- 2. Grouped/spanned header tree -------------------------------------
    final headerRoots = [
      HeaderNode.leaf(idCol),
      HeaderNode.leaf(nameCol),
      HeaderNode.group('Contact Info', children: [
        HeaderNode.leaf(emailCol),
        HeaderNode.leaf(phoneCol),
      ]),
      HeaderNode.leaf(deptCol),
      HeaderNode.leaf(salaryCol),
      HeaderNode.leaf(actionsCol),
    ];

    // ---- 3. Tree-structured row data (manager -> reports) -------------------
    final rows = [
      TableRowData(
        id: 'eng-lead',
        cells: {
          'id': const TableCellData(value: 1),
          'name': const TableCellData(value: 'Alice Chen'),
          'email': const TableCellData(value: 'alice@corp.com'),
          'phone': const TableCellData(value: '555-0100'),
          'dept': const TableCellData(value: 'Engineering'),
          'salary': const TableCellData(value: 165000),
          'actions': const TableCellData(),
        },
        children: [
          TableRowData(id: 'eng-1', cells: {
            'id': const TableCellData(value: 2),
            'name': const TableCellData(value: 'Bob Diaz'),
            'email': const TableCellData(value: 'bob@corp.com'),
            'phone': const TableCellData(value: '555-0101'),
            'dept': const TableCellData(value: 'Engineering'),
            'salary': const TableCellData(value: 120000),
            'actions': const TableCellData(),
          }),
          TableRowData(id: 'eng-2', cells: {
            'id': const TableCellData(value: 3),
            'name': const TableCellData(value: 'Chidi Okafor'),
            'email': const TableCellData(value: 'chidi@corp.com'),
            'phone': const TableCellData(value: '555-0102'),
            'dept': const TableCellData(value: 'Engineering'),
            'salary': const TableCellData(value: 118000),
            'actions': const TableCellData(),
          }),
        ],
      ),
      TableRowData(
        id: 'sales-lead',
        cells: {
          'id': const TableCellData(value: 4),
          'name': const TableCellData(value: 'Dana Kim'),
          'email': const TableCellData(value: 'dana@corp.com'),
          'phone': const TableCellData(value: '555-0200'),
          'dept': const TableCellData(value: 'Sales'),
          'salary': const TableCellData(value: 140000),
          'actions': const TableCellData(),
        },
        children: [
          TableRowData(id: 'sales-1', cells: {
            'id': const TableCellData(value: 5),
            'name': const TableCellData(value: 'Evan Wright'),
            'email': const TableCellData(value: 'evan@corp.com'),
            'phone': const TableCellData(value: '555-0201'),
            'dept': const TableCellData(value: 'Sales'),
            'salary': const TableCellData(value: 95000),
            'actions': const TableCellData(),
          }),
        ],
      ),
      // A row demonstrating a *body* rowspan: "Finance" note spans 2 rows
      // in the department column by giving row A's dept-cell rowSpan: 2
      // and omitting the dept cell entirely on the row beneath it.
      TableRowData(id: 'fin-1', cells: {
        'id': const TableCellData(value: 6),
        'name': const TableCellData(value: 'Farah Haidari'),
        'email': const TableCellData(value: 'farah@corp.com'),
        'phone': const TableCellData(value: '555-0300'),
        'dept': const TableCellData(value: 'Finance (team of 2)', span: CellSpan(rowSpan: 2)),
        'salary': const TableCellData(value: 130000),
        'actions': const TableCellData(),
      }),
      TableRowData(id: 'fin-2', cells: {
        'id': const TableCellData(value: 7),
        'name': const TableCellData(value: 'George Petrov'),
        'email': const TableCellData(value: 'george@corp.com'),
        'phone': const TableCellData(value: '555-0301'),
        // 'dept' intentionally omitted — covered by fin-1's rowSpan.
        'salary': const TableCellData(value: 128000),
        'actions': const TableCellData(),
      }),
    ];

    dataSource =
        InMemoryTableDataSource(rows, columns: headerRoots.expand((h) => h.leafColumns).toList());
    controller = AdvancedTableController(
      dataSource: dataSource,
      headerRoots: headerRoots,
      pageSize: 25,
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AdvancedTableView demo'),
        actions: [
          IconButton(
            icon: const Icon(Icons.download),
            tooltip: 'Copy CSV of current page to clipboard',
            onPressed: () {
              final csv = TableCsvExporter.export(controller.rows, controller.allColumns);
              Clipboard.setData(ClipboardData(text: csv));
              ScaffoldMessenger.of(context)
                  .showSnackBar(const SnackBar(content: Text('CSV copied to clipboard')));
            },
          ),
          PopupMenuButton<String>(
            icon: const Icon(Icons.view_column),
            tooltip: 'Toggle column visibility',
            itemBuilder: (context) => [
              for (final col in controller.allColumns)
                CheckedPopupMenuItem(
                  value: col.key,
                  checked: !controller.isColumnHidden(col.key),
                  child: Text(col.label),
                ),
            ],
            onSelected: (key) => setState(
              () => controller.setColumnVisible(key, controller.isColumnHidden(key)),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: QuickSearchField(controller: controller, hintText: 'Search everyone…'),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: SelectionActionBar(
              controller: controller,
              actionsBuilder: (context, selectedIds) => [
                TextButton.icon(
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Exporting ${selectedIds.length} rows…')),
                  ),
                  icon: const Icon(Icons.download, size: 16, color: Colors.white),
                  label: const Text('Export', style: TextStyle(color: Colors.white)),
                ),
                TextButton.icon(
                  onPressed: () => ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Deleting ${selectedIds.length} rows…')),
                  ),
                  icon: const Icon(Icons.delete_outline, size: 16, color: Colors.white),
                  label: const Text('Delete', style: TextStyle(color: Colors.white)),
                ),
              ],
            ),
          ),
          Expanded(
            child: AdvancedTableView(
              controller: controller,
              style: AdvancedTableStyle.fromTheme(context, density: TableDensity.standard),
              showFilterRow: true,
              showSelectionColumn: true,
              enableColumnReorder: true, // long-press + drag a header to reorder columns
              footerAggregates: [
                GroupAggregate('salary', Aggregators.sum('salary')),
              ],
              onCellEdit: (row, column, newValue) {
                // Parse back to the right type before persisting — the
                // default editor is a plain text field, so this arrives
                // as a String.
                final parsed =
                    column.key == 'salary' ? int.tryParse(newValue.toString()) : newValue;
                if (parsed == null) return;
                dataSource.updateRow(row.id, (old) {
                  final cells = Map<String, TableCellData>.from(old.cells);
                  cells[column.key] =
                      TableCellData(value: parsed, span: cells[column.key]?.span ?? CellSpan.single);
                  return TableRowData(
                    id: old.id,
                    cells: cells,
                    children: old.children,
                    rowStyle: old.rowStyle,
                    rowHeight: old.rowHeight,
                    tag: old.tag,
                  );
                });
                controller.reload();
              },
              contextMenuBuilder: (context, row) => [
                PopupMenuItem(
                  value: () => ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text('Edit ${row.valueOf('name')}'))),
                  child: const Text('Edit'),
                ),
                PopupMenuItem(
                  value: () => ScaffoldMessenger.of(context)
                      .showSnackBar(SnackBar(content: Text('Delete ${row.valueOf('name')}'))),
                  child: const Text('Delete'),
                ),
              ],
              onRowTap: (row) => debugPrint('Tapped ${row.id}'),
            ),
          ),
        ],
      ),
    );
  }
}
