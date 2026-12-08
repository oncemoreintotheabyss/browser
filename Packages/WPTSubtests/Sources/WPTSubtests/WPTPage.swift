import HTMLParser

/// What a test page's markup says about running it: its scripts in document order, whether it
/// loads testharness.js, and whether it names a reference page.
struct WPTPage {
  enum Script: Equatable {
    case external(String)
    case inline(String)
  }

  var scripts: [Script] = []
  var hasHarness = false
  var hasReference = false

  /// Elements whose contents the tokenizer reads as text, and the state it reads them in, as
  /// tree construction would switch it.
  private static let textStates: [String: HTMLTokenizerState] = [
    "iframe": .rawtext,
    "noembed": .rawtext,
    "noframes": .rawtext,
    "plaintext": .plaintext,
    "script": .scriptData,
    "style": .rawtext,
    "textarea": .rcdata,
    "title": .rcdata,
    "xmp": .rawtext,
  ]

  init(markup: String) {
    var tokenizer = HTMLTokenizer(markup)
    var inlineScript: String?
    while let token = tokenizer.nextToken() {
      switch token {
      case .startTag(let name, let attributes, _):
        if let state = Self.textStates[name] { tokenizer.switchState(to: state) }
        inlineScript = startTag(name, attributes: attributes)
      case .character(let scalar):
        inlineScript?.unicodeScalars.append(scalar)
      case .endTag("script"):
        if let source = inlineScript { scripts.append(.inline(source)) }
        inlineScript = nil
      default:
        continue
      }
    }
  }

  /// Takes note of a start tag, and returns an empty script to collect the text of an inline
  /// script into.
  private mutating func startTag(_ name: String, attributes: [HTMLAttribute]) -> String? {
    let value = { (attribute: String) in attributes.first { $0.name == attribute }?.value }
    switch name {
    case "link":
      let relations = (value("rel") ?? "").lowercased().split(separator: " ")
      if relations.contains("match") || relations.contains("mismatch") { hasReference = true }
      return nil
    case "script":
      guard let source = value("src") else { return "" }
      if source.hasSuffix("/resources/testharness.js") { hasHarness = true }
      scripts.append(.external(source))
      return nil
    default:
      return nil
    }
  }
}

extension WPTTestFile {
  func page() throws -> WPTPage {
    WPTPage(markup: try text(path))
  }
}
