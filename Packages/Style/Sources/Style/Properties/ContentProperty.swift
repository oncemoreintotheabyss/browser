import CSSParser

/// `content`: CSS Generated Content 3, section 1.
///
/// `normal | none | <content-list> [ / <string>+ ]?`, where the list items
/// supported are strings, `attr()` with an attribute name, and the four
/// quote keywords. Images, counters, `leader()`, and `contents` are not,
/// so a declaration using them is invalid here. The alternative text after
/// `/` is matched and dropped: it is for speech, not rendering.
enum ContentProperty {
  static let definition = PropertyDefinition(longhands: [.content]) { cursor in
    parse(&cursor).map { [.specified(.content($0))] }
  }

  static func parse(_ cursor: inout ValueCursor) -> GeneratedContent? {
    if cursor.consumeKeyword("none") { return GeneratedContent.none }
    if cursor.consumeKeyword("normal") { return .normal }
    var items: [GeneratedContent.Item] = []
    while let item = cursor.attempt(contentItem) {
      items.append(item)
    }
    guard !items.isEmpty else { return nil }
    if cursor.consumeDelimiter("/") {
      var alternativeCount = 0
      while case .string = cursor.next?.tokenKind {
        _ = cursor.consume()
        alternativeCount += 1
      }
      guard alternativeCount > 0 else { return nil }
    }
    return .items(items)
  }

  private static func contentItem(_ cursor: inout ValueCursor) -> GeneratedContent.Item? {
    switch cursor.consume() {
    case .token(let token):
      switch token.kind {
      case .string(let text): return .string(text)
      case .identifier(let name):
        switch name.lowercased() {
        case "close-quote": return .closeQuote
        case "no-close-quote": return .noCloseQuote
        case "no-open-quote": return .noOpenQuote
        case "open-quote": return .openQuote
        default: return nil
        }
      default: return nil
      }
    case .function(let function) where function.name.lowercased() == "attr":
      var arguments = ValueCursor(function.value)
      guard case .identifier(let name) = arguments.consume()?.tokenKind, arguments.isAtEnd else {
        return nil
      }
      return .attribute(name)
    default:
      return nil
    }
  }
}
