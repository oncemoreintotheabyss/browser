import DOM
import Infra
import StyleOutput

/// The presentational hints of images and other embedded content: `align`,
/// `hspace`, `vspace`, `border`, an `iframe`'s `frameborder`, and the
/// dimension attributes (``ImageDimensions``), which give some of them an
/// `aspect-ratio` too.
///
/// [HTML Standard, section 15.4.3](https://html.spec.whatwg.org/multipage/rendering.html#attributes-for-embedded-content-and-images)
enum EmbeddedHints {
  static func declarations(of element: NodeID, in dom: DOMTree) -> [CascadeDeclaration] {
    let dimensions = ImageDimensions.declarations(of: element, in: dom)
    let ratio = ImageDimensions.aspectRatio(of: element, in: dom)
    switch dom.localName(of: element) {
    case "canvas":
      return canvasRatio(element, in: dom)
    case "embed":
      return dimensions + alignment(of: element, in: dom) + spacing(of: element, in: dom)
    case "iframe":
      return dimensions + alignment(of: element, in: dom) + frameBorder(of: element, in: dom)
    case "img":
      return dimensions + ratio + image(element, in: dom)
    case "input":
      // "input elements whose type attribute is in the Image Button state"
      let type = dom.attribute(localName: "type", namespace: nil, of: element)
      return type?.asciiLowercased() == "image" ? dimensions + ratio + image(element, in: dom) : []
    case "object":
      return dimensions + image(element, in: dom)
    case "video":
      return dimensions + ratio
    default:
      return []
    }
  }

  /// A `canvas`'s `width` and `height` "map to the aspect-ratio property", both parsed as
  /// non-negative integers.
  private static func canvasRatio(_ canvas: NodeID, in dom: DOMTree) -> [CascadeDeclaration] {
    let sides = ["width", "height"].compactMap {
      dom.attribute(localName: $0, namespace: nil, of: canvas).flatMap(NonNegativeInteger.parse)
    }
    guard sides.count == 2 else { return [] }
    return [ImageDimensions.aspectRatio(width: Double(sides[0]), height: Double(sides[1]))]
  }

  private static func image(_ element: NodeID, in dom: DOMTree) -> [CascadeDeclaration] {
    alignment(of: element, in: dom) + spacing(of: element, in: dom)
      + border(of: element, in: dom)
  }

  /// `align`: a side to float to, or a `vertical-align`.
  ///
  /// `center` and `middle` are to align "the vertical middle of the element
  /// with the parent element's baseline", which no CSS value does:
  /// `vertical-align: middle` puts it half an x-height higher.
  private static func alignment(of element: NodeID, in dom: DOMTree) -> [CascadeDeclaration] {
    switch dom.attribute(localName: "align", namespace: nil, of: element)?.asciiLowercased() {
    case "left": [declaration(.float, .keyword("left"))]
    case "right": [declaration(.float, .keyword("right"))]
    case "abscenter", "absmiddle", "center", "middle": verticalAlign(baseline: "middle")
    case "baseline": verticalAlign()
    case "bottom": verticalAlign(shift: "bottom")
    case "texttop": verticalAlign(baseline: "text-top")
    case "top": verticalAlign(shift: "top")
    default: []
    }
  }

  /// `vertical-align`'s longhands.
  private static func verticalAlign(baseline: String = "baseline", shift: String? = nil)
    -> [CascadeDeclaration]
  {
    [
      declaration(.alignmentBaseline, .keyword(baseline)),
      declaration(
        .baselineShift, shift.map(SpecifiedValue.keyword) ?? .length(SpecifiedLength(0, .pixels))),
    ]
  }

  /// `hspace` and `vspace`, which map "to the dimension properties" of the
  /// margins.
  private static func spacing(of element: NodeID, in dom: DOMTree) -> [CascadeDeclaration] {
    let sides: [(String, [StyleProperty])] = [
      ("hspace", [.marginLeft, .marginRight]), ("vspace", [.marginBottom, .marginTop]),
    ]
    return sides.flatMap { name, properties -> [CascadeDeclaration] in
      guard let text = dom.attribute(localName: name, namespace: nil, of: element),
        let length = ImageDimensions.dimension(text)
      else { return [] }
      return properties.map { declaration($0, .length(length)) }
    }
  }

  /// A `border` greater than zero, as a solid border that wide.
  private static func border(of element: NodeID, in dom: DOMTree) -> [CascadeDeclaration] {
    guard let text = dom.attribute(localName: "border", namespace: nil, of: element),
      let width = NonNegativeInteger.parse(text), width > 0
    else { return [] }
    return borderWidths.map {
      declaration($0, .length(SpecifiedLength(Double(width), .pixels)))
    } + borderStyles.map { declaration($0, .keyword("solid")) }
  }

  /// A `frameborder` that is zero or not an integer takes the border away.
  private static func frameBorder(of iframe: NodeID, in dom: DOMTree) -> [CascadeDeclaration] {
    guard let text = dom.attribute(localName: "frameborder", namespace: nil, of: iframe),
      PresentationalHints.integer(text) ?? 0 == 0
    else { return [] }
    return borderWidths.map { declaration($0, .length(SpecifiedLength(0, .pixels))) }
  }

  private static let borderStyles: [StyleProperty] = [
    .borderBottomStyle, .borderLeftStyle, .borderRightStyle, .borderTopStyle,
  ]
  private static let borderWidths: [StyleProperty] = [
    .borderBottomWidth, .borderLeftWidth, .borderRightWidth, .borderTopWidth,
  ]

  private static func declaration(_ property: StyleProperty, _ value: SpecifiedValue)
    -> CascadeDeclaration
  {
    CascadeDeclaration(
      PropertyDeclaration(property: .physical(property), value: .specified(value)),
      isImportant: false)
  }
}
