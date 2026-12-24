import HTMLParser

/// What a generated referrer-policy page's markup holds, read with the HTML tokenizer: the
/// `content` of its `<meta name="referrer">`, and the text of its inline scripts in document
/// order.
struct ReferrerPolicyPageMarkup {
  /// The first `<meta name="referrer">`'s `content`, or nil.
  var metaReferrer: String?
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
        let value = { (name: String) in attributes.first { $0.name == name }?.value }
        if metaReferrer == nil, value("name")?.lowercased() == "referrer" {
          metaReferrer = value("content")
        }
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
}
