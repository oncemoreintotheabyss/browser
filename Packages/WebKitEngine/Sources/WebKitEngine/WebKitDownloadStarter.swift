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
  private let session = URLSession(configuration: .default)

  /// The address of the last download started, whose cancelled navigation
  /// is not a failure.
  private(set) var lastSourceURL: URL?

  func start(_ url: URL, contentDisposition: String?) {
    let name = DownloadFilename(contentDisposition: contentDisposition, url: url)
    let fileURL = name.uniqueFileURL(in: folder)
    FileManager.default.createFile(atPath: fileURL.path(percentEncoded: false), contents: nil)
    lastSourceURL = url
    started?(WebKitDownload(sourceURL: url, fileURL: fileURL, session: session))
  }
}
