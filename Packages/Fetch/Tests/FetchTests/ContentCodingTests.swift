import Foundation
import Testing
import WebURL

@testable import Fetch
@testable import FetchTestSupport

/// Content codings (RFC 9110 section 8.4.1) over recorded encoded bodies, and Fetch's "handle
/// content codings".
@Suite struct ContentCodingTests {
  static func bytes(_ name: String) throws -> [UInt8] {
    Array(try Data(contentsOf: Fixtures.root.appending(path: "ContentCodings/\(name)")))
  }

  static func decode(_ bytes: [UInt8], _ codings: [ContentCoding], cuts: [Int]) throws
    -> [UInt8]
  {
    let chain = try ContentDecoderChain(codings)
    var output: [UInt8] = []
    var start = 0
    for end in cuts + [bytes.count] {
      output += try chain.decode(Array(bytes[start..<end]))
      start = end
    }
    return output + (try chain.finish())
  }

  @Test(arguments: [
    ("plain.txt.gz", [ContentCoding.gzip]),
    ("plain.txt.zlib", [.deflate]),
    ("plain.txt.deflate", [.deflate]),
    ("plain.txt.br", [.brotli]),
    ("plain.txt.gz.br", [.gzip, .brotli]),
    ("plain.txt.zst", [.zstd]),
  ])
  func decodesWhateverThePieces(name: String, codings: [ContentCoding]) throws {
    let plain = try Self.bytes("plain.txt")
    let encoded = try Self.bytes(name)
    #expect(try Self.decode(encoded, codings, cuts: []) == plain)
    for cut in 0...encoded.count {
      #expect(try Self.decode(encoded, codings, cuts: [cut]) == plain, "\(name) split at \(cut)")
    }
    let byteByByte = try Self.decode(encoded, codings, cuts: Array(0..<encoded.count))
    #expect(byteByByte == plain, "\(name) one byte at a time")
  }

  @Test func corruptAndTruncatedDataFail() throws {
    #expect(throws: ContentDecodingFailure.self) {
      try Self.decode(try Self.bytes("corrupt.gz"), [.gzip], cuts: [])
    }
    #expect(throws: ContentDecodingFailure.self) {
      try Self.decode(try Self.bytes("truncated.gz"), [.gzip], cuts: [])
    }
    #expect(throws: ContentDecodingFailure.self) {
      try Self.decode(Array("not gzip at all".utf8), [.gzip], cuts: [])
    }
  }

  @Test func onlyKnownCodingsAreSupported() {
    #expect(ContentCoding.supported(["gzip", "BR"]) == [.gzip, .brotli])
    #expect(ContentCoding.supported(["zstd"]) == [.zstd])
    #expect(ContentCoding.supported(["x-gzip", "identity"]) == [.gzip])
    #expect(ContentCoding.supported(["gzip", "compress"]) == nil)
    #expect(ContentCoding.supported(["identity"]) == nil)
    #expect(ContentCoding.supported(nil) == nil)
  }

  @Test(arguments: [
    "encoded-br", "encoded-deflate", "encoded-gzip", "encoded-gzip-br", "encoded-raw-deflate",
    "encoded-x-gzip",
  ])
  func fetchDecodesTheBody(name: String) async throws {
    let response = await FetcherTests.fetch(.navigation(to: FetcherTests.web(name)))
    #expect(try await response.body?.allBytes() == Self.bytes("plain.txt"))
    #expect(response.headerList.contains("Content-Encoding"))
  }

  @Test func fetchLeavesUnknownCodingsAndEmptyBodiesAlone() async throws {
    let unknown = await FetcherTests.fetch(.navigation(to: FetcherTests.web("encoded-unknown")))
    #expect(try await unknown.body?.allBytes() == Self.bytes("plain.txt.gz"))
    let empty = await FetcherTests.fetch(.navigation(to: FetcherTests.web("encoded-empty")))
    #expect(try await empty.body?.allBytes() == [])
  }

  /// The response is handed on, and reading its body fails, as for a streamed body (#1410).
  @Test func corruptDataFailsWhenTheBodyIsRead() async {
    let response = await FetcherTests.fetch(.navigation(to: FetcherTests.web("encoded-corrupt")))
    #expect(response.status == 200)
    await #expect(throws: NetworkError.self) { try await response.body?.allBytes() }
  }

  @Test func fetchAsksForTheCodingsItDecodes() async throws {
    let network = FixtureNetwork()
    _ = await FetcherTests.fetch(
      .navigation(to: FetcherTests.web("encoded-gzip")), network: network)
    var ranged = Request.navigation(to: FetcherTests.web("encoded-gzip"))
    ranged.headerList.append(name: "Range", value: "bytes=0-")
    _ = await FetcherTests.fetch(ranged, network: network)
    let sent = network.requests.map { $0.headerList.get("Accept-Encoding") }
    #expect(sent == ["gzip, deflate, br, zstd", "identity"])
  }

  @Test func streamedBodiesAreDecodedAsTheyArrive() async throws {
    let encoded = try Self.bytes("plain.txt.br")
    let pieces = stride(from: 0, to: encoded.count, by: 7).map {
      Array(encoded[$0..<min($0 + 7, encoded.count)])
    }
    let reader = try DecodingBodyReader(Self.stream(pieces), codings: [.brotli])
    #expect(try await ResponseBody.stream(reader.stream).allBytes() == Self.bytes("plain.txt"))
    let truncated = try DecodingBodyReader(
      Self.stream([try Self.bytes("truncated.gz")]), codings: [.gzip])
    await #expect(throws: NetworkError.self) {
      try await ResponseBody.stream(truncated.stream).allBytes()
    }
  }

  static func stream(_ pieces: [[UInt8]]) -> AsyncThrowingStream<[UInt8], any Error> {
    AsyncThrowingStream { continuation in
      for piece in pieces { continuation.yield(piece) }
      continuation.finish()
    }
  }
}
