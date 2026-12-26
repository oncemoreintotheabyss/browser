import DOM
import WebURL

/// The parts of a page that only announce the site's other pages, as the front page of a
/// news site's section does, or a list of more stories beside an article: headings that link
/// to them, each with a sentence or two.
///
/// `decisions/how-the-article-is-found.md` says where the numbers are from.
struct StoryLists {
  private let dom: DOMTree
  private let text: RunningText

  /// The headings that lead to another page of the site.
  private let stories: Set<NodeID>

  /// How many of `stories` each element around them holds.
  private let storyCounts: [NodeID: Int]

  /// Finds the lists in `page`, whose running text is `text`. A page's own chapters, which
  /// have addresses below its own, are stories only when `countsChapters` says so.
  init(of page: Page, text: RunningText, countsChapters: Bool) {
    dom = page.tree.dom
    self.text = text
    let base = dom.baseURL(of: page.document)
    let headings = Set(text.runs.compactMap { [dom] run in dom.heading(around: run.block) })
    stories = headings.filter { heading in
      page.isStory(heading, base: base, countsChapters: countsChapters)
    }
    var counts: [NodeID: Int] = [:]
    for ancestor in stories.flatMap({ [dom] story in dom.ancestors(of: story) }) {
      counts[ancestor, default: 0] += 1
    }
    storyCounts = counts
  }

  /// Whether `element` is such a list.
  func contains(_ element: NodeID) -> Bool {
    storyCounts[element, default: 0] >= Self.fewestStories && contains([element])
  }

  /// Whether `parts` are such a list together.
  func contains(_ parts: [NodeID]) -> Bool {
    let sections = sections(of: parts)
    let headings = Set(sections.compactMap(\.heading))
    let count = headings.intersection(stories).count
    return count >= Self.fewestStories && count * 3 >= headings.count
      && sections.allSatisfy { $0.running < Self.longestSummary }
  }

  /// A heading, and how much running text there is from it to the next one.
  private struct Section {
    var heading: NodeID?
    var running = 0
  }

  private func sections(of parts: [NodeID]) -> [Section] {
    let nodes = Set(parts.flatMap { [$0] + dom.descendants(of: $0) })
    var sections = [Section()]
    for run in text.runs where nodes.contains(run.block) {
      if let heading = dom.heading(around: run.block) {
        sections.append(Section(heading: heading))
      } else {
        sections[sections.count - 1].running += run.measure.running
      }
    }
    return sections
  }

  private static let fewestStories = 4
  private static let longestSummary = 500
}

extension DOMTree {
  fileprivate func heading(around block: NodeID) -> NodeID? {
    ([block] + ancestors(of: block)).first { headingLevel(of: $0) != nil }
  }
}

extension Page {
  /// Whether `heading` holds a link to another page of the same site, or is in one.
  fileprivate func isStory(_ heading: NodeID, base: WebURL, countsChapters: Bool) -> Bool {
    let around = tree.dom.descendants(of: heading) + tree.dom.ancestors(of: heading)
    return around.contains { node in
      guard tree.dom.isLinkElsewhere(node), let address = tree.dom.attribute("href", of: node),
        let target = WebURL(address, base: base)
      else { return false }
      return target.host == url.host && !target.isSamePage(as: url)
        && (countsChapters || !target.isBelow(url))
    }
  }
}

extension WebURL {
  /// Whether this address is below that of `page`, as `/guide/rivers` is below `/guide`.
  fileprivate func isBelow(_ page: WebURL) -> Bool {
    let path = page.path.serialized
    return self.path.serialized.hasPrefix(path.hasSuffix("/") ? path : path + "/")
  }
}
