# Legacy Dashboard Chart Migration — M4

Status: **migration adapter implemented; existing legacy widgets retained**.

## Findings

The old dashboard gchart directory is not one coherent chart implementation:

- GChart dispatches to Syncfusion-backed GSFBar, GSFLine, GSFPie and GSFArea widgets.
- Separate GBar, GLine and GPie implementations use fl_chart.
- The old model/parser accept loosely typed maps, assume integer values in places,
  and calculate maxima by sorting caller-provided lists in place.
- Some Syncfusion adapters have inconsistent axis mapping and series handling.
- Sample data mixes simple charts with advanced ECharts-like features such as
  stacking, mark points, mark lines and toolbox actions.

No live dashboard consumer of GChart was identified in the dashboard route
files inspected for this milestone. The old chart tree is retained until
repository-wide consumer evidence is available.

## M4 implementation

LegacyChartConfigAdapter in alhambra_charts_tenun is a temporary, pure-data
migration seam. It converts a bounded subset of legacy maps into
TenunChartDefinition using Tenun's unified JSON format.

Supported:
- bar, line, area and pie chart types;
- numeric arrays and point objects containing numeric value and optional name;
- optional category labels, series names, series color and chart title.

Rejected explicitly:
- unknown root, series or point options;
- mixed chart types;
- point-level styling;
- mismatched category/data lengths;
- empty or non-finite data.

The adapter intentionally does not translate advanced ECharts features
(stacking, mark points/lines, toolbox, arbitrary axis formatters, multiple axes,
etc.). Those need a deliberate Tenun-native redesign, not a lossy field rename.

## Example

    final definition = LegacyChartConfigAdapter.toDefinition(
      id: 'weekly-revenue',
      title: 'Weekly revenue',
      chartType: 'line',
      legacyConfig: {
        'xAxis': {'data': ['Mon', 'Tue', 'Wed']},
        'series': [
          {'name': 'Revenue', 'data': [12, 18, 15]},
        ],
      },
    );

    final catalog = TenunChartCatalogAdapter(
      query: ({required limit}) async => [definition],
    );

New dashboard features should construct native Tenun JSON directly. The
adapter exists only to migrate simple legacy data safely.

## Deferred removal

Do not delete the old Syncfusion/fl_chart files in this milestone. First locate
all imports across the repository and downstream consumers, map advanced chart
behaviors, migrate those views to Tenun, and then remove the old dependencies
from the owning application manifests. A missing in-repository import is not
proof that downstream packages do not consume a public path.

## Validation

Package tests cover simple conversion, category labels, title mapping,
unsupported options, mismatched lengths, mixed types and non-finite values.
Run the dedicated Tenun Charts workflow before merging.
