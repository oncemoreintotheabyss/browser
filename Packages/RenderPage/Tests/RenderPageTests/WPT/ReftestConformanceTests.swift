import DisplayList
import Foundation
import Raster
import RenderPage
import Testing

/// web-platform-tests reference tests, rendered through every stage with
/// `PagePipeline` at 800 by 600 and compared pixel by pixel with the
/// pages they must match (or must not), under a ratchet per upstream
/// folder.
///
/// The tests expected to fail are listed, one file name per line, in
/// `Tests/ExpectedFailures/wpt/<folder>.txt`. A test that fails without
/// being listed fails, and so does a listed test that passes. After
/// making more pass, run `RENDER_PAGE_TIGHTEN_RATCHET=1 script/test` to
/// drop them; `RENDER_PAGE_RECORD_RATCHET=1` writes the list of a newly
/// added folder; `RENDER_PAGE_WPT_LOG=<file>` appends each test's result
/// and time there as it ends. Never add a test to a list by hand.
struct ReftestConformanceTests {
  static let folders = ["css/CSS2/box-display"]
  static let suiteRoot = ReferenceImage.packages.appending(path: "RenderPage/Suites/wpt")

  @Test(arguments: folders)
  func referenceTestsMatchExpectedFailures(folder: String) async throws {
    let directory = Self.suiteRoot.appending(path: folder)
    let names = try FileManager.default.contentsOfDirectory(atPath: directory.path())
      .filter { name in [".xht", ".html", ".htm", ".xhtml"].contains { name.hasSuffix($0) } }
      .filter { !$0.contains("-ref") }
      .sorted()
    var renderer = ReftestRenderer()
    var failures: Set<String> = []
    var total = 0
    // Pages that never finish rendering are not run, and count as failing;
    // each names its issue in the list.
    let hanging = Self.lines(
      of: ReferenceImage.packages.appending(
        path: "RenderPage/Tests/ExpectedFailures/wpt/\(folder).hangs.txt"))
    for name in names {
      guard let test = try? Reftest(file: directory.appending(path: name)) else { continue }
      total += 1
      if hanging.contains(name) {
        failures.insert(name)
        continue
      }
      let start = ContinuousClock.now
      let passes = await renderer.passes(test)
      if !passes { failures.insert(name) }
      if let log = ProcessInfo.processInfo.environment["RENDER_PAGE_WPT_LOG"] {
        // A file of its own, written as each page ends: the test's output
        // is buffered and may not reach the terminal before a timeout.
        let line = "\(name) \(passes ? "passes" : "fails") in \(ContinuousClock.now - start)\n"
        Self.append(line, to: URL(filePath: log))
      }
    }
    #expect(total > 0, "no reference tests in \(folder); run script/bootstrap")
    let listFile = ReferenceImage.packages.appending(
      path: "RenderPage/Tests/ExpectedFailures/wpt/\(folder).txt")
    let environment = ProcessInfo.processInfo.environment
    if environment["RENDER_PAGE_RECORD_RATCHET"] != nil { try Self.write(failures, to: listFile) }
    let listed = Self.lines(of: listFile)
    try ConformanceResult(
      name: "wpt css reftests", area: .css, suite: "wpt", path: folder,
      passing: total - failures.count, total: total, expectedFailures: listed.count
    ).write()
    #expect(failures.subtracting(listed).sorted() == [], "\(folder): failed without being listed")
    let unexpectedPasses = listed.subtracting(failures)
    if environment["RENDER_PAGE_TIGHTEN_RATCHET"] != nil, !unexpectedPasses.isEmpty {
      try Self.write(listed.intersection(failures), to: listFile)
    } else {
      #expect(unexpectedPasses.sorted() == [], "\(folder): listed as failing, and pass")
    }
  }

  /// The first word of each line of a list, which may follow with a
  /// comment (an issue number); empty when there is no list.
  private static func lines(of file: URL) -> Set<String> {
    let text = (try? String(contentsOf: file, encoding: .utf8)) ?? ""
    return Set(
      text.split(separator: "\n").compactMap { $0.split(separator: " ").first.map(String.init) })
  }

  private static func append(_ line: String, to file: URL) {
    if !FileManager.default.fileExists(atPath: file.path()) {
      FileManager.default.createFile(atPath: file.path(), contents: nil)
    }
    guard let handle = try? FileHandle(forWritingTo: file) else { return }
    defer { try? handle.close() }
    _ = try? handle.seekToEnd()
    try? handle.write(contentsOf: Data(line.utf8))
  }

  private static func write(_ failures: Set<String>, to file: URL) throws {
    try FileManager.default.createDirectory(
      at: file.deletingLastPathComponent(), withIntermediateDirectories: true)
    try failures.sorted().map { $0 + "\n" }.joined().write(
      to: file, atomically: true, encoding: .utf8)
  }
}

/// Renders the pages of reference tests, each reference once.
struct ReftestRenderer {
  private let pipeline = PagePipeline(viewport: Size(width: 800, height: 600))
  private var rendered: [URL: Bitmap] = [:]

  /// Whether the test renders as its matches do, within its fuzziness, and
  /// unlike its mismatches. A page that cannot be rendered fails it.
  mutating func passes(_ test: Reftest) async -> Bool {
    guard let page = await render(test.file) else { return false }
    for reference in test.matches {
      guard let expected = await render(reference), isSame(page, expected, test) else {
        return false
      }
    }
    for reference in test.mismatches {
      guard let unexpected = await render(reference), !isSame(page, unexpected, test) else {
        return false
      }
    }
    return true
  }

  private func isSame(_ page: Bitmap, _ reference: Bitmap, _ test: Reftest) -> Bool {
    guard page.width == reference.width, page.height == reference.height else { return false }
    let differing = ReferenceImage.differingPixels(
      page, reference, channelTolerance: test.maximumDifference)
    return differing <= test.maximumPixels
  }

  private mutating func render(_ file: URL) async -> Bitmap? {
    if let known = rendered[file] { return known }
    guard let tree = try? await pipeline.styledTree(ofHTMLFile: file),
      let bitmap = try? pipeline.bitmap(of: tree)
    else { return nil }
    rendered[file] = bitmap
    return bitmap
  }
}
