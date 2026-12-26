import DOM
import Infra

extension DOMTree {
  func isElement(_ node: NodeID, namedOneOf names: Set<String>) -> Bool {
    kind(of: node) == .element && localName(of: node).map(names.contains) ?? false
  }

  /// Whether `node` is an element that stands inside a line of text: HTML's text-level
  /// elements and the other phrasing content that holds text. Every other element, unknown
  /// ones too, ends the line.
  ///
  /// https://html.spec.whatwg.org/multipage/text-level-semantics.html
  func isInlineText(_ node: NodeID) -> Bool {
    isElement(node, namedOneOf: Self.inlineTextElements)
  }

  /// Whether `node` is itself a piece of text, such as a paragraph or a list, and not a part
  /// of the page that holds some.
  func isTextElement(_ node: NodeID) -> Bool {
    isElement(node, namedOneOf: Self.textElements)
  }

  /// 1 to 6 for `h1` to `h6`, and nil for anything else.
  func headingLevel(of node: NodeID) -> Int? {
    guard kind(of: node) == .element, let name = localName(of: node) else { return nil }
    return Self.headingNames.firstIndex(of: name).map { $0 + 1 }
  }

  /// Whether `node` is a link that leads away. A link inside the page is part of the
  /// article: a table of contents or a footnote.
  func isLinkElsewhere(_ node: NodeID) -> Bool {
    guard isElement(node, namedOneOf: ["a"]), let address = attribute("href", of: node) else {
      return false
    }
    return !address.hasPrefix("#")
  }

  /// Whether `node` is or holds a picture, a video, or a sound.
  func hasMedia(in node: NodeID) -> Bool {
    isMedia(node) || descendants(of: node).contains(where: isMedia)
  }

  /// Whether `node` is itself a picture, a video, or a sound.
  func isMedia(_ node: NodeID) -> Bool { isElement(node, namedOneOf: Self.mediaElements) }

  /// Whether `node` has one of the ARIA roles: the first in its list, as the rest are
  /// fallbacks for it.
  ///
  /// https://w3c.github.io/aria/#document-handling_author-errors_roles
  func hasRole(in roles: Set<String>, _ node: NodeID) -> Bool {
    let role = attribute("role", of: node)?.splitOnASCIIWhitespace().first
    return role.map { roles.contains($0.asciiLowercased()) } ?? false
  }

  /// Whether `node` is an element that is never part of an article, by what HTML and ARIA
  /// say it is for: getting around the site, controls, what is beside the content, and what
  /// does not show.
  func isNeverArticle(_ node: NodeID) -> Bool {
    isElement(node, namedOneOf: Self.elementsNeverArticle)
      || hasRole(in: Self.rolesNeverArticle, node)
  }

  /// Whether `node` holds something other than the page's own text: what stands in for a
  /// script or a frame that did not load.
  func isFallback(_ node: NodeID) -> Bool {
    isElement(node, namedOneOf: ["audio", "canvas", "iframe", "noscript", "object", "video"])
  }

  private static let elementsNeverArticle: Set<String> = [
    "aside", "button", "dialog", "footer", "input", "link", "meta", "nav", "script", "select",
    "style", "template", "textarea",
  ]

  private static let headingNames = ["h1", "h2", "h3", "h4", "h5", "h6"]

  private static let inlineTextElements: Set<String> = [
    "a", "abbr", "acronym", "b", "bdi", "bdo", "big", "cite", "code", "data", "del", "dfn",
    "em", "font", "i", "img", "ins", "kbd", "label", "mark", "math", "nobr", "picture", "q",
    "ruby", "rb", "rp", "rt", "s", "samp", "small", "span", "strike", "strong", "sub", "sup",
    "svg", "time", "tt", "u", "var", "wbr",
  ]

  private static let mediaElements: Set<String> = [
    "audio", "canvas", "embed", "iframe", "img", "math", "object", "picture", "svg", "video",
  ]

  private static let rolesNeverArticle: Set<String> = [
    "alertdialog", "banner", "complementary", "contentinfo", "dialog", "menu", "menubar",
    "navigation", "search", "toolbar",
  ]

  private static let textElements: Set<String> = [
    "blockquote", "dd", "dl", "dt", "figure", "h1", "h2", "h3", "h4", "h5", "h6", "li", "ol",
    "p", "pre", "table", "tbody", "td", "th", "tr", "ul",
  ]
}
