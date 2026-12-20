import Foundation

/// A row's support decisions: a JSON array of `SupportDecision`. A missing file is no decisions.
struct SupportDecisionList {
  var file: URL

  func read() throws -> [SupportDecision] {
    guard FileManager.default.fileExists(atPath: file.path(percentEncoded: false)) else {
      return []
    }
    return try JSONDecoder().decode([SupportDecision].self, from: Data(contentsOf: file))
  }
}
