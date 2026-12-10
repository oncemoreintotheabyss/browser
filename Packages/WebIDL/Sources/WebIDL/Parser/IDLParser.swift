/// Parses an IDL fragment.
///
/// ```swift
/// let fragment = IDLParser(source: text, sourceName: "dom.idl").parse()
/// ```
///
/// It follows the specification's LL(1) grammar production by production, starting with
/// `Definitions`. After a syntax error it records the error, skips to the end of the member it
/// was in, or of the definition outside a member, and goes on, so one parse reports an error in
/// each broken member and keeps the rest of its definition.
/// https://webidl.spec.whatwg.org/#idl-grammar
public struct IDLParser: Sendable {
  public var source: String
  public var sourceName: String

  public init(source: String, sourceName: String) {
    self.source = source
    self.sourceName = sourceName
  }

  public func parse() -> IDLFragment {
    let tokens = Lexer(source: source, sourceName: sourceName).tokens()
    var parser = GrammarParser(tokens: tokens)
    let definitions = parser.parseDefinitions()
    return IDLFragment(
      sourceName: sourceName,
      definitions: definitions,
      diagnostics: parser.diagnostics
    )
  }
}
