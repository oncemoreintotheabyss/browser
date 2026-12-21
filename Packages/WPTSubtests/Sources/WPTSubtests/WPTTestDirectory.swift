import Foundation

/// A directory of a web-platform-tests checkout, and the test files in it,
/// found the way WPT's manifest finds them: what a spec's whole suite is,
/// for a conformance row's `upstreamTotal`.
///
/// https://web-platform-tests.org/writing-tests/file-names.html
public struct WPTTestDirectory: Sendable {
  /// The directory's path in the checkout, for example `url`.
  public var path: String

  /// The root of the checkout.
  public var suiteFolder: URL

  /// The folders the package fetched, which its files read their scripts from, or `nil` for
  /// every folder: `WPTTestFile.fetchedFolders`.
  public var fetchedFolders: [String]?

  public init(path: String, suiteFolder: URL, fetchedFolders: [String]? = nil) {
    self.path = path
    self.suiteFolder = suiteFolder
    self.fetchedFolders = fetchedFolders
  }

  /// Folders whose files are never tests, wherever they are.
  static let supportFolders: Set<String> = ["resources", "support", "tools"]

  /// The scripts that are tests by their name; any other `.js` file is
  /// something tests include.
  static let testScriptSuffixes = [".any.js", ".window.js", ".worker.js"]

  /// The markup a test page can be in. The manifest reads `.xml` as XHTML.
  static let pageExtensions: Set<String> = ["htm", "html", "svg", "xht", "xhtml", "xml"]

  /// The test files, sorted by path. A page that is neither a testharness.js
  /// test nor a reftest is something a test opens, not a test. Manual tests,
  /// which a person runs, are left out.
  public func testFiles() throws -> [WPTTestFile] {
    try candidatePaths().sorted().map {
      WPTTestFile(path: $0, suiteFolder: suiteFolder, fetchedFolders: fetchedFolders)
    }
    .filter { file in
      if file.path.hasSuffix(".js") { return true }
      return try file.kind() != .other
    }
  }

  /// Each test file's subtests, by its path.
  public func subtestCounts(
    with counter: WPTSubtestCounter = WPTSubtestCounter()
  ) throws -> [String: WPTSubtestCount] {
    var counts: [String: WPTSubtestCount] = [:]
    for file in try testFiles() {
      counts[file.path] = try counter.count(file)
    }
    return counts
  }

  /// The paths, from the checkout's root, of the files that may be tests by
  /// where they are and what they are named.
  func candidatePaths() throws -> [String] {
    let root = suiteFolder.appending(path: path, directoryHint: .isDirectory)
    guard let enumerator = FileManager.default.enumerator(atPath: root.path(percentEncoded: false))
    else { return [] }
    var paths: [String] = []
    while let relative = enumerator.nextObject() as? String {
      let components = relative.split(separator: "/").map(String.init)
      let isFile = enumerator.fileAttributes?[.type] as? FileAttributeType == .typeRegular
      guard isFile, Self.mayBeATest(components) else { continue }
      paths.append(path + "/" + relative)
    }
    return paths
  }

  /// Whether a file, by its path's components inside the directory, may be
  /// a test: not in a support folder, not hidden, not a reference, not
  /// manual, and a page or a test script.
  static func mayBeATest(_ components: [String]) -> Bool {
    guard let name = components.last else { return false }
    let folders = components.dropLast()
    if folders.contains(where: { supportFolders.contains($0) || $0 == "reference" }) {
      return false
    }
    // Only a dot hides a file from wpt's manifest; `__host.header.html` is a test.
    if components.contains(where: { $0.hasPrefix(".") }) {
      return false
    }
    let stem = name.split(separator: ".").first.map(String.init) ?? name
    if isReference(stem) || stem.hasSuffix("-manual") { return false }
    if testScriptSuffixes.contains(where: name.hasSuffix) { return true }
    let fileExtension = name.split(separator: ".").last.map(String.init) ?? ""
    return pageExtensions.contains(fileExtension)
  }

  /// A reference file by its name: `-ref` or `-notref` at the end, or `ref-`
  /// or `notref-` at the start.
  static func isReference(_ stem: String) -> Bool {
    stem.hasSuffix("-ref") || stem.hasSuffix("-notref") || stem.hasPrefix("ref-")
      || stem.hasPrefix("notref-")
  }
}
