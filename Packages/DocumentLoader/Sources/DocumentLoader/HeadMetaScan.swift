import HTMLParser
import TextEncoding

/// Which `meta` can change a tentative encoding once the prescan is over: the first one that
/// declares an encoding while the parser is still in the document's `head`, as WebKit and
/// Blink do and as whatwg/html#6962 proposes, rather than any `meta` the tree builder ever
/// meets, as the standard says.
///
/// The text is tokenized with the tree builder's raw text switches, so a `meta` inside
/// `script`, `style`, `title`, `textarea`, and the like is text. The head ends at a start tag
/// the "in head" insertion mode does not take, and at `template`, which it does take but
/// #6962 stops at; at `</head>`, `</body>`, `</html>`, or `</br>`; and at text that is not
/// whitespace.
///
/// https://github.com/whatwg/html/issues/6962
struct HeadMetaScan {
  /// Start tags the "in head" insertion mode handles itself, and the two before it ignores.
  private static let headStartTags: Set<String> = [
    "base", "basefont", "bgsound", "head", "html", "link", "meta", "noframes", "noscript",
    "script", "style", "title",
  ]

  /// End tags that leave the head: "in head" pops it for these.
  private static let headEndingEndTags: Set<String> = ["body", "br", "head", "html"]

  private var tokenizer: HTMLTokenizer
  private let isScriptingEnabled: Bool

  /// Whether the tokenizer is in the text of a `script`, `style`, `title`, and the like, whose
  /// characters are the element's and do not end the head. Only that element's end tag ends it.
  private var isInText = false

  /// The encoding declared by the first `meta` in the head of `text`, or `nil`.
  static func encoding(in text: String, isScriptingEnabled: Bool) -> Encoding? {
    var scan = HeadMetaScan(tokenizer: HTMLTokenizer(text), isScriptingEnabled: isScriptingEnabled)
    return scan.run()
  }

  private mutating func run() -> Encoding? {
    while let token = tokenizer.nextToken() {
      switch token {
      case .character(let scalar):
        guard isInText || Self.isWhitespace(scalar) else { return nil }
      case .endTag(let name):
        guard !Self.headEndingEndTags.contains(name) else { return nil }
        isInText = false
      case .endOfFile:
        return nil
      case .startTag(let name, let attributes, _):
        guard Self.headStartTags.contains(name) else { return nil }
        if name == "meta", let encoding = Self.declaredEncoding(of: attributes) {
          return encoding
        }
        switchState(after: name)
      case .comment, .doctype, .processingInstruction:
        continue
      }
    }
    return nil
  }

  /// The tokenizer states the tree builder switches to after these start tags in the head.
  private mutating func switchState(after name: String) {
    switch name {
    case "noframes", "style": tokenizer.switchState(to: .rawtext)
    case "noscript" where isScriptingEnabled: tokenizer.switchState(to: .rawtext)
    case "script": tokenizer.switchState(to: .scriptData)
    case "title": tokenizer.switchState(to: .rcdata)
    default: return
    }
    isInText = true
  }

  private static func declaredEncoding(of attributes: [HTMLAttribute]) -> Encoding? {
    MetaDeclaration.declaredEncoding(attribute: { name in
      attributes.first { $0.name == name }?.value
    })
  }

  /// The whitespace "in head" inserts as text: tab, line feed, form feed, carriage return,
  /// and space.
  private static func isWhitespace(_ scalar: Unicode.Scalar) -> Bool {
    ["\t", "\n", "\u{0C}", "\r", " "].contains(scalar)
  }
}
