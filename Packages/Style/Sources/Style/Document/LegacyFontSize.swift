import DOM
import StyleOutput

/// A `font` element's `size` attribute as a presentational hint for `font-size`.
///
/// [HTML Standard, rendering, "Phrasing content"](https://html.spec.whatwg.org/multipage/rendering.html#phrasing-content-3):
/// "When a font element has a size attribute, the user agent is expected to use the following
/// steps, known as the rules for parsing a legacy font size, to treat the attribute as a
/// presentational hint setting the element's 'font-size' property".
enum LegacyFontSize {
  static func declarations(of element: NodeID, in dom: DOMTree) -> [CascadeDeclaration] {
    guard let text = dom.attribute(localName: "size", namespace: nil, of: element),
      let keyword = keyword(text)
    else { return [] }
    return [
      CascadeDeclaration(
        PropertyDeclaration(
          property: .physical(.fontSize), value: .specified(.fontSize(.absolute(keyword)))),
        isImportant: false)
    ]
  }

  /// The rules for parsing a legacy font size: leading ASCII white space, an optional `+` or
  /// `-`, then digits, anything after them ignored; a relative size counts from 3, and the
  /// result is clamped to 1 through 7. Nil when there is no digit.
  static func keyword(_ text: String) -> String? {
    var scalars = text.unicodeScalars.drop { [" ", "\t", "\n", "\u{0C}", "\r"].contains($0) }
    let sign = scalars.first.flatMap { ["+", "-"].contains($0) ? $0 : nil }
    if sign != nil { scalars = scalars.dropFirst() }
    let digits = scalars.prefix { ("0"..."9").contains($0) }
    guard !digits.isEmpty else { return nil }
    var value = 0
    for digit in digits {
      value = min(value * 10 + Int(digit.value - 48), 100)
    }
    switch sign {
    case "+": value += 3
    case "-": value = 3 - value
    default: break
    }
    return keywords[min(max(value, 1), 7) - 1]
  }

  private static let keywords = [
    "x-small", "small", "medium", "large", "x-large", "xx-large", "xxx-large",
  ]
}
