import ConformanceRunner
import Foundation

/// ConformanceRunner's adapter for one encoder's folder of qifs' `encoded/qpack-06`: every file
/// the encoder wrote (`<qif>.out.<capacity>.<blocked streams>.<acknowledgement mode>`), by name.
struct InteropFiles: SuiteAdapter {
  let folder: URL

  func cases() throws -> [TestCase<URL>] {
    try FileManager.default.contentsOfDirectory(
      at: folder.resolvingSymlinksInPath(), includingPropertiesForKeys: nil
    )
    .filter { $0.lastPathComponent.contains(".out.") }
    .sorted { $0.lastPathComponent < $1.lastPathComponent }
    .map { TestCase(id: $0.lastPathComponent, input: $0) }
  }
}
