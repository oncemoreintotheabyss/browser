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

  /// The engine would not fetch it, for the reason given, described for
  /// people: a download from a secure page over an insecure connection,
  /// which Mixed Content blocks. Nothing was saved. ``Download/retry()``
  /// fetches it anyway, when the user chooses to keep it.
  case blocked(String)
}
