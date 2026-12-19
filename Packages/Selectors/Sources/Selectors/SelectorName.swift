import Infra

/// A name written in a selector that documents compare in one of two ways:
/// an element's local name, or an attribute's.
///
/// Selectors Level 4, section 3.7: names are matched exactly unless the
/// document language says otherwise. HTML does: for an HTML element in an
/// HTML document the name in the selector is made ASCII lowercase first.
/// Both forms are kept so that matching never has to fold case.
public struct SelectorName: Sendable, Hashable {
  /// The name as the selector wrote it, with escapes resolved.
  public let name: String

  /// ``name`` with its ASCII uppercase letters made lowercase.
  public let asciiLowercaseName: String

  public init(_ name: String) {
    self.name = name
    asciiLowercaseName = name.asciiLowercased()
  }
}
