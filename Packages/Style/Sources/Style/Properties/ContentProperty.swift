import CSSParser
import Infra
import StyleOutput

/// `content`: CSS Generated Content 3, section 1.
///
/// `normal | none | <content-list> [ / <string>+ ]?`, where the list items
/// supported are strings, `attr()` with an attribute name, `counter()`,
/// `counters()`, and the four quote keywords. Images, `leader()`, and
/// `contents` are not,
/// so a declaration using them is invalid here. The alternative text after
/// `/` is kept for `getComputedStyle()`: it is for speech, not rendering.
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
    var alternativeText: [String] = []
    if cursor.consumeDelimiter("/") {
      while case .string(let text) = cursor.next?.tokenKind {
        _ = cursor.consume()
        alternativeText.append(text)
      }
      guard !alternativeText.isEmpty else { return nil }
    }
    return .items(items, alternativeText: alternativeText)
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
    case .function(let function) where function.name.asciiLowercased() == "counter":
      return counter(function.value, hasSeparator: false)
    case .function(let function) where function.name.asciiLowercased() == "counters":
      return counter(function.value, hasSeparator: true)
    default:
      return nil
    }
  }

  /// `counter( <counter-name>, <counter-style>? )` and `counters(
  /// <counter-name>, <string>, <counter-style>? )`: CSS Lists 3, section
  /// 4.7. The style defaults to `decimal`; only named counter styles are
  /// supported, not `symbols()`.
  private static func counter(_ values: [CSSComponentValue], hasSeparator: Bool)
    -> GeneratedContent.Item?
  {
    var arguments = ValueCursor(values)
    guard case .identifier(let identifier) = arguments.consume()?.tokenKind,
      let name = CounterProperties.counterName(identifier)
    else { return nil }
    var separator = ""
    if hasSeparator {
      guard arguments.consumeComma(), case .string(let text) = arguments.consume()?.tokenKind
      else { return nil }
      separator = text
    }
    var style = "decimal"
    if arguments.consumeComma() {
      // `none` "inserts nothing" (section 4.7's example, from CSS 2).
      switch ListStyleProperties.type(&arguments) {
      case .counterStyle(let named)?: style = named
      case ListStyleType.none?: style = "none"
      default: return nil
      }
    }
    guard arguments.isAtEnd else { return nil }
    return hasSeparator
      ? .counters(name: name, separator: separator, style: style)
      : .counter(name: name, style: style)
  }
}
