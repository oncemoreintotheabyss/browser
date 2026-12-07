public import Foundation

/// The name a download is saved under, chosen the same way by every engine:
/// the response's `Content-Disposition` filename (RFC 6266), else the last
/// segment of the URL's path, else "download". The name is reduced to a
/// single path component that is not hidden, so it cannot leave the folder.
public struct DownloadFilename: Equatable, Sendable {
  public let name: String

  public init(contentDisposition: String?, url: URL) {
    let fromDisposition = contentDisposition.flatMap(Self.filename(inDisposition:))
    let fromURL = url.lastPathComponent == "/" ? nil : url.lastPathComponent
    name = Self.safe(fromDisposition ?? fromURL ?? "") ?? "download"
  }

  /// Whether a `Content-Disposition` value asks for the response to be
  /// saved rather than shown.
  public static func isAttachment(contentDisposition: String?) -> Bool {
    let type = contentDisposition?.split(separator: ";").first
    return type?.trimmingCharacters(in: .whitespaces).lowercased() == "attachment"
  }

  /// A file in `folder` with this name that does not exist yet: the name
  /// itself, or the name with " 2", " 3", and so on before its extension.
  public func uniqueFileURL(in folder: URL) -> URL {
    let base = (name as NSString).deletingPathExtension
    let pathExtension = (name as NSString).pathExtension
    var candidate = folder.appending(path: name)
    var number = 2
    while FileManager.default.fileExists(atPath: candidate.path(percentEncoded: false)) {
      let numbered = "\(base) \(number)"
      candidate = folder.appending(
        path: pathExtension.isEmpty ? numbered : "\(numbered).\(pathExtension)")
      number += 1
    }
    return candidate
  }

  /// The `filename*` parameter (RFC 8187, UTF-8 only), else `filename`.
  private static func filename(inDisposition disposition: String) -> String? {
    let parameters = DispositionParameters(disposition)
    if let extended = parameters["filename*"], let decoded = decodeExtended(extended) {
      return decoded
    }
    return parameters["filename"]
  }

  private static func decodeExtended(_ value: String) -> String? {
    let parts = value.split(separator: "'", maxSplits: 2, omittingEmptySubsequences: false)
    guard parts.count == 3, parts[0].lowercased() == "utf-8" else { return nil }

    return String(parts[2]).removingPercentEncoding
  }

  private static func safe(_ name: String) -> String? {
    let lastComponent = name.split(whereSeparator: { $0 == "/" || $0 == "\\" }).last ?? ""
    let trimmed = String(lastComponent).trimmingCharacters(in: .whitespacesAndNewlines)
    let visible = String(trimmed.drop { $0 == "." })
    return visible.isEmpty ? nil : visible
  }
}
