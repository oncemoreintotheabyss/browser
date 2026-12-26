import DOM
import WebURL

extension Page {
  /// Whether `parts` of `body` only announce the site's other pages, as the front page of a
  /// news site's section does: headings that link to them, each with a sentence or two.
  ///
  /// `decisions/how-the-article-is-found.md` says where the numbers are from.
  func isListOfStories(_ parts: [NodeID], in body: NodeID) -> Bool {
    let sections = sections(of: parts, in: body)
    let headings = sections.compactMap(\.heading)
    let stories = Set(headings.filter(leadsToAnotherPageOfTheSite))
    return stories.count >= Self.fewestStories && stories.count * 3 >= Set(headings).count
      && sections.allSatisfy { $0.running < Self.longestSummary }
  }

  /// A heading, and how much running text there is from it to the next one.
  private struct Section {
    var heading: NodeID?
    var running = 0
  }

  private func sections(of parts: [NodeID], in body: NodeID) -> [Section] {
    let nodes = Set(parts.flatMap { [$0] + tree.dom.descendants(of: $0) })
    var sections = [Section()]
    for run in RunningText(of: body, in: tree.dom).runs where nodes.contains(run.block) {
      if let heading = heading(around: run.block) {
        sections.append(Section(heading: heading))
      } else {
        sections[sections.count - 1].running += run.measure.running
      }
    }
    return sections
  }

  private func heading(around block: NodeID) -> NodeID? {
    ([block] + tree.dom.ancestors(of: block)).first { tree.dom.headingLevel(of: $0) != nil }
  }

  /// Whether `heading` holds a link to another page of the same site, or is in one.
  private func leadsToAnotherPageOfTheSite(_ heading: NodeID) -> Bool {
    let base = tree.dom.baseURL(of: document)
    let around = tree.dom.descendants(of: heading) + tree.dom.ancestors(of: heading)
    return around.contains { node in
      guard tree.dom.isLinkElsewhere(node), let address = tree.dom.attribute("href", of: node),
        let target = WebURL(address, base: base)
      else { return false }
      return target.host == url.host && !target.isSamePage(as: url)
    }
  }

  private static let fewestStories = 4
  private static let longestSummary = 500
}
