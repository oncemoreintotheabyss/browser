import EngineInterface
import Foundation

/// Starts downloads for a page: names the file, makes the download, and
/// tells the page's owner. Made before the page's `WebPage`, whose
/// navigation decider needs it, and told the page's folder and handler
/// afterwards.
@MainActor
final class WebKitDownloadStarter {
  var folder = URL.downloadsDirectory
  var started: ((any Download) -> Void)?

  /// The address of the last download started, whose cancelled navigation
  /// is not a failure.
  private(set) var lastSourceURL: URL?

  /// Starts a download of what `request` answers. A GET of the address
  /// when the page's request is not known (a response WebKit cannot show).
  func start(_ request: URLRequest, contentDisposition: String?) {
    guard let url = request.url else { return }
    let name = DownloadFilename(contentDisposition: contentDisposition, url: url)
    let fileURL = name.uniqueFileURL(in: folder)
    FileManager.default.createFile(atPath: fileURL.path(percentEncoded: false), contents: nil)
    lastSourceURL = url
    started?(WebKitDownload(request: request, sourceURL: url, fileURL: fileURL))
  }
}
