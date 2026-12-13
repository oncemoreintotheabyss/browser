/// A pseudo-element this package knows. This package only carries it: which
/// box or text it stands for is the Style package's business.
public enum PseudoElement: Sendable, Hashable {
  /// `::after`, and the legacy `:after`.
  case after
  /// `::before`, and the legacy `:before`.
  case before
  /// `::file-selector-button` (CSS Pseudo-Elements Level 4).
  case fileSelectorButton
  /// `::first-letter`, and the legacy `:first-letter`.
  case firstLetter
  /// `::first-line`, and the legacy `:first-line`.
  case firstLine
  /// `::marker`.
  case marker
  /// `::part(name ...)` (CSS Shadow Parts): an element of a shadow tree
  /// exposed with one of these part names. Matching it needs shadow trees,
  /// which no tree here has yet.
  case part([String])
  /// `::placeholder`.
  case placeholder
  /// `::selection`.
  case selection
  /// `::slotted(compound)` (CSS Scoping): an element slotted into a shadow
  /// tree's slot that matches the compound selector. Matching it needs
  /// shadow trees, which no tree here has yet.
  case slotted(CompoundSelector)
  /// An "unknown -webkit- pseudo-element" (Selectors Level 4, appendix B):
  /// any other name starting with `-webkit-`, kept in ASCII lowercase. It is
  /// valid, for compatibility, and matches nothing.
  case unknownWebKit(String)

  /// The name after the two colons.
  public var name: String {
    switch self {
    case .after: "after"
    case .before: "before"
    case .fileSelectorButton: "file-selector-button"
    case .firstLetter: "first-letter"
    case .firstLine: "first-line"
    case .marker: "marker"
    case .part: "part"
    case .placeholder: "placeholder"
    case .selection: "selection"
    case .slotted: "slotted"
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
  /// (section 3.6.3); after `::part()`, any pseudo-class that is not
  /// tree-structural and not `:has()`; after `::slotted()`, none.
  public var pseudoClasses: [PseudoClass]

  /// The pseudo-element of this one, after its pseudo-classes:
  /// `::before` in `::part(label)::before`. Only `::part()` and
  /// `::slotted()` have one, and nothing follows it.
  public var subPseudoElement: PseudoElement?

  public init(
    pseudoElement: PseudoElement,
    pseudoClasses: [PseudoClass] = [],
    subPseudoElement: PseudoElement? = nil
  ) {
    self.pseudoElement = pseudoElement
    self.pseudoClasses = pseudoClasses
    self.subPseudoElement = subPseudoElement
  }
}
