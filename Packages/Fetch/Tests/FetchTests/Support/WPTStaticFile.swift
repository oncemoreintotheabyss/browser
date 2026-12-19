import Foundation
import Infra

@testable import Fetch

/// wptserve's static file handler over `Suites/wpt`: a file at the URL's path, its bytes as
/// the body, with the header fields of a `<file>.headers` beside it, one `Name: value` per
/// line. Nothing is guessed from the extension. An `.asis` file is a whole response, read by
/// the HTTP/1.1 parser the real network uses.
enum WPTStaticFile {
  /// `nil` when there is no such file, and for a Python handler, which wptserve runs rather
  /// than serves: those the tests need are ported one by one.
  static func response(
    path: String,
    status: Int = 200,
    isHeadRequest: Bool = false
  ) throws -> Response? {
    let file = Fixtures.suites.appending(path: "wpt" + path)
    guard file.pathExtension != "py",
      let body = FileManager.default.contents(atPath: file.path(percentEncoded: false))
    else {
      return nil
    }
    if file.pathExtension == "asis" {
      return try parse(Array(body), isHeadRequest: isHeadRequest)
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
    guard status != 200 else {
      return Response(
        status: 200, statusMessage: "OK", headerList: headerList, body: .bytes(Array(body)))
    }
    // Another status, given by the `status()` pipe, goes through the parser as it is written,
    // so an interim 1xx is read as one.
    var head = "HTTP/1.1 \(status) WPT\r\n"
    for header in headerList { head += "\(header.name): \(header.value)\r\n" }
    head += "Content-Length: \(body.count)\r\n\r\n"
    return try parse(head.isomorphicEncoded() + Array(body), isHeadRequest: isHeadRequest)
  }

  /// A response written by hand, as the server closes the connection after it.
  static func parse(_ bytes: [UInt8], isHeadRequest: Bool = false) throws -> Response {
    var parser = HTTP1ResponseParser(isHeadRequest: isHeadRequest)
    parser.append(bytes)
    guard let response = try parser.response(isEndOfStream: true) else {
      throw NetworkError(.badServerResponse, "an incomplete response")
    }
    return response
  }
}
