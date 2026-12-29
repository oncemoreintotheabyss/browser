import CSSParser

/// The computed values of the properties Style keeps for itself, `color-scheme` and
/// `content`, as `getComputedStyle()` writes them.
enum OwnPropertySerialization {
  /// `normal`, or the schemes in order with `only` last (CSS Color Adjust 1, section 2.1:
  /// the computed value is "the keyword normal, or ordered list of specified color scheme
  /// keywords").
  static func colorScheme(_ value: ColorSchemeValue) -> String {
    guard !value.schemes.isEmpty else { return "normal" }
    return (value.schemes + (value.isOnly ? ["only"] : [])).joined(separator: " ")
  }

  /// `normal`, `none`, or the list as specified, with its alternative text after ` / `
  /// (CSS Generated Content 3, section 1). A counter's style is left out when it is
  /// `decimal`, its default.
  static func content(_ value: GeneratedContent) -> String {
    switch value {
    case .none: return "none"
    case .normal: return "normal"
    case .items(let items, let alternativeText):
      let list = items.map(item).joined(separator: " ")
      guard !alternativeText.isEmpty else { return list }
      return list + " / " + alternativeText.map(CSSSerialization.string).joined(separator: " ")
    }
  }

  /// `auto`, or the page name as written (CSS Paged Media 3: "Computed value: specified
  /// value").
  static func page(_ value: PageName) -> String {
    switch value {
    case .auto: "auto"
    case .named(let name): CSSSerialization.identifier(name)
    }
  }

  private static func item(_ item: GeneratedContent.Item) -> String {
    switch item {
    case .attribute(let name): "attr(\(CSSSerialization.identifier(name)))"
    case .closeQuote: "close-quote"
    case .counter(let name, let style):
      "counter(\(CSSSerialization.identifier(name))\(counterStyle(style)))"
    case .counters(let name, let separator, let style):
      "counters(\(CSSSerialization.identifier(name)), \(CSSSerialization.string(separator))"
        + "\(counterStyle(style)))"
    case .noCloseQuote: "no-close-quote"
    case .noOpenQuote: "no-open-quote"
    case .openQuote: "open-quote"
    case .string(let text): CSSSerialization.string(text)
    }
  }

  private static func counterStyle(_ style: String) -> String {
    style == "decimal" ? "" : ", " + CSSSerialization.identifier(style)
  }
}
