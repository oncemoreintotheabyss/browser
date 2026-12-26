import DOM
import HTMLElements
import WebURL

extension Page {
  /// Makes every address in `article` absolute, so that it still works away from its page.
  /// An address that is not one stays as the page has it.
  mutating func makeAddressesAbsolute(in article: NodeID) {
    let base = tree.dom.baseURL(of: document)
    for link in elements(namedOneOf: ["a", "area"], in: article) {
      makeLinkAbsolute(link, base: base)
    }
    for (name, elements) in Self.elementsWithAddress {
      for element in self.elements(namedOneOf: elements, in: article) {
        guard let text = tree.dom.attribute(name, of: element), text.nonEmptyText != nil,
          let url = WebURL(text, base: base)
        else { continue }
        _ = try? tree.dom.setAttribute(name, url.serialized, on: element)
      }
    }
    for element in elements(namedOneOf: ["img", "source"], in: article) {
      makeSourceSetAbsolute(of: element, base: base)
    }
  }

  /// A link to a place in the page stays one, as footnotes and tables of contents need. One
  /// that runs a script does nothing here, so only its content stays.
  private mutating func makeLinkAbsolute(_ link: NodeID, base: WebURL) {
    guard let text = tree.dom.attribute("href", of: link), let url = WebURL(text, base: base)
    else { return }
    if url.scheme == "javascript" {
      unwrap(link)
      return
    }
    // The fragment as the page writes it, not as `WebURL` encodes it, to match the id.
    let place = text.firstIndex(of: "#").map { String(text[$0...]) }
    let address = url.isSamePage(as: self.url) ? place : nil
    _ = try? tree.dom.setAttribute("href", address ?? url.serialized, on: link)
  }

  private mutating func makeSourceSetAbsolute(of element: NodeID, base: WebURL) {
    guard let text = tree.dom.attribute("srcset", of: element) else { return }
    var sources = SourceSet(parsing: text)
    for index in sources.candidates.indices {
      let address = sources.candidates[index].address
      sources.candidates[index].address = WebURL(address, base: base)?.serialized ?? address
    }
    _ = try? tree.dom.setAttribute("srcset", sources.serialized, on: element)
  }

  /// The attributes that hold one address, besides `href`, and where they do.
  ///
  /// https://html.spec.whatwg.org/multipage/indices.html#attributes-3
  private static let elementsWithAddress: [String: Set<String>] = [
    "cite": ["blockquote", "del", "ins", "q"],
    "data": ["object"],
    "poster": ["video"],
    "src": ["audio", "embed", "iframe", "img", "source", "track", "video"],
  ]
}

extension WebURL {
  /// Whether this leads to `page` or a place in it.
  fileprivate func isSamePage(as page: WebURL) -> Bool {
    serialized(excludingFragment: true) == page.serialized(excludingFragment: true)
  }
}
