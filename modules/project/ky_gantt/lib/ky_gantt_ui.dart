/// Public presentation entry points for the KY Gantt feature.
///
/// Hosts that need only schedule value types and host ports should import
/// [ky_gantt.dart]. Hosts composing the chart/dashboard UI can import this
/// library without depending on Gantt's internal file layout.
library ky_gantt_ui;

export 'gantt/screens/gantt_dashboard_screen.dart' show GanttDashboardScreen;
export 'gantt/screens/gantt_screen.dart' show GanttChartScreen;
export 'gantt/widgets/gantt_schedule_activity_panel.dart'
    show GanttScheduleActivityPanel;
