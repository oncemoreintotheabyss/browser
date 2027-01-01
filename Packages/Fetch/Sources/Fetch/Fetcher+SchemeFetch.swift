import Foundation
import UniformTypeIdentifiers
import WebURL

extension Fetcher {
  /// "Scheme fetch": `about:blank`, `blob:` (from the request's blob URL entry), `data:`,
  /// `file:`, and HTTP(S).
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
    case "blob":
      return Self.blobFetch(request)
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
  /// file that cannot be read, a folder, any other method, and a request from a document that
  /// is no file itself are network errors.
  static func fileFetch(_ request: Request) -> Response {
    guard mayReadFiles(request) else {
      return .networkError(NetworkError(.blocked, "a web page may not read a file: URL"))
    }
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

  /// Whether `request` may read the reader's files: one from a `file:` document, or from a
  /// srcdoc document inside one, or the browser's own navigation of a tab, as from the address
  /// bar. Everything else may not, whoever made it: a request with no client, and one from a
  /// `data:`, `blob:`, or `about:` document, which any page can make. A web page would
  /// otherwise read the files that are scripts and stylesheets, and learn which others exist.
  private static func mayReadFiles(_ request: Request) -> Bool {
    guard let client = request.client else {
      return request.isBrowserInitiated && request.isTopLevelNavigation
    }
    return (client.srcdocAncestorURL ?? client.creationURL).scheme == "file"
  }
}
