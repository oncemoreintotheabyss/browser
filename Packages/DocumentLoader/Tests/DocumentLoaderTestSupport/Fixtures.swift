import Foundation

/// Where the fixture files are.
public enum Fixtures {
  /// This package's `Tests/Fixtures/` folder, found from this file's path.
  public static let folder = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .appending(path: "Fixtures")
}
