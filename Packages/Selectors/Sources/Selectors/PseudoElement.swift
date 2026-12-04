/// A pseudo-element this package knows. This package only carries it: which
/// box or text it stands for is the Style package's business.
public enum PseudoElement: Sendable, Hashable {
  /// `::after`, and the legacy `:after`.
  case after
  /// `::before`, and the legacy `:before`.
  case before
  /// `::first-letter`, and the legacy `:first-letter`.
  case firstLetter
  /// `::first-line`, and the legacy `:first-line`.
  case firstLine
  /// `::marker`.
  case marker
  /// `::placeholder`.
  case placeholder
  /// `::selection`.
  case selection
  /// An "unknown -webkit- pseudo-element" (Selectors Level 4, appendix B):
  /// any other name starting with `-webkit-`, kept in ASCII lowercase. It is
  /// valid, for compatibility, and matches nothing.
  case unknownWebKit(String)

  /// The name after the two colons.
  public var name: String {
    switch self {
    case .after: "after"
    case .before: "before"
    case .firstLetter: "first-letter"
    case .firstLine: "first-line"
    case .marker: "marker"
    case .placeholder: "placeholder"
    case .selection: "selection"
    case .unknownWebKit(let name): name
    }
  }
}

/// A pseudo-element in a selector with the pseudo-classes written after it:
/// the `<pseudo-compound-selector>` of the grammar. `::selection:hover` is
/// the selection only while it is hovered.
public struct PseudoElementSelector: Sendable, Hashable {
  public var pseudoElement: PseudoElement

  /// The pseudo-classes after the pseudo-element. Only user action
  /// pseudo-classes and logical combinations of them are valid there
  /// (section 3.6.3).
  public var pseudoClasses: [PseudoClass]

  public init(pseudoElement: PseudoElement, pseudoClasses: [PseudoClass] = []) {
    self.pseudoElement = pseudoElement
    self.pseudoClasses = pseudoClasses
  }
}
