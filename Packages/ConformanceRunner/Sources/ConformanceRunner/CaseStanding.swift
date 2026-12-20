/// How a case stands upstream when it differs from its row's spec: behavior not in a standard
/// yet. The record counts these cases apart, so that the report can give conformance to the
/// standard without them.
public enum CaseStanding: String, CaseIterable, Codable, Sendable {
  /// A proposal not yet part of the standard, such as a test262 feature below stage 4, or a
  /// test in test262's `staging/`.
  case proposal
  /// Behavior web-platform-tests marks as not yet in a standard: a file with `.tentative.` in
  /// its name, or a file in a `tentative` folder.
  case tentative

  /// The standing web-platform-tests gives a file or folder by its path, or nil for one it does
  /// not mark.
  public init?(webPlatformTestPath path: String) {
    let components = path.split(separator: "/")
    let isTentative =
      components.contains("tentative")
      || components.last.map { $0.contains(".tentative.") } == true
    guard isTentative else { return nil }
    self = .tentative
  }
}
