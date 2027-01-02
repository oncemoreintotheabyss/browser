import DOM
import StyleOutput

/// Embedded content's `width` and `height` attributes as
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
/// On the elements whose attributes also "map to the aspect-ratio property
/// (using dimension rules)", both together are a hint of `auto w / h`, which
/// keeps an image's place until it has loaded.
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

  /// `aspect-ratio: auto w / h` from two attributes that are both numbers.
  static func aspectRatio(of element: NodeID, in dom: DOMTree) -> [CascadeDeclaration] {
    guard let width = pixels("width", of: element, in: dom),
      let height = pixels("height", of: element, in: dom)
    else { return [] }
    return [aspectRatio(width: width, height: height)]
  }

  static func aspectRatio(width: Double, height: Double) -> CascadeDeclaration {
    CascadeDeclaration(
      PropertyDeclaration(
        property: .physical(.aspectRatio),
        value: .specified(.aspectRatio(.autoOr(width: width, height: height)))),
      isImportant: false)
  }

  /// A dimension attribute's value, or nil for a percentage or an error.
  private static func pixels(_ name: String, of element: NodeID, in dom: DOMTree) -> Double? {
    guard let text = dom.attribute(localName: name, namespace: nil, of: element),
      let length = dimension(text), length.percentage == nil
    else { return nil }
    return length.terms.first?.value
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
