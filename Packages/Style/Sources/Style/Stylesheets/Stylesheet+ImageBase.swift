import StyleOutput

extension Stylesheet {
  /// Marks every image URL in the stylesheet's declarations as relative to
  /// `url`, the stylesheet's own URL.
  ///
  /// [CSS Values 4, section 4.5](https://drafts.csswg.org/css-values-4/#relative-urls):
  /// "relative URLs are resolved to absolute URLs based on the base URL of
  /// the style sheet". A `style` element's and a `style` attribute's are
  /// the document's, which is left as nil. An image inside a custom
  /// property is parsed again where `var()` is used, and resolves against
  /// the document.
  mutating func relativeImages(to url: String) {
    for index in items.indices {
      guard case .styleRule(var rule) = items[index] else { continue }
      for declaration in rule.declarations.indices {
        guard
          case .specified(.backgroundLayers(let values)) =
            rule.declarations[declaration].declaration.value
        else { continue }
        rule.declarations[declaration].declaration.value = .specified(
          .backgroundLayers(values.map { Self.relative($0, to: url) }))
      }
      items[index] = .styleRule(rule)
    }
  }

  private static func relative(_ value: BackgroundLayerValue, to url: String)
    -> BackgroundLayerValue
  {
    guard case .image(.url(var reference)) = value, reference.baseURL == nil else { return value }
    reference.baseURL = url
    return .image(.url(reference))
  }
}
