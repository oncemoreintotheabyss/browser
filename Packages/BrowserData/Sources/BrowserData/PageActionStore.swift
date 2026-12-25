public import Foundation

/// Where page actions that nothing else records are remembered, such as a
/// page being flagged, one page (its exact URL) at a time.
///
/// An action is named by the identifier the interface gives it.
public protocol PageActionStore: Sendable {
  /// Every page with an action on, and which are.
  func pageActions() async throws -> [URL: Set<String>]

  /// Remembers that `action` is on for the page at `url`, or forgets it.
  func setPageAction(_ action: String, isOn: Bool, forPageAt url: URL) async throws
}
