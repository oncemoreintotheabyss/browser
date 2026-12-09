import Foundation
import StyleOutput

extension PageText {
  /// Every place `text` occurs in the page's laid-out text, ignoring case,
  /// in tree order. Each text node is searched whole, as its DOM data, so a
  /// match does not span two nodes.
  func matches(of text: String) -> [TextMatch] {
    guard !text.isEmpty else { return [] }
    var matches: [TextMatch] = []
    for (node, placements) in placedNodes() {
      let data = self.text(of: node)
      var searchStart = data.startIndex
      while let found = data.range(
        of: text, options: .caseInsensitive, range: searchStart..<data.endIndex)
      {
        let start = data.utf16.distance(from: data.startIndex, to: found.lowerBound)
        let end = data.utf16.distance(from: data.startIndex, to: found.upperBound)
        let top = placements.last { $0.firstOffset <= start }?.top ?? placements.first?.top ?? 0
        matches.append(TextMatch(node: node, range: start..<end, top: top))
        searchStart = found.upperBound
      }
    }
    return matches
  }

  /// Each laid-out text node once, in tree order, with where each of its
  /// fragments starts in its text and the top of that fragment's line.
  private func placedNodes() -> [(StyledNodeID, [(firstOffset: Int, top: Double)])] {
    var order: [StyledNodeID] = []
    var placements: [StyledNodeID: [(firstOffset: Int, top: Double)]] = [:]
    for line in index.lines {
      for placed in line.texts {
        let node = placed.fragment.node
        if placements[node] == nil { order.append(node) }
        let firstOffset = placed.fragment.sourceOffsets.first ?? 0
        placements[node, default: []].append((firstOffset, line.rectangle.origin.y))
      }
    }
    return order.map { ($0, placements[$0]?.sorted { $0.firstOffset < $1.firstOffset } ?? []) }
  }
}
