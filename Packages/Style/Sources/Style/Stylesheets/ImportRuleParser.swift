import CSSParser

/// `@import [ <url> | <string> ] [ layer | layer(<layer-name>) ]?
/// [ supports( ... ) ]? <media-query-list>?`: CSS Cascading and
/// Inheritance 5, section 2. The `supports()` condition does not depend on
/// the document, so it is evaluated here.
enum ImportRuleParser {
  enum Layer {
    case anonymous
    case named(LayerName)
    case none
  }

  struct Parsed {
    var url: String
    var layer: Layer
    var media: MediaQueryList
    /// Whether the `supports()` condition, if any, holds: "If the
    /// conditions are not met, the @import rule ... is not loaded".
    var isSupported = true
  }

  static func parse(_ prelude: [CSSComponentValue]) -> Parsed? {
    var items = prelude.filter { !$0.isWhitespace }[...]
    guard let first = items.popFirst(), let url = url(first) else { return nil }
    var layer = Layer.none
    if let next = items.first {
      if case .identifier(let name) = next.tokenKind, name.lowercased() == "layer" {
        layer = .anonymous
        items.removeFirst()
      } else if case .function(let function) = next, function.name.lowercased() == "layer" {
        guard let name = LayerNameParser.parse(function.value) else { return nil }
        layer = .named(name)
        items.removeFirst()
      }
    }
    var isSupported = true
    if case .function(let function) = items.first, function.name.lowercased() == "supports" {
      guard let result = SupportsCondition.evaluateImportCondition(function.value) else {
        return nil
      }
      isSupported = result
      items.removeFirst()
    }
    return Parsed(
      url: url, layer: layer, media: MediaQueryParser.parseList(Array(items)),
      isSupported: isSupported)
  }

  private static func url(_ value: CSSComponentValue) -> String? {
    switch value {
    case .token(let token):
      switch token.kind {
      case .string(let url), .url(let url): return url
      default: return nil
      }
    case .function(let function) where function.name.lowercased() == "url":
      guard case .string(let url) = ValueCursor(function.value).next?.tokenKind else { return nil }
      return url
    default:
      return nil
    }
  }
}
