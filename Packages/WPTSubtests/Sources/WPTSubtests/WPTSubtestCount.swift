/// The subtests one web-platform-tests file registers, in one global scope.
public struct WPTSubtestCount: Equatable, Sendable {
  /// The subtests' names, in the order they were registered. A reftest or other single test
  /// has one, its path.
  public var names: [String]

  /// Whether the count is the file's whole count. It is a lower bound instead when the file
  /// iterated over the stand-in DOM (which has no elements, so subtests built from markup are
  /// missed), ran a script that is not in the suite folder, failed at its top level, or left
  /// a promise test waiting for something the stand-in never does.
  public var isExact: Bool

  /// Why the count is a lower bound, for a person deciding what to fix. Empty when exact.
  public var reasons: [String]

  public var count: Int { names.count }

  public init(names: [String], isExact: Bool, reasons: [String] = []) {
    self.names = names
    self.isExact = isExact
    self.reasons = reasons
  }
}
