import DocumentLoader
import EngineInterface
import Foundation
import WebSecurity
import WebURL

extension SwiftPage {
  /// Ends the navigation that fetched `response` without showing it, and
  /// saves the response as a download instead, unless Mixed Content aborts
  /// it, when the download is listed as blocked. The page stays as it was.
  ///
  /// - Parameters:
  ///   - source: The URL of the document shown when the navigation started.
  ///   - suggestedName: A link's `download` attribute, which names the file
  ///     when the response's `Content-Disposition` does not.
  func download(
    _ response: TransportResponse, from url: WebURL, source: WebURL?, suggestedName: String? = nil
  ) {
    cancelNavigation()
    guard !Self.isAborted(from: source, through: response.urlList) else {
      return reportBlocked(
        url, disposition: response.contentDisposition, suggestedName: suggestedName)
    }
    guard let sourceURL = URL(string: url.serialized) else { return }

    let name = Self.filename(
      disposition: response.contentDisposition, from: sourceURL, suggestedName: suggestedName)
    let download = SwiftDownload(
      response: response,
      sourceURL: sourceURL,
      fileURL: name.uniqueFileURL(in: downloadsFolder),
      fetcher: fetcher)
    downloadStarted?(download)
  }

  /// Saves what `url` answers, whatever its type, as a link with a
  /// `download` attribute asks, writing it as it arrives. The page does not
  /// navigate. A fetch that fails starts no download; one that Mixed
  /// Content aborts is listed as blocked.
  func downloadLink(_ url: WebURL, suggestedName: String) {
    let source = history.current?.url
    guard !Self.isAborted(from: source, through: [url]) else {
      return reportBlocked(url, disposition: nil, suggestedName: suggestedName)
    }

    Task { [weak self, fetcher] in
      guard let stream = try? await fetcher.stream(url), let self else { return }
      guard !Self.isAborted(from: source, through: stream.urlList) else {
        return reportBlocked(
          url, disposition: stream.contentDisposition, suggestedName: suggestedName)
      }
      guard let sourceURL = URL(string: url.serialized) else { return }

      let name = Self.filename(
        disposition: stream.contentDisposition, from: sourceURL, suggestedName: suggestedName)
      let download = SwiftDownload(
        stream: stream, sourceURL: sourceURL,
        fileURL: name.uniqueFileURL(in: downloadsFolder), fetcher: fetcher)
      downloadStarted?(download)
    }
  }

  /// Lists a download Mixed Content blocked, named as it would have been
  /// saved, so the user sees it and can keep it.
  private func reportBlocked(_ url: WebURL, disposition: String?, suggestedName: String?) {
    guard let sourceURL = URL(string: url.serialized) else { return }
    let name = Self.filename(
      disposition: disposition, from: sourceURL, suggestedName: suggestedName)
    let download = SwiftDownload(
      blocked: "insecure connection", sourceURL: sourceURL,
      fileURL: name.uniqueFileURL(in: downloadsFolder), fetcher: fetcher)
    downloadStarted?(download)
  }

  /// Does Mixed Content abort a download started from the document at
  /// `source` and fetched through `urls`, the response's URL list? Yes when
  /// `source` is potentially trustworthy and one of `urls` is not.
  ///
  /// https://w3c.github.io/webappsec-mixed-content/#html
  private static func isAborted(from source: WebURL?, through urls: [WebURL]) -> Bool {
    guard let source else { return false }

    return MixedContent(clientOrigin: source.origin)
      .shouldAbortNavigationOrDownload(sourceDocumentURL: source, responseURLList: urls)
  }

  /// The response's own filename when it gives one, else the suggested
  /// name, else the URL's, as HTML's download algorithm orders them.
  private static func filename(
    disposition: String?, from sourceURL: URL, suggestedName: String?
  ) -> DownloadFilename {
    let namesItself = disposition?.lowercased().contains("filename") == true
    guard !namesItself, let suggestedName, !suggestedName.isEmpty,
      let encoded = suggestedName.addingPercentEncoding(withAllowedCharacters: .alphanumerics)
    else { return DownloadFilename(contentDisposition: disposition, url: sourceURL) }

    return DownloadFilename(
      contentDisposition: "attachment; filename*=UTF-8''\(encoded)", url: sourceURL)
  }
}
