import Foundation
import UniformTypeIdentifiers
import WebURL

extension Fetcher {
  /// "Scheme fetch": `about:blank`, `data:`, `file:`, and HTTP(S). `blob:` URLs need a blob
  /// URL store, which does not exist yet: a network error, as for any other scheme.
  ///
  /// https://fetch.spec.whatwg.org/#scheme-fetch
  func schemeFetch(_ request: inout Request) async -> Response {
    let url = request.currentURL
    switch url.scheme {
    case "about":
      guard case .opaque("blank") = url.path else {
        return .networkError("\(url.serialized) cannot be fetched")
      }
      return Response(
        statusMessage: "OK",
        headerList: [("Content-Type", "text/html;charset=utf-8")],
        body: .bytes([])
      )
    case "data":
      guard let dataURL = DataURL(url) else {
        return .networkError("the data: URL processor failed")
      }
      return Response(
        statusMessage: "OK",
        headerList: [("Content-Type", dataURL.mimeType.serialized)],
        body: .bytes(dataURL.body)
      )
    case "file":
      return Self.fileFetch(request)
    case "http", "https":
      return await httpFetch(&request)
    default:
      return .networkError("\(url.scheme): URLs cannot be fetched")
    }
  }

  /// `file:` URLs, which the standard leaves "as an exercise for the reader": a `GET` reads
  /// the file, and its extension, through UniformTypeIdentifiers, gives `Content-Type`. A
  /// file that cannot be read, a folder, and any other method are network errors.
  static func fileFetch(_ request: Request) -> Response {
    guard request.method == .get else {
      return .networkError("only GET can fetch a file: URL")
    }
    guard let fileURL = URL(string: request.currentURL.serialized), fileURL.isFileURL else {
      return .networkError("\(request.currentURL.serialized) is not a file path")
    }
    let path = fileURL.path(percentEncoded: false)
    var isFolder: ObjCBool = false
    guard FileManager.default.fileExists(atPath: path, isDirectory: &isFolder), !isFolder.boolValue,
      let data = FileManager.default.contents(atPath: path)
    else {
      return .networkError(NetworkError(.fileNotFound, "cannot read \(path)"))
    }
    var headerList = HeaderList()
    if let mimeType = UTType(filenameExtension: fileURL.pathExtension)?.preferredMIMEType {
      headerList.append(name: "Content-Type", value: mimeType)
    }
    return Response(statusMessage: "OK", headerList: headerList, body: .bytes(Array(data)))
  }
}
