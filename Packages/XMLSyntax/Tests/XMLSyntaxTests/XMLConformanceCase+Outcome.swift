import ConformanceRunner
import Foundation
import XMLDecoding
import XMLSyntax

extension XMLConformanceCase {
  /// Runs the test: a `not-wf` document must be rejected, and a `valid` one accepted.
  func outcome(inCatalogFolder folder: URL) -> Outcome {
    if let skipReason { return .skip(skipReason) }
    guard let data = try? Data(contentsOf: folder.appending(path: uri)) else {
      return .error("\(uri) is missing")
    }
    var reader = XMLReader(decoded: XMLDocumentDecoder(bytes: data).decoded)
    do {
      try reader.readToEnd()
    } catch {
      return type == "not-wf" ? .pass : .fail(expected: "well-formed", actual: "\(error)")
    }
    guard type == "not-wf" else { return .pass }
    // The error may be in an external entity, which is never read.
    if entities != "none" {
      return .skip(.notSupported(decision: Self.decision("never-fetch-external-entities-or-dtds")))
    }
    return .fail(expected: "not well-formed", actual: "well-formed")
  }
}
