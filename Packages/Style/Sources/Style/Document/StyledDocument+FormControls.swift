import DOM
import Infra
import StyleOutput

extension StyledDocument {
  /// Makes every HTML text-entry `input` and every `textarea` a replaced
  /// element with nothing to draw, sized in characters of its own font.
  ///
  /// [HTML Standard, section 15.5.6](https://html.spec.whatwg.org/multipage/rendering.html#the-input-element-as-a-text-entry-widget):
  /// a text, search, telephone, URL, email, or password `input` is as wide
  /// as its `size` attribute in characters, 20 when it has none.
  /// [Section 15.5.16](https://html.spec.whatwg.org/multipage/rendering.html#the-textarea-element-2):
  /// a `textarea` is `cols` characters wide (20) and `rows` lines tall (2).
  /// Both attributes count only when they are integers above zero. A
  /// character here is `1ch` and a line the used line height, `normal`
  /// taken from `metrics`.
  mutating func markFormControls(in dom: DOMTree, metrics: (ComputedStyle) -> FontMetrics) {
    for element in nodes where dom.namespaceURI(of: element) == .htmlNamespace {
      guard let size = Self.formControlSize(of: element, in: dom),
        let styled = styledNode(for: element)
      else { continue }
      let style = tree.style(of: styled)
      let fontMetrics = metrics(style)
      let character = fontMetrics.zeroAdvance * style.fontSize
      let line =
        style.lineHeight.resolved(fontSize: style.fontSize)
        ?? fontMetrics.normalLineHeight * style.fontSize
      tree.setReplacedContent(
        ReplacedContent(naturalWidth: size.columns * character, naturalHeight: size.rows * line),
        of: styled)
    }
  }

  /// The types of `input` that are text-entry widgets; a missing or
  /// unknown type is text.
  private static let textEntryTypes: Set<String> = [
    "email",
    "password",
    "search",
    "tel",
    "text",
    "url",
  ]

  /// Every type `input` knows, so that an unknown one is text.
  private static let knownInputTypes: Set<String> = textEntryTypes.union([
    "button",
    "checkbox",
    "color",
    "date",
    "datetime-local",
    "file",
    "hidden",
    "image",
    "month",
    "number",
    "radio",
    "range",
    "reset",
    "submit",
    "time",
    "week",
  ])

  private static func formControlSize(
    of element: NodeID,
    in dom: DOMTree
  ) -> (columns: Double, rows: Double)? {
    switch dom.localName(of: element) {
    case "input":
      let type = dom.attribute(localName: "type", namespace: nil, of: element)?.lowercased()
      if let type, knownInputTypes.contains(type), !textEntryTypes.contains(type) { return nil }
      return (positiveInteger("size", of: element, in: dom) ?? 20, 1)
    case "textarea":
      return (
        positiveInteger("cols", of: element, in: dom) ?? 20,
        positiveInteger("rows", of: element, in: dom) ?? 2
      )
    default:
      return nil
    }
  }

  private static func positiveInteger(
    _ name: String,
    of element: NodeID,
    in dom: DOMTree
  ) -> Double? {
    dom.attribute(localName: name, namespace: nil, of: element)
      .flatMap(NonNegativeInteger.parse).flatMap { $0 > 0 ? Double($0) : nil }
  }
}
