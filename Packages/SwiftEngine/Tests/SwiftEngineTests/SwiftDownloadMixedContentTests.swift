import DisplayList
import EngineInterface
import Foundation
import Testing
import Typesetting

@testable import SwiftEngine

/// A download started from a secure page is not saved over an insecure
/// connection, as Mixed Content's section 5.2 aborts it.
@MainActor
@Suite struct SwiftDownloadMixedContentTests {
  private let page = SwiftPage(
    fetcher: DocumentFetcher(transport: FixtureTransport()),
    textMeasurer: FixedWidthTextMeasurer()
  )
  private let folder = FileManager.default.temporaryDirectory
    .appending(
      path: "SwiftDownloadMixedContentTests-\(UUID().uuidString)", directoryHint: .isDirectory)

  private func startCollecting() throws -> () -> [any Download] {
    try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    var started: [any Download] = []
    page.downloadsFolder = folder
    page.downloadStarted = { started.append($0) }
    return { started }
  }

  private func load(_ address: String) async throws {
    page.load(URL(string: address)!)
    try await wait { !page.isLoading }
  }

  @Test func aSecurePageBlocksAResponseOverHTTP() async throws {
    defer { try? FileManager.default.removeItem(at: folder) }
    let started = try startCollecting()
    try await load("https://example.test/first.html")

    try await load("http://example.test/archive.bin")

    #expect(started().map(\.state) == [.blocked("insecure connection")])
    #expect(page.currentURL == URL(string: "https://example.test/first.html"))
  }

  @Test func aSecurePageBlocksAResponseRedirectedThroughHTTP() async throws {
    defer { try? FileManager.default.removeItem(at: folder) }
    let started = try startCollecting()
    try await load("https://example.test/first.html")

    try await load("https://example.test/via-http-archive.bin")

    #expect(started().map(\.state) == [.blocked("insecure connection")])
  }

  @Test func aSecurePageBlocksADownloadLinkRedirectedThroughHTTP() async throws {
    defer { try? FileManager.default.removeItem(at: folder) }
    let started = try startCollecting()
    page.viewportDidChange(to: Size(width: 800, height: 600), scale: 1)
    page.load(URL(string: "https://example.test/download-link-via-http.html")!)
    try await wait { !page.isLoading && page.rendered != nil }

    page.activateLink(at: Point(x: 5, y: 10))
    try await Task.sleep(for: .milliseconds(200))

    #expect(started().map(\.state) == [.blocked("insecure connection")])
  }

  @Test func keepingABlockedDownloadSavesIt() async throws {
    defer { try? FileManager.default.removeItem(at: folder) }
    let started = try startCollecting()
    try await load("https://example.test/first.html")
    try await load("http://example.test/archive.bin")
    let blocked = try #require(started().first)

    blocked.retry()
    try await wait { blocked.state == .finished }

    #expect(FileManager.default.fileExists(atPath: blocked.fileURL.path()))
  }

  @Test func anInsecurePageSavesAResponseOverHTTP() async throws {
    defer { try? FileManager.default.removeItem(at: folder) }
    let started = try startCollecting()
    try await load("http://example.test/first.html")

    page.load(URL(string: "http://example.test/archive.bin")!)
    try await wait { started().first?.state == .finished }

    #expect(started().count == 1)
  }

  @Test func aSecurePageBlocksADownloadLinkOverHTTP() async throws {
    defer { try? FileManager.default.removeItem(at: folder) }
    let started = try startCollecting()
    page.viewportDidChange(to: Size(width: 800, height: 600), scale: 1)
    page.load(URL(string: "https://example.test/insecure-download-link.html")!)
    try await wait { !page.isLoading && page.rendered != nil }

    page.activateLink(at: Point(x: 5, y: 10))
    try await Task.sleep(for: .milliseconds(200))

    #expect(started().map(\.state) == [.blocked("insecure connection")])
  }
}
