import ConformanceRunner
import Foundation

/// The upstream suites `script/bootstrap` links into `Suites/`, for the ratchets that run pages.
enum ConformanceSuite {
  static let package = URL(filePath: #filePath)
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()
    .deletingLastPathComponent()

  static let root = package.appending(path: "Suites")

  /// The package's folders, for ConformanceRunner's ratchets.
  static let folders = PackageFolders(package: package)
}
