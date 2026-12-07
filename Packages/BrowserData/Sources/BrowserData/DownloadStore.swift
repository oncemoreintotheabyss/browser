/// Where ended downloads are kept between launches.
public protocol DownloadStore: Sendable {
  /// Adds `record`, keeping only the newest ``DownloadRecord/keptCount``.
  func saveDownload(_ record: DownloadRecord) async throws

  /// The kept downloads, newest first.
  func downloads() async throws -> [DownloadRecord]

  /// Forgets every kept download. The files stay.
  func deleteDownloads() async throws
}
