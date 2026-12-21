import DOM
import HTMLElements
import Infra
import Testing

/// The document a ported test page sets up: an HTML or XHTML document at the
/// page's URL with one `<base id=base>` in its head, as the URL tests have.
struct TestPage {
  var tree = DOMTree()
  let document: NodeID
  let base: NodeID

  /// `path` is the test file under web-platform-tests' `url` folder.
  init(path: String, isXHTML: Bool = false) throws {
    document =
      isXHTML
      ? tree.createDocument(language: .xml, contentType: "application/xhtml+xml")
      : tree.createDocument(language: .html)
    tree.setURL("http://web-platform.test:8000/url/\(path)", of: document)
    let html = tree.createElement(localName: "html", namespace: .htmlNamespace, in: document)
    let head = tree.createElement(localName: "head", namespace: .htmlNamespace, in: document)
    base = tree.createElement(localName: "base", namespace: .htmlNamespace, in: document)
    _ = try tree.append(html, to: document)
    _ = try tree.append(head, to: html)
    _ = try tree.append(base, to: head)
  }

  /// `document.getElementById("base").href = base`.
  mutating func setBase(_ href: String) {
    tree.setAttribute(Attribute(localName: "href", value: href), on: base)
  }

  /// `document.createElement(localName)` with its `href` attribute set.
  mutating func link(_ localName: String, href: String) -> HTMLHyperlinkElementUtils {
    let element = tree.createElement(localName: localName, namespace: .htmlNamespace, in: document)
    let link = HTMLHyperlinkElementUtils(element)
    link.setHref(href, in: &tree)
    return link
  }

  /// `link[name]`, for the attribute names the data files use.
  func read(_ name: String, of link: HTMLHyperlinkElementUtils) -> String? {
    switch name {
    case "hash": link.hash(in: tree)
    case "host": link.host(in: tree)
    case "hostname": link.hostname(in: tree)
    case "href": link.href(in: tree)
    case "origin": link.origin(in: tree)
    case "password": link.password(in: tree)
    case "pathname": link.pathname(in: tree)
    case "port": link.port(in: tree)
    case "protocol": link.protocol(in: tree)
    case "search": link.search(in: tree)
    case "username": link.username(in: tree)
    default: nil
    }
  }

  /// `link[name] = value`, for the attribute names the data files use.
  mutating func write(_ name: String, _ value: String, to link: HTMLHyperlinkElementUtils) {
    switch name {
    case "hash": link.setHash(value, in: &tree)
    case "host": link.setHost(value, in: &tree)
    case "hostname": link.setHostname(value, in: &tree)
    case "href": link.setHref(value, in: &tree)
    case "password": link.setPassword(value, in: &tree)
    case "pathname": link.setPathname(value, in: &tree)
    case "port": link.setPort(value, in: &tree)
    case "protocol": link.setProtocol(value, in: &tree)
    case "search": link.setSearch(value, in: &tree)
    case "username": link.setUsername(value, in: &tree)
    default: Issue.record("No setter named \(name)")
    }
  }
}
