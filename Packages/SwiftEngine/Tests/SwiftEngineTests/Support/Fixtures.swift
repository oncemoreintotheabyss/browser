import Foundation
import Layout

/// Where the fixtures are: this package's `Tests/Fixtures/`, and other
/// packages' fixtures by their path from `Packages/`.
enum Fixtures {
  /// This package's `Tests/Fixtures/` folder, found from this file's path.
  static let folder = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appending(path: "Fixtures")

  /// The `Packages/` folder.
  static let packages =
    folder
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

  /// One of Layout's fragment trees for Paint, laid out with the fixed width
  /// measurer in an 800 by 600 viewport.
  static func layoutFragmentTree(_ name: String) throws -> FragmentTree {
    let url = packages.appending(path: "Layout/Tests/Fixtures/fragment-trees/\(name).json")
    return try JSONDecoder().decode(FragmentTree.self, from: Data(contentsOf: url))
  }

  /// A page in `Tests/Fixtures/pages/`.
  static func page(_ name: String) -> URL {
    folder.appending(path: "pages/\(name)")
  }
}
