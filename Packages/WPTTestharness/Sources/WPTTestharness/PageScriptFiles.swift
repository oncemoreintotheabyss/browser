import DocumentParser
import Foundation
import PageScripts
import ScriptEngineInterface

/// The external scripts of a test page, read from the checkout as the server would serve
/// them, by their `src` as written.
struct PageScriptFiles {
  let page: TestharnessPage

  /// The path web-platform-tests' server gives its test runner's own report script.
  static let reportPath = "/resources/testharnessreport.js"

  /// The path of the script a browser's test runner puts its own `test_driver` commands in.
  static let testDriverVendorPath = "/resources/testdriver-vendor.js"

  /// Every external script the page loads that exists, by `src`. A missing one is left
  /// out, so it fails to load, as a 404 would. With `drivesTestDriver`, this package's
  /// `testdriver-vendor.js` is served in place of upstream's.
  func sources(for html: String, drivesTestDriver: Bool = false) throws -> [String: ScriptSource] {
    var tree = DocumentTree()
    let document = page.markup.parse(html, into: &tree)
    var sources: [String: ScriptSource] = [:]
    for source in ExternalScripts.sources(in: tree, document: document) {
      guard let path = servedPath(of: source) else { continue }
      let url = page.origin + path
      if path == Self.reportPath {
        sources[source] = ScriptSource(text: try Self.resource("testharnessreport"), url: url)
      } else if path == Self.testDriverVendorPath, drivesTestDriver {
        sources[source] = ScriptSource(text: try Self.resource("testdriver-vendor"), url: url)
      } else if let text = try? String(contentsOf: file(at: path), encoding: .utf8) {
        let served = ServerSubstitutions.served(text, at: url + Self.query(of: source))
        sources[source] = ScriptSource(text: served, url: url)
      }
    }
    return sources
  }

  /// The path from the root that `source` names, relative to the page: what a server would
  /// look up, without the query or fragment. Nil for another origin.
  func servedPath(of source: String) -> String? {
    guard let base = URL(string: page.url), let resolved = URL(string: source, relativeTo: base),
      resolved.absoluteURL.host() == base.host()
    else { return nil }
    return resolved.absoluteURL.path(percentEncoded: false)
  }

  /// The query of `source` as a browser sends it, its `?` included: what a URL's query may
  /// not hold is percent-encoded, and what is encoded already stays as it is. (Foundation's
  /// `URL` encodes such a query twice.)
  private static func query(of source: String) -> String {
    let withoutFragment = source.prefix { $0 != "#" }
    guard let mark = withoutFragment.firstIndex(of: "?") else { return "" }
    let allowed = CharacterSet.urlQueryAllowed.union(CharacterSet(charactersIn: "%"))
    let query = String(withoutFragment[mark...])
    return query.addingPercentEncoding(withAllowedCharacters: allowed) ?? query
  }

  /// The paths wptserve serves another file for (`rewrites` in `tools/serve/serve.py`).
  static let rewrites = [
    "/resources/WebIDLParser.js": "/resources/webidl2/lib/webidl2.js"
  ]

  /// The file the server would serve for `path`.
  private func file(at requested: String) -> URL {
    let path = Self.rewrites[requested] ?? requested
    let resourcesPrefix = "/resources/"
    if let resources = page.resources, path.hasPrefix(resourcesPrefix) {
      return resources.appending(path: String(path.dropFirst(resourcesPrefix.count)))
    }
    return page.root.appending(path: String(path.dropFirst()))
  }

  /// The script `name` among the package's resources.
  static func resource(_ name: String) throws -> String {
    guard
      let url = Bundle.module.url(forResource: name, withExtension: "js", subdirectory: "Resources")
    else { preconditionFailure("No \(name).js in the package's resources") }
    return try String(contentsOf: url, encoding: .utf8)
  }
}
