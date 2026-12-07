import DocumentLoader
import EngineInterface
import Foundation
import WebURL

extension SwiftPage {
  /// Ends the navigation that fetched `response` without showing it, and
  /// saves the response as a download instead. The page stays as it was.
  ///
  /// - Parameter suggestedName: A link's `download` attribute, which names
  ///   the file when the response's `Content-Disposition` does not.
  func download(_ response: TransportResponse, from url: WebURL, suggestedName: String? = nil) {
    cancelNavigation()
    guard let sourceURL = URL(string: url.serialized) else { return }

    let name = Self.filename(for: response, from: sourceURL, suggestedName: suggestedName)
    let download = SwiftDownload(
      response: response,
      sourceURL: sourceURL,
      fileURL: name.uniqueFileURL(in: downloadsFolder),
      fetcher: fetcher)
    downloadStarted?(download)
  }

  /// Saves what `url` answers, whatever its type, as a link with a
  /// `download` attribute asks. The page does not navigate. A fetch that
  /// fails starts no download.
  func downloadLink(_ url: WebURL, suggestedName: String) {
    Task { [weak self, fetcher] in
      let loader = DocumentLoader(transport: fetcher.transport)
      guard let response = try? await loader.response(for: url) else { return }

      self?.download(response, from: url, suggestedName: suggestedName)
    }
  }

  /// The response's own filename when it gives one, else the suggested
  /// name, else the URL's, as HTML's download algorithm orders them.
  private static func filename(
    for response: TransportResponse, from sourceURL: URL, suggestedName: String?
  ) -> DownloadFilename {
    let disposition = response.contentDisposition
    let namesItself = disposition?.lowercased().contains("filename") == true
    guard !namesItself, let suggestedName, !suggestedName.isEmpty,
      let encoded = suggestedName.addingPercentEncoding(withAllowedCharacters: .alphanumerics)
    else { return DownloadFilename(contentDisposition: disposition, url: sourceURL) }

    return DownloadFilename(
      contentDisposition: "attachment; filename*=UTF-8''\(encoded)", url: sourceURL)
  }
}
