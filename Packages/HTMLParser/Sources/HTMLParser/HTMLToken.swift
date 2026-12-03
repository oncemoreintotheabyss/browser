/// One token produced by ``HTMLTokenizer``.
///
/// These are the tokens of the WHATWG HTML tokenizer
/// (https://html.spec.whatwg.org/multipage/parsing.html#tokenization).
/// Tag names, attribute names, and DOCTYPE names are already ASCII-lowercased.
public enum HTMLToken: Equatable, Sendable {
  /// One code point of text. Adjacent text arrives as consecutive tokens, one per code point,
  /// because tree construction treats whitespace, U+0000, and other code points differently.
  case character(Unicode.Scalar)

  /// A comment, without its `<!--` and `-->` delimiters.
  case comment(String)

  /// A DOCTYPE.
  case doctype(HTMLDoctype)

  /// The end of the input. It is the last token, and is produced exactly once.
  case endOfFile

  /// An end tag. Attributes and a trailing solidus on an end tag are parse errors and are
  /// dropped, so only the name is carried.
  case endTag(name: String)

  /// A processing instruction: `<?target data>` or `<?target data?>`.
  case processingInstruction(target: String, data: String)

  /// A start tag. Attributes are in source order and their names are unique.
  case startTag(name: String, attributes: [HTMLAttribute], isSelfClosing: Bool)
}
