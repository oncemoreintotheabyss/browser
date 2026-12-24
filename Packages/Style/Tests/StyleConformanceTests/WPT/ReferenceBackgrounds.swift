import DOM
import Style
import StyleOutput

/// A style-level reading of the CSS3 Selectors reftests whose reference
/// page is a row of paragraphs, each with a lime background or unstyled:
/// `reference/lime-bg-paras-g-u-g-u.xht` and its siblings name the row in
/// the file name ("g" lime, "u" unstyled), and
/// `reference/three-p-lime-background-except-middle.xht` is "g-u-g".
///
/// The test page renders like the reference when its paragraphs, the
/// elements of the body that hold text, have those backgrounds in order;
/// that is what this checks, from computed values, without layout or
/// pixels. The other reftests of the folder need rendering and are not run.
enum ReferenceBackgrounds {
  /// Whether each paragraph is lime, from the reference's file name, or
  /// nil for a reference this does not read.
  static func pattern(reference: String) -> [Bool]? {
    let name = reference.split(separator: "/").last.map(String.init) ?? reference
    if name == "three-p-lime-background-except-middle.xht" { return [true, false, true] }
    let prefix = "lime-bg-paras-"
    guard name.hasPrefix(prefix), name.hasSuffix(".xht") else { return nil }
    let letters = name.dropFirst(prefix.count).dropLast(4).split(separator: "-")
    guard letters.allSatisfy({ $0 == "g" || $0 == "u" }) else { return nil }
    return letters.map { $0 == "g" }
  }

  /// The `href` of the page's `<link rel="match">`.
  static func reference(in tree: DOMTree, document: NodeID) -> String? {
    tree.descendants(of: document).first {
      tree.kind(of: $0) == .element && tree.localName(of: $0) == "link"
        && tree.attribute(localName: "rel", namespace: nil, of: $0) == "match"
    }.flatMap { tree.attribute(localName: "href", namespace: nil, of: $0) }
  }

  /// Checks the paragraphs' backgrounds; nil when they match.
  static func mismatch(
    _ pattern: [Bool],
    tree: DOMTree,
    document: NodeID,
    styled: StyledDocument
  ) -> String? {
    let paragraphs = tree.descendants(of: document).filter { node in
      tree.kind(of: node) == .element && tree.localName(of: node) != "script"
        && tree.localName(of: node) != "style" && tree.localName(of: node) != "title"
        && tree.children(of: node).contains {
          tree.kind(of: $0) == .text
            && !(tree.data(of: $0) ?? "").allSatisfy(\.isWhitespace)
        }
    }
    guard paragraphs.count == pattern.count else {
      return "\(paragraphs.count) paragraphs, the reference has \(pattern.count)"
    }
    let lime = AbsoluteColor(red: 0, green: 1, blue: 0, alpha: 1)
    for (index, (paragraph, isLime)) in zip(paragraphs, pattern).enumerated() {
      guard let style = styled.style(of: paragraph) else { return "paragraph \(index) unstyled" }
      let background = style.backgroundColor.resolved(currentColor: style.color)
      if (background == lime) != isLime {
        return
          "paragraph \(index + 1) is \(ComputedValueSerialization.value(of: .backgroundColor, in: style))"
      }
    }
    return nil
  }
}
