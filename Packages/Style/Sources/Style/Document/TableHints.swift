import DOM
import Infra
import StyleOutput

/// The presentational hints of tables and their parts that need parsing, and
/// so cannot be user-agent rules: `width`, `height`, `cellpadding`,
/// `cellspacing`, and `border`.
///
/// [HTML Standard, section 15.3.8](https://html.spec.whatwg.org/multipage/rendering.html#tables-2)
enum TableHints {
  static func declarations(of element: NodeID, in dom: DOMTree) -> [CascadeDeclaration] {
    switch dom.localName(of: element) {
    case "col":
      return dimensions(of: element, in: dom, .width)
    case "table":
      return table(element, in: dom)
    case "tbody", "tfoot", "thead", "tr":
      return dimensions(of: element, in: dom, .height)
    case "td", "th":
      return cell(element, in: dom)
    default:
      return []
    }
  }

  /// "The table element's cellspacing attribute maps to the pixel length
  /// property 'border-spacing'", its `border` to the border widths, and its
  /// `height` and `width` to those, a zero width ignored.
  private static func table(_ table: NodeID, in dom: DOMTree) -> [CascadeDeclaration] {
    var declarations = dimensions(of: table, in: dom, .height)
    declarations += dimensions(of: table, in: dom, .width, ignoringZero: true)
    if let spacing = pixels("cellspacing", of: table, in: dom) {
      declarations.append(declaration(.borderSpacing, .list([.length(spacing)])))
    }
    if let width = borderWidth(of: table, in: dom) {
      declarations += widths.map { declaration($0, .length(SpecifiedLength(width, .pixels))) }
      if width > 0, !hasKeyword("frame", frames, of: table, in: dom) {
        declarations += styles.map { declaration($0, .keyword("outset")) }
      }
    }
    return declarations
  }

  /// A cell's own `height` and `width`, zero ignored; its table's
  /// `cellpadding` as its padding; and, in a table with a `border` other than
  /// zero, `border-width: 1px` and `border-style: inset`.
  private static func cell(_ cell: NodeID, in dom: DOMTree) -> [CascadeDeclaration] {
    var declarations = dimensions(of: cell, in: dom, .height, ignoringZero: true)
    declarations += dimensions(of: cell, in: dom, .width, ignoringZero: true)
    declarations += wrapping(of: cell, in: dom)
    guard let table = table(of: cell, in: dom) else { return declarations }
    if let padding = pixels("cellpadding", of: table, in: dom) {
      declarations += paddings.map { declaration($0, .length(padding)) }
    }
    if let width = borderWidth(of: table, in: dom), width > 0 {
      declarations += widths.map { declaration($0, .length(SpecifiedLength(1, .pixels))) }
      if !hasKeyword("rules", rules, of: table, in: dom) {
        declarations += styles.map { declaration($0, .keyword("inset")) }
      }
    }
    return declarations
  }

  /// "In quirks mode, a td element or a th element that has a nowrap attribute
  /// but also has a width attribute whose value [...] is found to be a length
  /// [...] is expected to have a presentational hint setting the element's
  /// 'white-space' property to 'normal'".
  private static func wrapping(of cell: NodeID, in dom: DOMTree) -> [CascadeDeclaration] {
    guard dom.mode(of: dom.nodeDocument(of: cell)) == .quirks,
      dom.attribute(localName: "nowrap", namespace: nil, of: cell) != nil,
      let width = dom.attribute(localName: "width", namespace: nil, of: cell)
        .flatMap(ImageDimensions.dimension),
      width.percentage == nil, width != SpecifiedLength(0, .pixels)
    else { return [] }
    return [
      declaration(.textWrapMode, .keyword("wrap")),
      declaration(.whiteSpaceCollapse, .keyword("collapse")),
    ]
  }

  /// "User agents are expected to have a rule in their user agent style sheet
  /// that matches th elements that have a parent node whose computed value for
  /// the 'text-align' property is its initial value", which centers them. No
  /// selector can say that.
  static func centering(of element: NodeID, in dom: DOMTree, parent: ComputedStyle)
    -> [CascadeDeclaration]
  {
    guard parent.textAlign == ComputedStyle.initial.textAlign, isHTML(element, ["th"], in: dom)
    else { return [] }
    return [declaration(.textAlign, .keyword("center"))]
  }

  /// Whether the attribute has one of `keywords`, whose user-agent rules come
  /// after the ones for `border` and win over them.
  private static func hasKeyword(
    _ name: String, _ keywords: Set<String>, of table: NodeID, in dom: DOMTree
  ) -> Bool {
    dom.attribute(localName: name, namespace: nil, of: table)
      .map { keywords.contains($0.asciiLowercased()) } == true
  }

  private static let frames: Set<String> = [
    "above", "below", "border", "box", "hsides", "lhs", "rhs", "void", "vsides",
  ]
  private static let rules: Set<String> = ["all", "cols", "groups", "none", "rows"]

  /// The `table` a cell is in: its row's parent, or its row group's.
  private static func table(of cell: NodeID, in dom: DOMTree) -> NodeID? {
    guard let row = dom.parent(of: cell), isHTML(row, ["tr"], in: dom),
      let parent = dom.parent(of: row)
    else { return nil }
    if isHTML(parent, ["table"], in: dom) { return parent }
    guard isHTML(parent, ["tbody", "tfoot", "thead"], in: dom),
      let table = dom.parent(of: parent), isHTML(table, ["table"], in: dom)
    else { return nil }
    return table
  }

  private static func isHTML(_ node: NodeID, _ names: Set<String>, in dom: DOMTree) -> Bool {
    dom.namespaceURI(of: node) == .htmlNamespace
      && dom.localName(of: node).map(names.contains) == true
  }

  /// A table's `border` in pixels, 1 when it does not parse, or nil when there
  /// is none.
  private static func borderWidth(of table: NodeID, in dom: DOMTree) -> Double? {
    dom.attribute(localName: "border", namespace: nil, of: table)
      .map { Double(NonNegativeInteger.parse($0) ?? 1) }
  }

  /// An attribute that "maps to the pixel length property": a non-negative
  /// integer.
  private static func pixels(_ name: String, of element: NodeID, in dom: DOMTree)
    -> SpecifiedLength?
  {
    dom.attribute(localName: name, namespace: nil, of: element).flatMap(NonNegativeInteger.parse)
      .map { SpecifiedLength(Double($0), .pixels) }
  }

  /// The attribute named after `property`, which "maps to the dimension
  /// property".
  private static func dimensions(
    of element: NodeID, in dom: DOMTree, _ property: StyleProperty, ignoringZero: Bool = false
  ) -> [CascadeDeclaration] {
    guard let text = dom.attribute(localName: property.rawValue, namespace: nil, of: element),
      let length = ImageDimensions.dimension(text)
    else { return [] }
    if ignoringZero, length == SpecifiedLength(0, .pixels) || length == .percent(0) { return [] }
    return [declaration(property, .length(length))]
  }

  private static func declaration(_ property: StyleProperty, _ value: SpecifiedValue)
    -> CascadeDeclaration
  {
    CascadeDeclaration(
      PropertyDeclaration(property: .physical(property), value: .specified(value)),
      isImportant: false)
  }

  private static let paddings: [StyleProperty] = [
    .paddingBottom, .paddingLeft, .paddingRight, .paddingTop,
  ]
  private static let styles: [StyleProperty] = [
    .borderBottomStyle, .borderLeftStyle, .borderRightStyle, .borderTopStyle,
  ]
  private static let widths: [StyleProperty] = [
    .borderBottomWidth, .borderLeftWidth, .borderRightWidth, .borderTopWidth,
  ]
}
