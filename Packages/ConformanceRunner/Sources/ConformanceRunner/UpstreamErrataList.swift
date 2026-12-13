import Foundation

/// A row's upstream errata: a JSON array of `Erratum`. A missing file is no errata.
struct UpstreamErrataList {
  var file: URL

  func read() throws -> [Erratum] {
    guard FileManager.default.fileExists(atPath: file.path(percentEncoded: false)) else {
      return []
    }
    return try JSONDecoder().decode([Erratum].self, from: Data(contentsOf: file))
  }
}
