/// The rule both stores keep downloads by: newest first, at most
/// ``DownloadRecord/keptCount``.
enum DownloadRecords {
  static func adding(_ record: DownloadRecord, to records: [DownloadRecord]) -> [DownloadRecord] {
    let sorted = (records + [record]).sorted { $0.endedAt > $1.endedAt }
    return Array(sorted.prefix(DownloadRecord.keptCount))
  }
}
