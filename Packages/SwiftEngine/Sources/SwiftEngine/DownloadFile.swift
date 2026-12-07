import Foundation

/// The file a download is written to, emptied and opened for writing.
struct DownloadFile {
  private let handle: FileHandle

  init(url: URL) throws {
    FileManager.default.createFile(atPath: url.path(percentEncoded: false), contents: nil)
    handle = try FileHandle(forWritingTo: url)
  }

  func write(_ bytes: [UInt8]) throws {
    try handle.write(contentsOf: bytes)
  }

  func close() throws {
    try handle.close()
  }
}
