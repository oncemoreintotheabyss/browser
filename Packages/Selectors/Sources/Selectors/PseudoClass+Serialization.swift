import CSSParser

extension PseudoClass {
  /// The colon, the name in lowercase, and the arguments when there are
  /// any.
  var serialization: String {
    if let arguments {
      ":\(name)(\(arguments))"
    } else {
      ":\(name)"
    }
  }

  /// The name after the colon.
  var name: String {
    switch self {
    case .customState: "state"
    case .dir: "dir"
    case .empty: "empty"
    case .firstChild: "first-child"
    case .firstOfType: "first-of-type"
    case .has: "has"
    case .heading: "heading"
    case .host: "host"
    case .hostContext: "host-context"
    case .matchesAny: "is"
    case .lang: "lang"
    case .lastChild: "last-child"
    case .lastOfType: "last-of-type"
    case .not: "not"
    case .nthChild: "nth-child"
    case .nthLastChild: "nth-last-child"
    case .nthLastOfType: "nth-last-of-type"
    case .nthOfType: "nth-of-type"
    case .onlyChild: "only-child"
    case .onlyOfType: "only-of-type"
    case .root: "root"
    case .scope: "scope"
    case .state(let state): state.rawValue
    case .where: "where"
    }
  }

  /// What is written between the parentheses, or `nil` for a pseudo-class
  /// that takes no arguments.
  private var arguments: String? {
    switch self {
    case .customState(let name):
      CSSSerialization.identifier(name)
    case .dir(let direction):
      CSSSerialization.identifier(direction)
    case .has(let selectors):
      selectors.map(\.serialization).joined(separator: ", ")
    case .heading(let levels):
      levels.map { $0.map(String.init).joined(separator: ", ") }
    case .host(let compound):
      compound?.serialization(beforePseudoElement: false)
    case .hostContext(let compound):
      compound.serialization(beforePseudoElement: false)
    case .matchesAny(let selectors), .not(let selectors), .where(let selectors):
      selectors.serialization
    case .lang(let ranges):
      ranges.map(Self.serialization(ofRange:)).joined(separator: ", ")
    case .nthChild(let anPlusB, let selectors), .nthLastChild(let anPlusB, let selectors):
      Self.serialization(anPlusB, matching: selectors)
    case .nthLastOfType(let anPlusB), .nthOfType(let anPlusB):
      CSSSerialization.anPlusB(anPlusB)
    default:
      nil
    }
  }

  /// The arguments of `:nth-child()`: the An+B and, when there is one, `of`
  /// and the selector list.
  private static func serialization(
    _ anPlusB: CSSAnPlusB,
    matching selectors: SelectorList?
  ) -> String {
    let index = CSSSerialization.anPlusB(anPlusB)
    return selectors.map { "\(index) of \($0.serialization)" } ?? index
  }

  /// A language range of `:lang()`: an identifier when it can be written as
  /// one without escapes, and otherwise a string.
  private static func serialization(ofRange range: String) -> String {
    let identifier = CSSSerialization.identifier(range)
    return identifier == range && !range.isEmpty ? identifier : CSSSerialization.string(range)
  }
}
