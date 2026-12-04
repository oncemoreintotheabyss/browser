import CSSParser

extension StylesheetReader {
  /// `@layer <layer-name>#;` names layers; `@layer <layer-name>? { }` puts
  /// rules in one, anonymous when it has no name. CSS Cascading and
  /// Inheritance 5, section 6.4.1. Names nest inside the enclosing layer
  /// (section 6.4.2).
  mutating func readLayer(_ rule: CSSAtRule, in context: Context) {
    let parent = context.layer?.segments ?? []
    guard let children = rule.childRules else {
      guard let names = LayerNameParser.parseList(rule.prelude) else { return }
      for name in names {
        appendLayer(LayerName(parent + name.segments), in: context)
      }
      return
    }
    isPastImports = true
    isPastNamespaces = true
    let segments: [LayerName.Segment]
    if rule.prelude.allSatisfy(\.isWhitespace) {
      segments = [.anonymous(nextAnonymousLayer())]
    } else {
      guard let name = LayerNameParser.parse(rule.prelude) else { return }
      segments = name.segments
    }
    let layer = LayerName(parent + segments)
    appendLayer(layer, in: context)
    var nested = context
    nested.layer = layer
    read(children, in: nested)
  }
}

/// `<layer-name> = <ident> [ '.' <ident> ]*`, with no white space between,
/// where no identifier is a CSS-wide keyword (CSS Cascading and
/// Inheritance 5, section 6.4.2).
enum LayerNameParser {
  static func parseList(_ values: [CSSComponentValue]) -> [LayerName]? {
    var names: [LayerName] = []
    for entry in values.split(separator: .comma, omittingEmptySubsequences: false) {
      guard let name = parse(Array(entry)) else { return nil }
      names.append(name)
    }
    return names.isEmpty ? nil : names
  }

  static func parse(_ values: [CSSComponentValue]) -> LayerName? {
    var items = values[...]
    while items.first?.isWhitespace == true { items.removeFirst() }
    while items.last?.isWhitespace == true { items.removeLast() }
    var segments: [LayerName.Segment] = []
    var expectsIdentifier = true
    for item in items {
      if expectsIdentifier {
        guard case .identifier(let name) = item.tokenKind,
          CSSWideKeyword(rawValue: name.lowercased()) == nil
        else { return nil }
        segments.append(.named(name))
      } else {
        guard item.tokenKind == .delimiter(".") else { return nil }
      }
      expectsIdentifier.toggle()
    }
    guard !segments.isEmpty, !expectsIdentifier else { return nil }
    return LayerName(segments)
  }
}
