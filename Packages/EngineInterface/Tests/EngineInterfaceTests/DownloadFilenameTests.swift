import EngineInterface
import Foundation
import Testing

/// The name a download is saved under, and where.
struct DownloadFilenameTests {
  let source = URL(string: "https://example.com/files/report.pdf?version=2")!

  @Test
  func `an attachment disposition makes a response a download`() {
    #expect(DownloadFilename.isAttachment(contentDisposition: "attachment; filename=a.pdf"))
    #expect(DownloadFilename.isAttachment(contentDisposition: "Attachment"))
    #expect(!DownloadFilename.isAttachment(contentDisposition: "inline; filename=a.pdf"))
    #expect(!DownloadFilename.isAttachment(contentDisposition: nil))
  }

  @Test
  func `the disposition's filename is used, the extended one first`() {
    let quoted = DownloadFilename(
      contentDisposition: "attachment; filename=\"q 1.pdf\"", url: source)
    let extended = DownloadFilename(
      contentDisposition:
        "attachment; filename=\"plain.pdf\"; filename*=UTF-8''r%C3%A9sum%C3%A9.pdf",
      url: source)
    let bare = DownloadFilename(contentDisposition: "attachment; filename=bare.txt", url: source)

    #expect(quoted.name == "q 1.pdf")
    #expect(extended.name == "résumé.pdf")
    #expect(bare.name == "bare.txt")
  }

  @Test
  func `without a disposition filename, the URL's last path segment is used`() {
    #expect(DownloadFilename(contentDisposition: nil, url: source).name == "report.pdf")
    #expect(
      DownloadFilename(contentDisposition: nil, url: URL(string: "https://example.com/")!).name
        == "download")
  }

  @Test
  func `a name cannot leave the folder or hide itself`() {
    let sneaky = DownloadFilename(
      contentDisposition: "attachment; filename=\"../../etc/passwd\"", url: source)
    let hidden = DownloadFilename(contentDisposition: "attachment; filename=.profile", url: source)

    #expect(sneaky.name == "passwd")
    #expect(hidden.name == "profile")
  }

  @Test
  func `a name already taken in the folder gets a number`() throws {
    let folder = FileManager.default.temporaryDirectory
      .appending(path: "DownloadFilenameTests-\(UUID().uuidString)", directoryHint: .isDirectory)
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    defer { try? FileManager.default.removeItem(at: folder) }
    let name = DownloadFilename(contentDisposition: nil, url: source)

    let first = name.uniqueFileURL(in: folder)
    try Data().write(to: first)
    let second = name.uniqueFileURL(in: folder)

    #expect(first.lastPathComponent == "report.pdf")
    #expect(second.lastPathComponent == "report 2.pdf")
  }
}
