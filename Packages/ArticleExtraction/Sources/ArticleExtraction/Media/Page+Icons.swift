import DOM
import Infra

extension Page {
  /// Takes the drawings out of `article` that are only the signs on a page's buttons and
  /// links. Without the page's style they would be in the way, some as wide as the article.
  mutating func removeIcons(in article: NodeID) {
    for drawing in elements(namedOneOf: ["svg"], inAnyNamespaceOf: article)
    where isIcon(drawing) {
      tree.dom.remove(drawing)
    }
  }

  private func isIcon(_ drawing: NodeID) -> Bool {
    if let size = size(of: drawing), size <= Self.largestIcon { return true }
    // One that only shows a drawing from elsewhere in the page has lost it here.
    let shapes = tree.dom.descendants(of: drawing).filter { tree.dom.kind(of: $0) == .element }
    return shapes.allSatisfy { tree.dom.isElement($0, namedOneOf: ["g", "title", "use"]) }
  }

  /// The longer side of `drawing`: what its attributes say, or else its `viewBox`.
  private func size(of drawing: NodeID) -> Double? {
    let sides = ["height", "width"].compactMap { name in
      tree.dom.attribute(name, of: drawing).flatMap(Self.pixels)
    }
    if sides.count == 2 { return sides.max() }
    let box =
      tree.dom.attribute("viewBox", of: drawing)?
      .split { $0.isWhitespace || $0 == "," }.compactMap { Double($0) } ?? []
    return box.count == 4 ? max(box[2], box[3]) : nil
  }

  private static func pixels(_ length: String) -> Double? {
    Double(length.hasSuffix("px") ? length.dropLast(2) : Substring(length))
  }

  /// The icons on the pages looked at are 6 to 29 pixels; the smallest drawing that belongs
  /// to an article is 50.
  private static let largestIcon = 32.0
}
