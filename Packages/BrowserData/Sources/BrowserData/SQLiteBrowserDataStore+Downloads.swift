import Foundation

/// Ended downloads are one JSON document, read and written whole: a list of
/// at most a hundred, never queried.
extension SQLiteBrowserDataStore: DownloadStore {
  private static let downloadsDocument = "downloads"

  public func saveDownload(_ record: DownloadRecord) throws {
    let records = try downloads()
    try save(DownloadRecords.adding(record, to: records), as: Self.downloadsDocument)
  }

  public func downloads() throws -> [DownloadRecord] {
    try load([DownloadRecord].self, from: Self.downloadsDocument) ?? []
  }

  public func deleteDownloads() throws {
    try connection.execute("DELETE FROM documents WHERE name = ?", [.text(Self.downloadsDocument)])
  }
}
