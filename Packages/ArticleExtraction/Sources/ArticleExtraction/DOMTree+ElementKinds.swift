import DOM
import Infra

extension DOMTree {
  /// Whether `node` is an element that stands inside a line of text: HTML's text-level
  /// elements and the other phrasing content that holds text. Every other element, unknown
  /// ones too, ends the line.
  ///
  /// https://html.spec.whatwg.org/multipage/text-level-semantics.html
  func isInlineText(_ node: NodeID) -> Bool {
    localName(of: node).map(Self.inlineTextElements.contains) ?? false
  }

  /// Whether `node` is a link that leads away. A link inside the page is part of the
  /// article: a table of contents or a footnote.
  func isLinkElsewhere(_ node: NodeID) -> Bool {
    guard localName(of: node) == "a", let address = attribute("href", of: node) else {
      return false
    }
    return !address.hasPrefix("#")
  }

  /// Whether `node` has the ARIA role `role`: the first in its list, as the rest are
  /// fallbacks for it.
  ///
  /// https://w3c.github.io/aria/#document-handling_author-errors_roles
  func hasRole(in roles: Set<String>, _ node: NodeID) -> Bool {
    let role = attribute("role", of: node)?.splitOnASCIIWhitespace().first
    return role.map { roles.contains($0.asciiLowercased()) } ?? false
  }

  /// Whether `node` is an element that is never part of an article, by what HTML and ARIA
  /// say it is for: getting around the site, controls, what is beside the content, and what
  /// does not show as text.
  func isNeverArticle(_ node: NodeID) -> Bool {
    if localName(of: node).map(Self.elementsNeverArticle.contains) ?? false { return true }
    return hasRole(in: Self.rolesNeverArticle, node)
  }

  private static let elementsNeverArticle: Set<String> = [
    "aside", "button", "dialog", "footer", "iframe", "nav", "noscript", "object", "script",
    "select", "style", "template", "textarea",
  ]

  private static let inlineTextElements: Set<String> = [
    "a", "abbr", "acronym", "b", "bdi", "bdo", "big", "cite", "code", "data", "del", "dfn",
    "em", "font", "i", "img", "ins", "kbd", "label", "mark", "math", "nobr", "picture", "q",
    "ruby", "rb", "rp", "rt", "s", "samp", "small", "span", "strike", "strong", "sub", "sup",
    "svg", "time", "tt", "u", "var", "wbr",
  ]

  private static let rolesNeverArticle: Set<String> = [
    "alertdialog", "banner", "complementary", "contentinfo", "dialog", "menu", "menubar",
    "navigation", "search", "toolbar",
  ]
}
