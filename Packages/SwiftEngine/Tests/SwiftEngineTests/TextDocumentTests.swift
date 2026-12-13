import DOM
import DisplayList
import DocumentLoader
import EngineInterface
import Foundation
import Testing
import Typesetting

@testable import SwiftEngine

/// A navigation to a text file shows its text, in a document whose body is
/// one `pre` element holding it, rather than saving it as a download.
///
/// https://html.spec.whatwg.org/multipage/document-lifecycle.html#read-text
@MainActor
@Suite struct TextDocumentTests {
  private let page = SwiftPage(
    fetcher: DocumentFetcher(transport: FixtureTransport()),
    textMeasurer: FixedWidthTextMeasurer()
  )
  private let folder = FileManager.default.temporaryDirectory
    .appending(path: "TextDocumentTests-\(UUID().uuidString)", directoryHint: .isDirectory)

  init() {
    page.viewportDidChange(to: Size(width: 800, height: 600), scale: 1)
  }

  private func url(_ name: String) -> URL {
    URL(string: FixtureTransport.url(name).serialized)!
  }

  private func startCollecting() throws -> () -> [any Download] {
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    var started: [any Download] = []
    page.downloadsFolder = folder
    page.downloadStarted = { started.append($0) }
    return { started }
  }

  @Test func aPlainTextFileIsOnePreElementHoldingItsText() async throws {
    let fetcher = DocumentFetcher(transport: FixtureTransport())
    let loaded = try await fetcher.document(at: FixtureTransport.url("plain.txt"))
    let pres = loaded.tree.dom.elements(withTagName: "pre", in: loaded.document)
    let text = pres.first.map { loaded.tree.dom.textContent(of: $0) }
    #expect(pres.count == 1)
    #expect(text == "Plain text, <b>shown</b> as it is.\n")
  }

  @Test func aPlainTextFileIsShownInsteadOfDownloaded() async throws {
    defer { try? FileManager.default.removeItem(at: folder) }
    let started = try startCollecting()

    page.load(url("plain.txt"))
    try await wait { !page.isLoading && page.rendered != nil }

    #expect(started().isEmpty)
    #expect(page.lastNavigationFailure == nil)
    #expect(page.currentURL == url("plain.txt"))
  }

  @Test func aPlainTextAttachmentIsStillSaved() async throws {
    defer { try? FileManager.default.removeItem(at: folder) }
    let started = try startCollecting()

    page.load(url("notes.attachment.txt"))
    try await wait { started().first?.state == .finished }

    #expect(started().first?.fileURL == folder.appending(path: "saved.txt"))
    #expect(page.currentURL == nil)
  }
}
