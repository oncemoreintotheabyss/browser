/// Intl.ListFormat's formatting: a list's items joined by a locale's CLDR
/// list patterns for a type and style.
public struct ListFormat: Sendable {
  /// The data locale, without a Unicode extension.
  public let locale: String
  public let type: ListFormatType
  public let style: ListFormatStyle

  public init(locale: String, type: ListFormatType, style: ListFormatStyle) {
    self.locale = locale
    self.type = type
    self.style = style
  }

  /// CreatePartsFromList ( listFormat, list ): the items as `element`
  /// parts, joined by the `2` pattern for two, and for more by the `start`
  /// pattern, a `middle` pattern for each item after the second, and the
  /// `end` pattern.
  ///
  /// ECMA-402 section 13.5.2: <https://tc39.es/ecma402/#sec-createpartsfromlist>
  public func parts(of list: [String]) -> [ListFormatPart] {
    let elements = list.map { [ListFormatPart(type: .element, value: $0)] }
    guard elements.count > 1 else { return elements.first ?? [] }
    if elements.count == 2 {
      return Self.fill(pattern("2"), elements[0], elements[1])
    }
    var parts = Self.fill(
      pattern("end"), elements[elements.count - 2], elements[elements.count - 1])
    for index in stride(from: elements.count - 3, through: 1, by: -1) {
      parts = Self.fill(pattern("middle"), elements[index], parts)
    }
    return Self.fill(pattern("start"), elements[0], parts)
  }

  private func pattern(_ field: String) -> String {
    ListPatternData.standard.pattern(
      locale: locale, kind: type.patternName + style.patternSuffix, field: field)
  }

  /// A pattern's text as literal parts, with the parts of `first` for its
  /// `{0}` and of `second` for its `{1}`, and no empty literals.
  static func fill(_ pattern: String, _ first: [ListFormatPart], _ second: [ListFormatPart])
    -> [ListFormatPart]
  {
    var parts: [ListFormatPart] = []
    var rest = Substring(pattern)
    while let placeholder = nextPlaceholder(in: rest) {
      appendLiteral(String(rest[..<placeholder.lowerBound]), to: &parts)
      parts += rest[placeholder] == "{0}" ? first : second
      rest = rest[placeholder.upperBound...]
    }
    appendLiteral(String(rest), to: &parts)
    return parts
  }

  /// Where the first `{0}` or `{1}` of a pattern's text is, or nil.
  private static func nextPlaceholder(in text: Substring) -> Range<Substring.Index>? {
    [text.firstRange(of: "{0}"), text.firstRange(of: "{1}")].compactMap { $0 }
      .min { $0.lowerBound < $1.lowerBound }
  }

  private static func appendLiteral(_ text: String, to parts: inout [ListFormatPart]) {
    if !text.isEmpty { parts.append(ListFormatPart(type: .literal, value: text)) }
  }
}
