import ConformanceRunner
import Foundation
import XMLSyntax

extension XMLConformanceCase {
  /// Runs the test: a `not-wf` document must be rejected, and a `valid` one accepted.
  func outcome(inCatalogFolder folder: URL) -> Outcome {
    if let skipReason { return .skip(skipReason) }
    guard let data = try? Data(contentsOf: folder.appending(path: uri)) else {
      return .error("\(uri) is missing")
    }
    guard let text = Self.utf8Text(data) else { return .skip(Self.needsEncodingDetection) }
    var reader = XMLReader(text)
    do {
      while let token = try reader.nextToken() {
        if case .declaration(let declaration) = token, !Self.isUTF8(declaration.encoding) {
          return .skip(Self.needsEncodingDetection)
        }
      }
    } catch {
      if error.code == .unsupportedDocumentType {
        return .skip(.needsFeature("the internal subset (#2593)"))
      }
      return type == "not-wf" ? .pass : .fail(expected: "well-formed", actual: "\(error)")
    }
    return type == "not-wf" ? .fail(expected: "not well-formed", actual: "well-formed") : .pass
  }

  private static let needsEncodingDetection = SkipReason.needsFeature("encoding detection (#2594)")

  /// The document as text, when it is UTF-8, without its byte order mark.
  private static func utf8Text(_ data: Data) -> String? {
    let byteOrderMark = Data([0xEF, 0xBB, 0xBF])
    let bytes = data.starts(with: byteOrderMark) ? data.dropFirst(3) : data[...]
    return String(validating: bytes, as: UTF8.self)
  }

  private static func isUTF8(_ encoding: String?) -> Bool {
    guard let encoding else { return true }
    return ["utf-8", "utf8"].contains(encoding.lowercased())
  }
}
