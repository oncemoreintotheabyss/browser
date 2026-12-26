import DisplayList
import Foundation

/// A display list file in `Tests/Fixtures/`.
enum Fixture: String, CaseIterable {
  case boxes
  case clipsAndTransforms = "clips-and-transforms"
  case everyCommand = "every-command"
  case glyphClips = "glyph-clips"
  case gradients
  case images
  case shadows
  case syntheticStyles = "synthetic-styles"
  case textLines = "text-lines"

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
  func displayList() throws -> DisplayList {
    try JSONDecoder().decode(DisplayList.self, from: data())
  }
}
