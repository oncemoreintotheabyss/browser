import WebURL

/// The navigation a page has under way.
struct PendingNavigation {
  /// Tells this navigation apart from earlier ones, whose results are
  /// dropped when they arrive late.
  let number: Int

  /// Where it is going, for the failure a stop reports.
  let url: WebURL

  let task: Task<Void, Never>
}
