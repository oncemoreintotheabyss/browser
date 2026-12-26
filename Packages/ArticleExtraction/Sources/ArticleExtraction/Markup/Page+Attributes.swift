import DOM
import Infra

extension Page {
  /// Takes the attributes off the elements in `article` that say how they look or what a
  /// script does with them.
  mutating func removeLooks(in article: NodeID) {
    for element in tree.dom.descendants(of: article)
    where tree.dom.namespaceURI(of: element) == .htmlNamespace {
      for attribute in tree.dom.attributes(of: element) {
        removeLook(attribute, of: element)
      }
    }
  }

  private mutating func removeLook(_ attribute: Attribute, of element: NodeID) {
    let name = attribute.localName
    if name == "class" {
      let kept = attribute.value.splitOnASCIIWhitespace().filter(\.isClassWithMeaning)
      if !kept.isEmpty {
        _ = try? tree.dom.setAttribute(name, kept.joined(separator: " "), on: element)
        return
      }
    }
    let isSize = ["height", "width"].contains(name)
    let isKept =
      isSize
      ? tree.dom.isElement(element, namedOneOf: Self.elementsWithSize)
      : name != "class" && name != "style" && !name.hasPrefix("data-") && !name.hasPrefix("on")
        && !Self.presentationalAttributes.contains(name)
    if !isKept { tree.dom.removeAttribute(name, from: element) }
  }

  /// Where `width` and `height` are the size of a picture and not a look.
  private static let elementsWithSize: Set<String> = [
    "embed", "iframe", "img", "object", "source", "video",
  ]

  /// The attributes HTML lists as obsolete because style sheets do their work.
  ///
  /// https://html.spec.whatwg.org/multipage/obsolete.html#non-conforming-features
  private static let presentationalAttributes: Set<String> = [
    "align", "alink", "allowtransparency", "background", "bgcolor", "border", "bordercolor",
    "bottommargin", "cellpadding", "cellspacing", "char", "charoff", "clear", "color",
    "compact", "face", "frame", "frameborder", "framespacing", "hspace", "leftmargin", "link",
    "marginheight", "marginwidth", "noshade", "nowrap", "rightmargin", "rules", "scrolling",
    "size", "text", "topmargin", "valign", "vlink", "vspace",
  ]
}

extension String {
  /// Whether this class says what an element is: `caption`, and the `language-` that HTML
  /// suggests for a piece of code.
  ///
  /// https://html.spec.whatwg.org/multipage/text-level-semantics.html#the-code-element
  fileprivate var isClassWithMeaning: Bool {
    self == "caption" || hasPrefix("language-")
  }
}
