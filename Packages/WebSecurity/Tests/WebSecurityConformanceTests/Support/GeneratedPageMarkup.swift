import HTMLParser

/// What a generated security-features page's markup holds, read with the HTML tokenizer: the
/// `Content-Security-Policy` its `<meta http-equiv>` delivers, and the text of its inline
/// scripts in document order.
struct GeneratedPageMarkup {
  /// The first `<meta http-equiv="Content-Security-Policy">`'s `content`, or nil.
  var metaPolicy: String?
  var inlineScripts: [String] = []

  init(markup: String) {
    var tokenizer = HTMLTokenizer(markup)
    var inlineScript: String?
    while let token = tokenizer.nextToken() {
      switch token {
      case .startTag("script", let attributes, _):
        tokenizer.switchState(to: .scriptData)
        let isInline = !attributes.contains { $0.name == "src" }
        inlineScript = isInline ? "" : nil
      case .startTag("meta", let attributes, _):
        readMeta(attributes)
      case .character(let scalar):
        inlineScript?.unicodeScalars.append(scalar)
      case .endTag("script"):
        if let source = inlineScript { inlineScripts.append(source) }
        inlineScript = nil
      default:
        continue
      }
    }
  }

  private mutating func readMeta(_ attributes: [HTMLAttribute]) {
    let value = { (name: String) in attributes.first { $0.name == name }?.value }
    guard metaPolicy == nil,
      value("http-equiv")?.lowercased() == "content-security-policy"
    else { return }

    metaPolicy = value("content")
  }
}
