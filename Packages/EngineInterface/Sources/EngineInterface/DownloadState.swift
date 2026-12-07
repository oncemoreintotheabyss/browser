/// Where a download is in its life.
public enum DownloadState: Equatable, Sendable {
  /// Bytes are arriving.
  case inProgress

  /// The whole file is saved at ``Download/fileURL``.
  case finished

  /// It stopped on an error, described for people. It can be retried.
  case failed(String)

  /// It was cancelled. It can be retried.
  case cancelled
}
