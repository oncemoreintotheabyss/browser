import Foundation

@testable import Fetch

/// wptserve's static file handler over `Suites/wpt`: a file at the URL's path, its bytes as
/// the body, with the header fields of a `<file>.headers` beside it, one `Name: value` per
/// line. Nothing is guessed from the extension.
enum WPTStaticFile {
  static func response(path: String) -> Response? {
    let file = Fixtures.suites.appending(path: "wpt" + path)
    guard let body = FileManager.default.contents(atPath: file.path(percentEncoded: false)) else {
      return nil
    }
    var headerList = HeaderList()
    let headers = file.deletingLastPathComponent()
      .appending(path: file.lastPathComponent + ".headers")
    if let text = try? String(contentsOf: headers, encoding: .isoLatin1) {
      for line in text.split(whereSeparator: \.isNewline) {
        let parts = line.split(separator: ":", maxSplits: 1)
        guard parts.count == 2 else { continue }
        let value = parts[1].trimmingCharacters(in: .whitespaces)
        headerList.append(name: String(parts[0]), value: value)
      }
    }
    return Response(
      status: 200, statusMessage: "OK", headerList: headerList, body: .bytes(Array(body)))
  }
}
