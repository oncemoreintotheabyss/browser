import DOM
import DocumentLoader
import Foundation
import WebURL

/// A web-platform-tests reference test: a page, the pages it must render
/// the same as (`<link rel=match>`) and differently from
/// (`<link rel=mismatch>`), and how far the pixels may differ
/// (`<meta name=fuzzy>`).
///
/// https://web-platform-tests.org/writing-tests/reftests.html
struct Reftest {
  let file: URL
  var matches: [URL] = []
  var mismatches: [URL] = []
  /// The largest difference allowed in any channel of a pixel, and the
  /// most pixels allowed to differ; none by default.
  var maximumDifference = 0
  var maximumPixels = 0

  /// The test read from its page, or nil when the page is not a reference
  /// test.
  init?(file: URL) throws {
    self.file = file
    guard let webURL = WebURL(file.absoluteURL.absoluteString) else { return nil }
    let response = TransportResponse(
      url: webURL, contentType: nil, body: Array(try Data(contentsOf: file)))
    let loaded = try DocumentLoader().document(from: response, isLocal: true)
    let dom = loaded.tree.dom
    for node in dom.descendants(of: loaded.document) {
      switch dom.localName(of: node) {
      case "link": readLink(node, in: dom)
      case "meta": readFuzzy(node, in: dom)
      default: continue
      }
    }
    guard !matches.isEmpty || !mismatches.isEmpty else { return nil }
  }

  /// The references, matches and mismatches, that are not in any of `folders` of the checkout
  /// at `root`: the shared suite cache may hold them because another package fetched them,
  /// and a ratchet must give the same result on every machine.
  func references(outside folders: [String], of root: URL) -> [URL] {
    let rootPath = root.standardizedFileURL.path(percentEncoded: false)
    let start = rootPath.hasSuffix("/") ? rootPath : rootPath + "/"
    let folderPaths = folders.map { start + ($0.hasSuffix("/") ? $0 : $0 + "/") }
    return (matches + mismatches).filter { reference in
      let path = reference.standardizedFileURL.path(percentEncoded: false)
      return !folderPaths.contains { path.hasPrefix($0) }
    }
  }

  private mutating func readLink(_ link: NodeID, in dom: DOMTree) {
    guard let href = dom.attribute("href", of: link),
      let target = URL(string: href, relativeTo: file)?.absoluteURL
    else { return }
    switch dom.attribute("rel", of: link)?.lowercased() {
    case "match": matches.append(target)
    case "mismatch": mismatches.append(target)
    default: return
    }
  }

  /// `<meta name=fuzzy content="maxDifference=0-2;totalPixels=0-100">`, the
  /// names optional and each a range or a number; the upper bounds count.
  /// A fuzzy value for one reference only (`ref.html:…`) is taken for all.
  private mutating func readFuzzy(_ meta: NodeID, in dom: DOMTree) {
    guard dom.attribute("name", of: meta)?.lowercased() == "fuzzy",
      var content = dom.attribute("content", of: meta)
    else { return }
    if let colon = content.lastIndex(of: ":") {
      content = String(content[content.index(after: colon)...])
    }
    let bounds = content.split(separator: ";").map { part -> Int in
      let value = part.split(separator: "=").last ?? part
      let upper = value.split(separator: "-").last ?? value
      return Int(upper.trimmingCharacters(in: .whitespaces)) ?? 0
    }
    guard bounds.count == 2 else { return }
    maximumDifference = max(maximumDifference, bounds[0])
    maximumPixels = max(maximumPixels, bounds[1])
  }
}
