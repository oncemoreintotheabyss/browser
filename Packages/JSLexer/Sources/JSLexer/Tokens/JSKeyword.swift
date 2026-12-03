/// The words the syntactic grammar treats specially. The raw value is the source text.
///
/// The lexical grammar has no keywords, only `IdentifierName`. Whether a word is reserved depends on
/// where it appears, on strict mode, and on the goal symbol, so the lexer only labels it.
public enum JSKeyword: String, Sendable, CaseIterable {
  // The case names are the keywords themselves, and some keywords are two letters long.
  // swiftlint:disable identifier_name
  case `as`
  case async
  case await
  case `break`
  case `case`
  case `catch`
  case `class`
  case const
  case `continue`
  case debugger
  case `default`
  case delete
  case `do`
  case `else`
  case `enum`
  case export
  case extends
  case `false`
  case finally
  case `for`
  case from
  case function
  case get
  case `if`
  case implements
  case `import`
  case `in`
  case instanceof
  case interface
  case `let`
  case meta
  case new
  case null
  case of
  case package
  case `private`
  case protected
  case `public`
  case `return`
  case set
  case `static`
  case `super`
  case `switch`
  case target
  case this
  case `throw`
  case `true`
  case `try`
  case typeof
  case using
  case `var`
  case void
  case `while`
  case with
  case yield
  // swiftlint:enable identifier_name

  /// How strongly the word is reserved.
  public enum Reservation: Sendable, Hashable {
    /// A `ReservedWord`: never an identifier. (`await` and `yield` are in the `ReservedWord` production
    /// but are identifiers in some contexts, so they are `contextual` here.)
    case always

    /// Has a meaning in some syntactic positions and is an ordinary identifier elsewhere.
    case contextual

    /// An identifier in sloppy mode, reserved in strict mode code.
    case strictMode
  }

  private static let byName = Dictionary(uniqueKeysWithValues: allCases.map { ($0.rawValue, $0) })

  /// The keyword spelled exactly `name`, or `nil`.
  public init?(name: String) {
    guard name.utf8.count <= 10, let keyword = Self.byName[name] else { return nil }
    self = keyword
  }

  public var reservation: Reservation {
    switch self {
    case .as, .async, .await, .from, .get, .meta, .of, .set, .target, .using, .yield:
      .contextual
    case .implements, .interface, .let, .package, .private, .protected, .public, .static:
      .strictMode
    default:
      .always
    }
  }
}
