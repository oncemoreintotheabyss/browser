/// A terminal symbol of the IDL grammar.
///
/// https://webidl.spec.whatwg.org/#idl-grammar
public struct Token: Sendable, Hashable {
  public enum Kind: String, Sendable, Codable {
    /// Matched by the `decimal` regular expression.
    case decimal

    /// The end of the input.
    case endOfFile

    /// Matched by the `identifier` regular expression and not a terminal symbol of the grammar.
    case identifier

    /// Matched by the `integer` regular expression.
    case integer

    /// Matched by the `other` regular expression and not a terminal symbol of the grammar.
    case other

    /// Matched by the `string` regular expression.
    case string

    /// One of the terminal symbols written literally in the grammar: a keyword such as
    /// `interface`, or punctuation such as `(` and `...`.
    case symbol
  }

  public var kind: Kind

  /// The matched text, exactly as in the source.
  public var text: String

  public var location: SourceLocation

  public init(kind: Kind, text: String, location: SourceLocation) {
    self.kind = kind
    self.text = text
    self.location = location
  }

  /// Whether this is the terminal symbol written `symbol` in the grammar.
  public func isSymbol(_ symbol: String) -> Bool { kind == .symbol && text == symbol }
}
