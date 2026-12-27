/// One entry of a coverage gap list: a feature upstream defines that the package does not
/// implement, and where that is tracked. A line of the list is the feature, a space, and either
/// an issue (`#3432`) or a support decision in the package's `decisions/`
/// (`decisions/not-supporting-zoom.md`).
public struct CoverageGap: Equatable, Sendable {
  /// Where a gap is tracked.
  public enum Reference: Equatable, Sendable {
    /// An issue in this repo, by number.
    case issue(Int)
    /// A support decision: a file in the package's `decisions/`, by its path from the package.
    case decision(String)
  }

  /// The feature, as the check names it.
  public var feature: String
  /// Where it is tracked, or nil when the line names neither an issue nor a decision.
  public var reference: Reference?

  public init(feature: String, reference: Reference?) {
    self.feature = feature
    self.reference = reference
  }

  /// The entry a line of a list states. A line whose last word is neither an issue nor a
  /// decision is all feature, with no reference.
  public init(line: String) {
    let words = line.split(separator: " ").map(String.init)
    guard words.count > 1, let last = words.last, let reference = Self.reference(last) else {
      self.init(feature: line, reference: nil)
      return
    }
    self.init(feature: words.dropLast().joined(separator: " "), reference: reference)
  }

  /// The line of a list that states this entry.
  public var line: String {
    switch reference {
    case .issue(let number): "\(feature) #\(number)"
    case .decision(let path): "\(feature) \(path)"
    case nil: feature
    }
  }

  private static func reference(_ word: String) -> Reference? {
    if word.first == "#", let number = Int(word.dropFirst()), number > 0 {
      return .issue(number)
    }
    if word.hasPrefix("decisions/"), word.hasSuffix(".md") {
      return .decision(word)
    }
    return nil
  }
}
