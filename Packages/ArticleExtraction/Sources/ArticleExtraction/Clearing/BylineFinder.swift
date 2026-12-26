import DOM
import Infra

/// Finds where the page itself says who wrote the article.
///
/// https://html.spec.whatwg.org/multipage/links.html#link-type-author
/// https://schema.org/author
struct BylineFinder {
  struct Byline {
    /// The element with the whole line, such as `By Jane Doe, 4 March`.
    let line: NodeID
    /// The names in it.
    let text: String
  }

  let page: Page

  private var dom: DOMTree { page.tree.dom }

  /// The first byline up to the end of the article, whose parts are `parts`. What says so by
  /// a link type or a property comes before what only has a name like it.
  func byline(of parts: [NodeID]) -> Byline? {
    guard let body = page.body, let last = parts.last else { return nil }
    let end = dom.followingSkippingDescendants(last, within: body)
    var candidates: [NodeID] = []
    var next = dom.following(body, within: body)
    while let node = next, node != end {
      if isAuthor(node), !parts.contains(node) { candidates.append(node) }
      next = dom.following(node, within: body)
    }
    guard let first = candidates.first(where: isMarkedAsAuthor) ?? candidates.first else {
      return nil
    }
    let names = ([first] + likeSiblings(of: first)).flatMap(names(in:))
    return names.joinedWithoutRepeats.map { Byline(line: line(around: first, in: parts), text: $0) }
  }

  /// The first author marked as such anywhere in the page, for a byline that stands in a part
  /// that is not the article, such as an `aside`. Names alone are not enough there: other
  /// stories and comments have authors too.
  var firstMarkedAuthor: String? {
    guard let body = page.body else { return nil }
    return dom.descendants(of: body)
      .first { dom.kind(of: $0) == .element && isMarkedAsAuthor($0) && hasShortText($0) }
      .flatMap { names(in: $0).joinedWithoutRepeats }
  }

  /// The largest element around `author` that is still one short line: it can also say "By",
  /// a date, or how long the article takes to read.
  private func line(around author: NodeID, in parts: [NodeID]) -> NodeID {
    let around = dom.ancestors(of: author).prefix { element in
      element != page.body && !parts.contains(element) && hasShortText(element)
        && !dom.descendants(of: element).contains { dom.headingLevel(of: $0) != nil }
    }
    return around.last ?? author
  }

  /// The siblings after `author` that name another in the same way.
  private func likeSiblings(of author: NodeID) -> [NodeID] {
    let kind = ["class", "itemprop", "rel"].map { dom.attribute($0, of: author) }
    return dom.followingSiblings(of: author).filter { sibling in
      isAuthor(sibling)
        && kind == ["class", "itemprop", "rel"].map { dom.attribute($0, of: sibling) }
    }
  }

  /// The names in `element`: the texts of the innermost elements in it that say they are an
  /// author's name, or else its own text.
  private func names(in element: NodeID) -> [String] {
    let inner = dom.descendants(of: element).filter { isName($0) && hasShortText($0) }
    let innermost = inner.filter { node in
      !inner.contains { $0 != node && dom.ancestors(of: $0).contains(node) }
    }
    let elements = innermost.isEmpty ? [element] : innermost
    return elements.compactMap { dom.textContent(of: $0)?.nonEmptyText?.withoutDashAtEnd }
  }

  /// Whether `node` holds a name alone. A name such as `author-title` can also be a job.
  private func isName(_ node: NodeID) -> Bool {
    guard dom.kind(of: node) == .element else { return false }
    if isMarkedAsAuthor(node) || hasProperty("name", node) { return true }
    let names = ElementNames(of: node, in: dom)
    return names.sayAuthor && (names.sayName || dom.isElement(node, namedOneOf: ["a"]))
  }

  private func isAuthor(_ node: NodeID) -> Bool {
    dom.kind(of: node) == .element
      && (isMarkedAsAuthor(node) || ElementNames(of: node, in: dom).sayAuthor)
      && hasShortText(node)
  }

  private func isMarkedAsAuthor(_ node: NodeID) -> Bool {
    let types = dom.attribute("rel", of: node)?.asciiLowercased().splitOnASCIIWhitespace()
    return types?.contains("author") ?? false || hasProperty("author", node)
  }

  private func hasProperty(_ property: String, _ node: NodeID) -> Bool {
    dom.attribute("itemprop", of: node)?.splitOnASCIIWhitespace().contains(property) ?? false
  }

  /// Whether `node` holds a line and not a biography.
  private func hasShortText(_ node: NodeID) -> Bool {
    let text = dom.textContent(of: node)?.nonEmptyText ?? ""
    return (2...Self.longestByline).contains(text.count)
  }

  private static let longestByline = 100
}

extension String {
  /// The text without the dash that set it off from what came next.
  fileprivate var withoutDashAtEnd: String {
    guard let last, "-–—|".contains(last) else { return self }
    return String(dropLast()).nonEmptyText ?? self
  }
}
