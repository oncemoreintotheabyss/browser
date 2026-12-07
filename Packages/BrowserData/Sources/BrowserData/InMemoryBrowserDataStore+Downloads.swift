extension InMemoryBrowserDataStore: DownloadStore {
  public func saveDownload(_ record: DownloadRecord) {
    downloadRecords = DownloadRecords.adding(record, to: downloadRecords)
  }

  public func downloads() -> [DownloadRecord] {
    downloadRecords
  }

  public func deleteDownloads() {
    downloadRecords = []
  }
}
