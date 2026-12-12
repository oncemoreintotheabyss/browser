import DOM
import DocumentParser
import Foundation
import TextEncoding
import WebURL

@testable import DocumentLoader

/// Loads a page of `Suites/wpt` the way web-platform-tests' server sends it: with the
/// `Content-Type` of its `.headers` file if it has one, otherwise as `text/html` with no
/// `charset`, from an `http` URL (so no UTF-8 detection).
enum WPTDocument {
  static let folder = Ratchet.suites.appending(path: "wpt")

  /// `defaultEncoding` stands in for a parent document's encoding, which the sniffing
  /// algorithm uses for a same-origin frame (step 6).
  static func load(_ path: String, defaultEncoding: Encoding = .windows1252) throws
    -> LoadedDocument
  {
    let file = Self.file(at: path)
    guard let body = FileManager.default.contents(atPath: file.path()),
      let url = WebURL("http://web-platform.test/\(path)")
    else { throw CocoaError(.fileReadNoSuchFile) }
    let response = TransportResponse(
      url: url,
      contentType: HeadersFile.contentType(for: file) ?? "text/html",
      body: Array(body)
    )
    return try DocumentLoader(defaultEncoding: defaultEncoding).document(from: response)
  }

  /// The file served at `path`. What a server script (`.py`) sends is ported by hand to
  /// `Tests/Fixtures/WPT/` at the script's path, with a `.headers` file; anything else is
  /// upstream's file.
  static func file(at path: String) -> URL {
    let ported = WPTPortedTests.folder.appending(path: path)
    guard path.hasSuffix(".py"), FileManager.default.fileExists(atPath: ported.path()) else {
      return folder.appending(path: path)
    }
    return ported
  }

  /// The element with the ID `name`, or else the first element with that tag name.
  static func element(_ name: String, in loaded: LoadedDocument) -> NodeID? {
    let dom = loaded.tree.dom
    return dom.element(withID: name, in: loaded.document)
      ?? dom.elements(withTagName: name, in: loaded.document).first
  }
}
