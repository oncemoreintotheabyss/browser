import DOM
import Infra
import StyleOutput

/// The attribute mappings of the HTML Standard, section 15.3.7 ("Lists"),
/// that need parsing and so cannot be user-agent rules: `li value` as
/// `counter-set: list-item value`, and `ol start` and `reversed` as a
/// `counter-reset` of `list-item`. Also `font size` (``LegacyFontSize``),
/// embedded content's attributes (``EmbeddedHints``), the tables' attributes
/// (``TableHints``), the margins of `body` (``BodyMarginHints``), and the
/// colors and background images (``ColorHints``).
enum PresentationalHints {
  static func declarations(of element: NodeID, in dom: DOMTree) -> [CascadeDeclaration] {
    guard dom.namespaceURI(of: element) == .htmlNamespace else { return [] }
    switch dom.localName(of: element) {
    case "font":
      return LegacyFontSize.declarations(of: element, in: dom)
        + ColorHints.declarations(of: element, in: dom)
    case "body":
      return BodyMarginHints.declarations(of: element, in: dom)
        + ColorHints.declarations(of: element, in: dom)
    case "canvas", "embed", "iframe", "img", "input", "object", "video":
      return EmbeddedHints.declarations(of: element, in: dom)
    case "col", "table", "tbody", "td", "tfoot", "th", "thead", "tr":
      return TableHints.declarations(of: element, in: dom)
        + ColorHints.declarations(of: element, in: dom)
    case "li":
      guard let value = value(of: element, in: dom) else { return [] }
      return [declaration(.counterSet, CounterChange(name: "list-item", value: value))]
    case "ol":
      return orderedList(element, in: dom)
    default:
      return []
    }
  }

  /// "When an ol element has a start attribute or a reversed attribute, or
  /// both": `reversed(list-item) start+1`, `reversed(list-item)`, or
  /// `list-item start-1`.
  private static func orderedList(_ element: NodeID, in dom: DOMTree) -> [CascadeDeclaration] {
    let start = dom.attribute(localName: "start", namespace: nil, of: element)
      .flatMap(integer)
    if dom.attribute(localName: "reversed", namespace: nil, of: element) != nil {
      let change = CounterChange(
        name: "list-item", value: start.map { $0 + 1 }, isReversed: true)
      return [declaration(.counterReset, change)]
    }
    guard let start else { return [] }
    return [declaration(.counterReset, CounterChange(name: "list-item", value: start - 1))]
  }

  private static func declaration(_ property: StyleProperty, _ change: CounterChange)
    -> CascadeDeclaration
  {
    CascadeDeclaration(
      PropertyDeclaration(
        property: .physical(property), value: .specified(.counterChanges([change]))),
      isImportant: false)
  }

  /// An `li` element's `value`, by the rules for parsing integers.
  static func value(of element: NodeID, in dom: DOMTree) -> Int? {
    dom.attribute(localName: "value", namespace: nil, of: element).flatMap(integer)
  }

  /// The `li` elements a list owns: its descendants that are `li`, not
  /// inside a nested list (the HTML Standard's "list owner", under "The li
  /// element").
  static func listItems(of list: NodeID, in dom: DOMTree) -> [NodeID] {
    var items: [NodeID] = []
    var pending = Array(dom.children(of: list).reversed())
    while let node = pending.popLast() {
      guard dom.kind(of: node) == .element, dom.namespaceURI(of: node) == .htmlNamespace else {
        continue
      }
      let name = dom.localName(of: node)
      if name == "li" { items.append(node) }
      if ["dir", "menu", "ol", "ul"].contains(name) { continue }
      pending.append(contentsOf: dom.children(of: node).reversed())
    }
    return items
  }

  /// The HTML Standard's "rules for parsing integers" (section 2.3.4.1):
  /// leading ASCII white space, an optional sign, then digits, and
  /// anything after them ignored.
  static func integer(_ text: String) -> Int? {
    var scalars = text.unicodeScalars.drop { [" ", "\t", "\n", "\u{0C}", "\r"].contains($0) }
    var sign = 1
    if scalars.first == "-" {
      sign = -1
      scalars = scalars.dropFirst()
    } else if scalars.first == "+" {
      scalars = scalars.dropFirst()
    }
    let digits = scalars.prefix { ("0"..."9").contains($0) }
    guard !digits.isEmpty else { return nil }
    let limit = Int(Int32.max)
    var value = 0
    for digit in digits {
      value = min(value * 10 + Int(digit.value - 48), limit)
    }
    return sign * value
  }
}
