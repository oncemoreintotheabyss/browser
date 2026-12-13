import DOM
import StyleOutput

/// An `img` or `object` element's `width` and `height` attributes as
/// presentational hints.
///
/// [HTML Standard, section 15.4.3](https://html.spec.whatwg.org/multipage/rendering.html#attributes-for-embedded-content-and-images):
/// "The following elements are expected to treat their width and height
/// attributes as maps to the dimension properties: [...] img elements;
/// [...] object elements"; an
/// attribute that "maps to the dimension property" is parsed with "the
/// rules for parsing dimension values" and, if that "doesn't generate an
/// error or return nothing, the user agent is expected to use the parsed
/// dimension as the value for a presentational hint for properties with
/// the same name as the attribute, with a value of a CSS length or a
/// percentage".
///
/// Not yet: the `aspect-ratio` hint the same section asks for, since the
/// computed style has no `aspect-ratio`.
enum ImageDimensions {
  static func declarations(of element: NodeID, in dom: DOMTree) -> [CascadeDeclaration] {
    var declarations: [CascadeDeclaration] = []
    for (name, property) in [("height", StyleProperty.height), ("width", StyleProperty.width)] {
      guard let text = dom.attribute(localName: name, namespace: nil, of: element),
        let length = dimension(text)
      else { continue }
      declarations.append(
        CascadeDeclaration(
          PropertyDeclaration(property: .physical(property), value: .specified(.length(length))),
          isImportant: false))
    }
    return declarations
  }

  /// [The rules for parsing dimension values](https://html.spec.whatwg.org/multipage/common-microsyntaxes.html#rules-for-parsing-dimension-values):
  /// leading ASCII white space skipped, then digits, then an optional
  /// fraction, then an optional `%`; anything after is ignored. Nil for an
  /// error: no digit where the number starts.
  static func dimension(_ text: String) -> SpecifiedLength? {
    var scalars = text.unicodeScalars.drop { [" ", "\t", "\n", "\u{0C}", "\r"].contains($0) }
    let integer = String(String.UnicodeScalarView(scalars.prefix(while: isDigit)))
    guard !integer.isEmpty else { return nil }
    scalars = scalars.dropFirst(integer.unicodeScalars.count)
    var number = integer
    if scalars.first == "." {
      let fraction = String(String.UnicodeScalarView(scalars.dropFirst().prefix(while: isDigit)))
      if !fraction.isEmpty {
        number += "." + fraction
        scalars = scalars.dropFirst(1 + fraction.unicodeScalars.count)
      }
    }
    guard let value = Double(number) else { return nil }
    if scalars.first == "%" { return .percent(value) }
    return SpecifiedLength(value, .pixels)
  }

  private static func isDigit(_ scalar: Unicode.Scalar) -> Bool {
    ("0"..."9").contains(scalar)
  }
}
