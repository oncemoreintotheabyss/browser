import Foundation
import StyleOutput

/// A styled tree file in `Tests/Fixtures/`.
enum Fixture: String, CaseIterable {
  case backgrounds
  case everyProperty = "every-property"
  case everyPropertyZoomed = "every-property-zoomed"
  case fieldset
  case formControls = "form-controls"
  case generatedContent = "generated-content"
  case gridTemplates = "grid-templates"
  case headingsAndParagraphs = "headings-and-paragraphs"
  case images
  case mathFunctions = "math-functions"
  case mixedInline = "mixed-inline"
  case namedGridLines = "named-grid-lines"
  case nestedBlocks = "nested-blocks"
  case table
  case zoomedTree = "zoomed-tree"

  /// The package's `Tests/Fixtures/` folder, found from this file's path.
  static let folder = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appending(path: "Fixtures")

  /// The file's bytes.
  func data() throws -> Data {
    try Data(contentsOf: Self.folder.appending(path: "\(rawValue).json"))
  }

  /// The file decoded.
  func styledTree() throws -> StyledTree {
    try JSONDecoder().decode(StyledTree.self, from: data())
  }
}

/// A file in `Tests/Fixtures/invalid/` that must not decode.
enum InvalidFixture: String, CaseIterable {
  case elementWithoutStyle = "element-without-style"
  case textWithChildren = "text-with-children"
  case textWithElementName = "text-with-element-name"
  case textWithReplacedContent = "text-with-replaced-content"
  case textWithSpan = "text-with-span"
  case unknownKeyword = "unknown-keyword"
  case unknownNodeKey = "unknown-node-key"
  case unknownProperty = "unknown-property"
  case unknownReplacedKey = "unknown-replaced-key"

  /// The file's bytes.
  func data() throws -> Data {
    try Data(contentsOf: Fixture.folder.appending(path: "invalid/\(rawValue).json"))
  }
}
