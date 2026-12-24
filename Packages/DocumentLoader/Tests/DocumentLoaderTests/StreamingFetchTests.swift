import DocumentLoaderTestSupport
import Fetch
import Testing
import WebURL

@testable import DocumentLoader

/// Fetching a response's body as it arrives, for downloads.
struct StreamingFetchTests {
  @Test func theBodyArrivesInChunksThatMakeTheWhole() async throws {
    let url = WebURL("https://example.test/report.txt")!

    let streamed = try await FixtureNetwork.transport.fetchStreaming(url)
    var bytes: [UInt8] = []
    for try await chunk in streamed.body {
      bytes += chunk
    }
    let whole = try await FixtureNetwork.transport.fetch(url)

    #expect(bytes == whole.body)
    #expect(streamed.contentDisposition == whole.contentDisposition)
    #expect(streamed.url == url)
  }

  @Test func aTransportThatCannotStreamHandsOverTheWholeBodyAtOnce() async throws {
    let transport = WholeBodyTransport()

    let streamed = try await transport.fetchStreaming(WebURL("https://example.test/")!)
    var chunks: [[UInt8]] = []
    for try await chunk in streamed.body {
      chunks.append(chunk)
    }

    #expect(chunks == [[1, 2, 3]])
    #expect(streamed.expectedLength == 3)
  }
}

/// A transport with only `fetch`, as test fakes elsewhere are.
private struct WholeBodyTransport: HTTPTransport {
  func fetch(_ url: WebURL) async throws -> TransportResponse {
    TransportResponse(url: url, contentType: "application/octet-stream", body: [1, 2, 3])
  }
}
