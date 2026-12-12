/// Generic lifecycle state for a project.
///
/// Delivery health (on-track/at-risk/blocked) is deliberately separate from
/// lifecycle: a project can be active and at risk at the same time.
enum ProjectStatus {
  proposed,
  planned,
  active,
  onHold,
  completed,
  cancelled,
  archived,
}
