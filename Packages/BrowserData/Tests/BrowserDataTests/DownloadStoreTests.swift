import BrowserData
import Foundation
import Testing

/// Finished and failed downloads, kept for the Downloads window.
struct DownloadStoreTests {
  let report = DownloadRecord(
    sourceURL: URL(string: "https://example.com/report.pdf")!,
    fileURL: URL(filePath: "/Users/someone/Downloads/report.pdf"),
    byteCount: 1_000,
    failure: nil,
    endedAt: Date(timeIntervalSince1970: 1_800_000_000))

  @Test(arguments: StoreKind.allCases)
  func `there are no downloads until one is saved`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      let downloads = try await store.downloads()

      #expect(downloads.isEmpty)
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `saved downloads come back newest first`(kind: StoreKind) async throws {
    try await kind.withStore { store in
      let failed = DownloadRecord(
        sourceURL: URL(string: "https://example.com/big.zip")!,
        fileURL: URL(filePath: "/Users/someone/Downloads/big.zip"),
        byteCount: 0, failure: "No network.",
        endedAt: report.endedAt.addingTimeInterval(60))

      try await store.saveDownload(report)
      try await store.saveDownload(failed)

      #expect(try await store.downloads() == [failed, report])
    }
  }

  @Test(arguments: StoreKind.allCases)
  func `only the newest downloads are kept, and all can be deleted`(kind: StoreKind)
    async throws
  {
    try await kind.withStore { store in
      for offset in 0..<(DownloadRecord.keptCount + 5) {
        let record = DownloadRecord(
          sourceURL: report.sourceURL, fileURL: report.fileURL, byteCount: Int64(offset),
          failure: nil, endedAt: report.endedAt.addingTimeInterval(Double(offset)))
        try await store.saveDownload(record)
      }

      let kept = try await store.downloads()
      #expect(kept.count == DownloadRecord.keptCount)
      #expect(kept.first?.byteCount == Int64(DownloadRecord.keptCount + 4))
      try await store.deleteDownloads()
      #expect(try await store.downloads().isEmpty)
    }
  }
}
