import DisplayList
import Foundation
import Layout
import StyleOutput
import Testing
import Typesetting

/// One case file: a styled tree, the viewport to lay it out for, and where
/// the case came from. What it must come to is the text file of the same
/// name beside it.
struct LayoutCase: Decodable {
  /// What the case shows, in a sentence.
  var description: String

  /// The specification section or web-platform-tests file the case was
  /// ported from, or "own" for a case written for this package.
  var source: String

  var viewport: Size
  var tree: StyledTree

  /// Whether the document is in quirks mode; absent means no-quirks.
  var quirksMode: Bool?

  /// The layout of the case's tree, as ``FragmentTree/dump()`` writes it.
  func dump() -> String {
    DocumentLayout(
      viewport: viewport, textMeasurer: FixedWidthTextMeasurer(),
      isQuirksMode: quirksMode ?? false
    )
    .fragmentTree(for: tree)
    .dump()
  }
}

/// A named case file, as a test argument.
struct LayoutCaseFile: CustomTestStringConvertible, Sendable {
  /// The folder under `Tests/Fixtures/` the file is in.
  var folder: String

  /// The path under that folder, without the extension.
  var name: String

  var testDescription: String { name }

  private var folderURL: URL { Fixtures.folder.appending(path: folder) }

  var expectedURL: URL { folderURL.appending(path: "\(name).txt") }

  func load() throws -> LayoutCase {
    let data = try Data(contentsOf: folderURL.appending(path: "\(name).json"))
    return try JSONDecoder().decode(LayoutCase.self, from: data)
  }

  func expected() throws -> String {
    try String(contentsOf: expectedURL, encoding: .utf8)
  }

  /// Compares what a test got with the expected file, or writes the file
  /// when recording.
  func expect(_ actual: String, sourceLocation: SourceLocation = #_sourceLocation) throws {
    if Fixtures.isRecording {
      try actual.write(to: expectedURL, atomically: true, encoding: .utf8)
    }
    let expected = try expected()
    #expect(actual == expected, sourceLocation: sourceLocation)
  }

  /// Every case file in a folder of `Tests/Fixtures/`, in alphabetical
  /// order.
  static func all(in folder: String) -> [LayoutCaseFile] {
    let url = Fixtures.folder.appending(path: folder)
    let paths = FileManager.default.subpaths(atPath: url.path()) ?? []
    return paths.filter { $0.hasSuffix(".json") }.sorted().map {
      LayoutCaseFile(folder: folder, name: String($0.dropLast(5)))
    }
  }

  /// The fragment tree cases.
  static let cases = all(in: "cases")

  /// The box tree cases.
  static let boxTrees = all(in: "box-trees")
}
