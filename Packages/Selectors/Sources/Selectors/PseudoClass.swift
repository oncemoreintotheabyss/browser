import CSSParser

/// A pseudo-class this package knows. A name it does not know makes the
/// selector invalid (Selectors Level 4, section 3.9), so there is no case
/// for one.
public enum PseudoClass: Sendable, Hashable {
  // Tree-structural (section 13).

  /// `:empty`.
  case empty
  /// `:first-child`.
  case firstChild
  /// `:first-of-type`.
  case firstOfType
  /// `:last-child`.
  case lastChild
  /// `:last-of-type`.
  case lastOfType
  /// `:nth-child(An+B)` and `:nth-child(An+B of S)`: `matching` is S, the
  /// selectors a sibling has to match to be counted.
  case nthChild(CSSAnPlusB, matching: SelectorList?)
  /// `:nth-last-child(An+B)` and `:nth-last-child(An+B of S)`.
  case nthLastChild(CSSAnPlusB, matching: SelectorList?)
  /// `:nth-last-of-type(An+B)`.
  case nthLastOfType(CSSAnPlusB)
  /// `:nth-of-type(An+B)`.
  case nthOfType(CSSAnPlusB)
  /// `:only-child`.
  case onlyChild
  /// `:only-of-type`.
  case onlyOfType
  /// `:root`.
  case root

  // Logical combinations (section 4).

  /// `:has()`. Never empty: an empty or invalid argument makes the selector
  /// invalid.
  case has([RelativeSelector])
  /// `:is()`, the matches-any pseudo-class. The list is what is left of a
  /// forgiving selector list, so it may be empty, and then matches nothing.
  case matchesAny(SelectorList)
  /// `:not()`. Never empty.
  case not(SelectorList)
  /// `:where()`: as ``matchesAny(_:)``, with a specificity of zero.
  case `where`(SelectorList)

  // The rest.

  /// `:state()` (HTML Standard, section 4.16.3): a custom element's custom
  /// state, named as written, case-sensitively. Only the host knows it.
  case customState(String)
  /// `:dir()` (section 7.1) with its argument in ASCII lowercase. Anything
  /// other than `ltr` and `rtl` is valid and matches nothing.
  case dir(String)
  /// `:heading`, with `levels` `nil`, and `:heading(1, 2)` (HTML Standard,
  /// section 4.16.3; Selectors Level 5): a heading element, of one of the
  /// levels when they are given. A level no heading has is valid and
  /// matches nothing.
  case heading(levels: [Int]?)
  /// `:host`, with no compound selector, and `:host(compound)` (CSS
  /// Scoping): the shadow host, seen from inside its shadow tree. Matches
  /// nothing until trees here have shadow trees.
  case host(CompoundSelector?)
  /// `:host-context(compound)` (CSS Scoping): the shadow host, when it or
  /// an ancestor across shadow boundaries matches. Matches nothing until
  /// trees here have shadow trees.
  case hostContext(CompoundSelector)
  /// `:lang()` (section 7.2) with its language ranges.
  case lang([String])
  /// `:scope` (section 8.4).
  case scope
  /// A pseudo-class whose truth comes from the host.
  case state(ElementState)
}
