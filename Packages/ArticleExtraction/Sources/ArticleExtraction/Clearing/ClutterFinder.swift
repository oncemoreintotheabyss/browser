import DOM

/// Tells which elements of a page's body are not its article. When in doubt it says no: an
/// advertisement too many is better than a paragraph too few.
///
/// `decisions/what-is-left-out.md` has the rules, and where they are from.
struct ClutterFinder {
  private let body: NodeID
  let dom: DOMTree
  let text: RunningText
  /// Nil when the page has nothing else, as its parts would then pass for articles.
  private let storyLists: StoryLists?

  init(body: NodeID, in page: Page) {
    self.body = body
    dom = page.tree.dom
    text = RunningText(of: body, in: dom)
    let lists = StoryLists(of: page, text: text)
    storyLists = lists.hasLongerText(in: body) ? lists : nil
  }

  /// Whether `element` is clutter, with everything in it.
  func contains(_ element: NodeID) -> Bool {
    if dom.isNeverArticle(element) { return true }
    // A picture stands in a `noscript` for a script that would load it.
    if dom.isElement(element, namedOneOf: ["noscript"]) { return !dom.hasMedia(in: element) }
    if dom.isElement(element, namedOneOf: ["form"]) { return share(of: element) < Self.smallShare }
    if storyLists?.contains(element) == true || isSidebarCell(element) { return true }
    if dom.isInlineText(element) || dom.isTextElement(element) { return isLabel(element) }
    return isCommentSection(element) || isNamedAsClutter(element) || isLabel(element)
      || isListOfLinks(element) || isControls(element)
  }

  /// The share of the page's running text that `element` holds.
  private func share(of element: NodeID) -> Double {
    Double(text[element].running) / Double(max(text[body].running, 1))
  }

  /// Whether the names the page gives `element` say what it is: a box to share, subscribe,
  /// or buy. Such a word can also be about the whole page, so a large part always stays.
  private func isNamedAsClutter(_ element: NodeID) -> Bool {
    let names = ElementNames(of: element, in: dom)
    if names.sayAdvertisement {
      return text[element].longestRun < TextMeasure.paragraphLength
    }
    return names.sayClutter && share(of: element) < Self.smallShare
  }

  /// Whether `element` is where readers comment: named so, after the article, and with
  /// little running text after it. A chapter named "Comments" has more chapters after it.
  private func isCommentSection(_ element: NodeID) -> Bool {
    guard ElementNames(of: element, in: dom).sayComments else { return false }
    var before = TextMeasure()
    var after = TextMeasure()
    for node in [element] + dom.ancestors(of: element).prefix(while: { $0 != body }) {
      for sibling in dom.precedingSiblings(of: node) { before += text[sibling] }
      for sibling in dom.followingSiblings(of: node) { after += text[sibling] }
    }
    return before.total >= TextMeasure.paragraphLength
      && before.total * 3 >= text[element].total
      && after.running * 3 <= max(before.running, before.total / 3)
  }

  /// Whether all that `element` says is a label such as "Advertisement".
  private func isLabel(_ element: NodeID) -> Bool {
    let measure = text[element]
    guard text.isCounted(element), (1...Self.longestLabel).contains(measure.total) else {
      return false
    }
    let words = dom.textContent(of: element)?.nonEmptyText?.lowercased() ?? ""
    return Self.labels.contains(words)
  }

  /// Whether `element` is a list of links to other pages, and not one that the text around
  /// it leads up to.
  private func isListOfLinks(_ element: NodeID) -> Bool {
    let measure = text[element]
    guard dom.isElement(element, namedOneOf: ["div", "dl", "ol", "section", "ul"]),
      measure.running == 0, measure.linked > 0, measure.linked * 10 >= measure.total * 7
    else { return false }
    return !isPartOfText(element) && !dom.hasMedia(in: element) && linkCount(in: element) > 1
  }

  /// Whether `list` is a list in the article's own text: beside a paragraph, or plain beside
  /// any running text, or in another list or a table.
  private func isPartOfText(_ list: NodeID) -> Bool {
    let ancestors = dom.ancestors(of: list).prefix { $0 != body }
    if ancestors.contains(where: { dom.isTextElement($0) }) { return true }
    guard dom.isElement(list, namedOneOf: ["dl", "ol", "ul"]), let parent = dom.parent(of: list)
    else { return false }
    let isPlain = dom.attribute("class", of: list)?.nonEmptyText == nil
    return dom.children(of: parent).contains { sibling in
      text[sibling].running > 0 && (isPlain || dom.localName(of: sibling) == "p")
    }
  }

  /// Whether `element` is a cell of links beside the one with the page's text, in a table
  /// that lays out the page.
  private func isSidebarCell(_ element: NodeID) -> Bool {
    let measure = text[element]
    guard dom.isElement(element, namedOneOf: ["td"]), measure.running == 0, measure.linked > 0,
      measure.linked * 2 >= measure.total
    else { return false }
    return (dom.precedingSiblings(of: element) + dom.followingSiblings(of: element))
      .contains { share(of: $0) >= 0.5 }
  }

  private func linkCount(in element: NodeID) -> Int {
    dom.descendants(of: element).count { dom.isLinkElsewhere($0) }
  }

  /// Texts that stand alone in an element among an article's paragraphs, seen on news sites.
  private static let labels: Set<String> = [
    "ad", "advertisement", "advertisement continue reading the main story", "advertising",
    "continue reading the main story", "sponsored", "story continues below advertisement",
  ]

  private static let longestLabel = 60

  /// A part with less of the running text than this is not what the page is for.
  private static let smallShare = 0.25
}
