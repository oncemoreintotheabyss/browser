import Foundation

/// One test file of web-platform-tests: a page (`.html`, `.htm`, `.xhtml`, `.xml`, `.svg`) or a
/// script that the server wraps in a page (`.any.js`, `.window.js`, `.worker.js`).
public struct WPTTestFile: Sendable {
  /// The file, relative to the suite folder: `url/url-constructor.any.js`.
  public var path: String

  /// The root of the web-platform-tests checkout, which absolute references such as
  /// `/common/subset-tests.js` start from.
  public var suiteFolder: URL

  /// The folders of the checkout the package fetched, as its `script/bootstrap` names them, or
  /// `nil` for every folder. The checkout is a cache other packages fetch into too, so a file
  /// outside these folders is read as missing even when the cache has it: a count then never
  /// depends on what other packages fetched.
  public var fetchedFolders: [String]?

  public init(path: String, suiteFolder: URL, fetchedFolders: [String]? = nil) {
    self.path = path
    self.suiteFolder = suiteFolder
    self.fetchedFolders = fetchedFolders
  }

  /// Scripts the stand-in harness replaces, so they are never run.
  static let harnessPaths: Set<String> = [
    "resources/testdriver-actions.js",
    "resources/testdriver-vendor.js",
    "resources/testdriver.js",
    "resources/testharness.js",
    "resources/testharnessreport.js",
  ]

  var isScript: Bool { path.hasSuffix(".js") }

  public func kind() throws -> WPTTestKind {
    if isScript { return .testharness }
    let page = try page()
    if page.hasHarness { return .testharness }
    return page.hasReference ? .reftest : .other
  }

  /// The global scopes the test runs in, as its `global` metadata names them. A page runs in a
  /// window.
  public func globals() throws -> [String] {
    guard isScript else { return ["window"] }
    if path.hasSuffix(".worker.js") { return ["dedicatedworker"] }
    guard path.hasSuffix(".any.js") else { return ["window"] }
    let named = try metadata().filter { $0.key == "global" }.flatMap { entry in
      entry.value.split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) }
    }
    return named.isEmpty ? ["window", "dedicatedworker"] : named
  }

  /// The scripts the test runs, in order, without the harness's own.
  public func scripts() throws -> [WPTScript] {
    if isScript {
      let included = try metadata().filter { $0.key == "script" }.map(\.value)
      return included.compactMap(externalScript) + [WPTScript(path: path, source: try text(path))]
    }
    return try page().scripts.compactMap { script in
      switch script {
      case .external(let reference): externalScript(reference)
      case .inline(let source): WPTScript(path: path, source: source)
      }
    }
  }

  /// The script a `src` or `META: script` names, or `nil` for one of the harness's.
  func externalScript(_ reference: String) -> WPTScript? {
    guard let resolved = resolve(reference) else {
      return WPTScript(path: reference, source: nil)
    }
    if Self.harnessPaths.contains(resolved) { return nil }
    let served = Self.rewrites[resolved] ?? resolved
    return WPTScript(path: resolved, source: try? text(served))
  }

  /// The paths wptserve serves another file for (`rewrites` in `tools/serve/serve.py`).
  static let rewrites = [
    "resources/WebIDLParser.js": "resources/webidl2/lib/webidl2.js"
  ]

  /// The text of a file in the suite folder: UTF-16 where a byte order mark says so, as a few
  /// encoding tests are, and UTF-8 otherwise. Throws for a file outside the fetched folders.
  func text(_ suitePath: String) throws -> String {
    guard isFetched(suitePath) else { throw NotFetched(path: suitePath) }
    let data = try Data(contentsOf: suiteFolder.appending(path: suitePath))
    if data.starts(with: [0xFF, 0xFE]) {
      return String(data: data.dropFirst(2), encoding: .utf16LittleEndian) ?? ""
    }
    if data.starts(with: [0xFE, 0xFF]) {
      return String(data: data.dropFirst(2), encoding: .utf16BigEndian) ?? ""
    }
    return String(decoding: data, as: UTF8.self)
  }

  /// Whether a path in the suite folder is inside one of the fetched folders.
  func isFetched(_ suitePath: String) -> Bool {
    guard let fetchedFolders else { return true }
    return fetchedFolders.contains { folder in
      suitePath == folder || suitePath.hasPrefix(folder + "/")
    }
  }

  /// A file outside the folders the package fetched.
  struct NotFetched: Error {
    var path: String
  }

  /// A reference from this file resolved to a path in the suite folder, or `nil` for one on
  /// another server.
  func resolve(_ reference: String) -> String? {
    let withoutQuery = reference.prefix { $0 != "?" && $0 != "#" }
    if withoutQuery.contains(":") || withoutQuery.hasPrefix("//") { return nil }
    var components: [Substring] =
      withoutQuery.hasPrefix("/") ? [] : path.split(separator: "/").dropLast()
    for component in withoutQuery.split(separator: "/") {
      switch component {
      case ".": continue
      case "..": _ = components.popLast()
      default: components.append(component)
      }
    }
    return components.joined(separator: "/")
  }
}
