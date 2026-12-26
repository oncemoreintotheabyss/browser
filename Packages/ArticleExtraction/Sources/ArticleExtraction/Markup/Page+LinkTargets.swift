import DOM
import Foundation

extension Page {
  /// The IDs in the page that links in `root` lead to.
  func linkTargets(in root: NodeID) -> Set<String> {
    let addresses = tree.dom.descendants(of: root)
      .filter { tree.dom.isElement($0, namedOneOf: ["a"]) }
      .compactMap { tree.dom.attribute("href", of: $0) }
    let fragments = addresses.filter { $0.hasPrefix("#") }.map { String($0.dropFirst()) }
    // An id can be written as it is or percent-encoded, as HTML looks for both.
    return Set(fragments + fragments.compactMap(\.removingPercentEncoding))
  }

  /// Whether `element` is one of `targets`.
  func isTarget(_ element: NodeID, of targets: Set<String>) -> Bool {
    ["id", "name"].contains { name in
      tree.dom.attribute(name, of: element).map(targets.contains) ?? false
    }
  }
}
