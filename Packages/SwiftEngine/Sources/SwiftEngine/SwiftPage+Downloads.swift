import DocumentLoader
import EngineInterface
import Foundation
import WebURL

extension SwiftPage {
  /// Ends the navigation that fetched `response` without showing it, and
  /// saves the response as a download instead. The page stays as it was.
  func download(_ response: TransportResponse, from url: WebURL) {
    cancelNavigation()
    guard let sourceURL = URL(string: url.serialized) else { return }

    let name = DownloadFilename(contentDisposition: nil, url: sourceURL)
    let download = SwiftDownload(
      response: response,
      sourceURL: sourceURL,
      fileURL: name.uniqueFileURL(in: downloadsFolder),
      fetcher: fetcher)
    downloadStarted?(download)
  }
}
