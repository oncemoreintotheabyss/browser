import CryptoKit
import Testing
import WPTPageFetching

@testable import Fetch

/// web-platform-tests' `fetch/content-encoding/` files that call `fetch()`, ported from their
/// scripts at commit 81d7e265a21b36ca4e752e6359d2024d8fffba78: for `gzip`, `br`, and `zstd`,
/// `<coding>-body`, `bad-<coding>-body`, and `big-<coding>-body`, and
/// `big-window-zstd-body.tentative.https.any.js`. The encoded files are the suite's, served
/// by wptserve. Every way of consuming a body (`text()`, `json()`,
/// and the rest) reads all its bytes first, so each is checked by reading them.
@Suite(.enabled(if: WPTServer.isAvailable, "needs wptserve: run script/test"))
struct WPTContentEncodingTests {
  static let bigSize = 27_000_000
  static let bigSHA256: [UInt8] = [
    74, 100, 37, 243, 147, 61, 116, 60, 241, 221, 126, 18, 24, 71, 204, 28, 50, 62, 201, 130,
    152, 225, 217, 183, 10, 201, 143, 214, 102, 155, 212, 248,
  ]

  static let consumers = ["arrayBuffer", "blob", "bytes", "formData", "json", "text"]

  /// Each coding, with its files' extension.
  static let codings = [("gzip", "gz"), ("br", "br"), ("zstd", "zst")]

  static func fetch(_ path: String) async throws -> Response {
    let page = try WPTPage(path, server: try #require(WPTServer.current))
    return await page.fetch(try #require(page.request(path)))
  }

  /// The upstream path of `<prefix><coding>-body`: the `gzip` files that are not `big-` run
  /// over plain HTTP, the rest over HTTPS.
  static func upstreamPath(_ prefix: String, _ coding: String) -> String {
    let scheme = coding == "gzip" && prefix != "big-" ? "" : ".https"
    return "wpt/fetch/content-encoding/\(coding)/\(prefix)\(coding)-body\(scheme).any.js"
  }

  @Test(arguments: codings)
  func body(coding: String, fileExtension: String) async throws {
    let directory = "/fetch/content-encoding/\(coding)/"
    var outcomes: [(name: String, passed: Bool)] = []
    for contentType in ["text", "octetstream"] {
      let response = try await Self.fetch(
        directory + "resources/foo.\(contentType).\(fileExtension)")
      let bytes = try? await response.body?.allBytes()
      outcomes.append(
        (
          "fetched \(coding) data with content type \(contentType) should be decompressed.",
          Status.isOK(response.status) && bytes?.count == 10_500
        ))
    }
    try Ratchet(upstreamPath: Self.upstreamPath("", coding)).check(outcomes)
  }

  @Test(arguments: codings)
  func bigBody(coding: String, fileExtension: String) async throws {
    let url = "/fetch/content-encoding/\(coding)/resources/big.text.\(fileExtension)"
    let whole = try await Self.fetch(url)
    let bytes = (try? await whole.body?.allBytes()) ?? []
    var outcomes = [
      (
        name: "large \(coding) data should be decompressed successfully",
        passed: Status.isOK(whole.status) && bytes.count == Self.bigSize
          && Array(SHA256.hash(data: bytes)) == Self.bigSHA256
      )
    ]
    let streamed = try await Self.fetch(url)
    let digest = try? await Self.streamDigest(streamed)
    outcomes.append(
      (
        "large \(coding) data should be decompressed successfully with byte stream",
        Status.isOK(streamed.status) && digest == Self.bigSHA256
      ))
    try Ratchet(upstreamPath: Self.upstreamPath("big-", coding)).check(outcomes)
  }

  /// The SHA-256 of a body read a chunk at a time, `nil` when it is not `bigSize` bytes.
  static func streamDigest(_ response: Response) async throws -> [UInt8]? {
    var hash = SHA256()
    var count = 0
    switch response.body {
    case .stream(let stream):
      for try await chunk in stream {
        hash.update(data: chunk)
        count += chunk.count
      }
    case .bytes(let bytes):
      hash.update(data: bytes)
      count = bytes.count
    case nil:
      return nil
    }
    return count == bigSize ? Array(hash.finalize()) : nil
  }

  /// `bad-<coding>-body`: the response arrives, and reading its body fails. The `br` file does
  /// not check that it arrives.
  @Test(arguments: codings.map(\.0))
  func badBody(coding: String) async throws {
    let url = "/fetch/content-encoding/\(coding)/resources/bad-\(coding)-body.py"
    var outcomes: [(name: String, passed: Bool)] = []
    if coding != "br" {
      let response = try await Self.fetch(url)
      outcomes.append(
        (
          "Fetching a resource with bad \(coding) content should still resolve",
          response.status == 200
        ))
    }
    for consumer in Self.consumers {
      let response = try await Self.fetch(url)
      let bytes = try? await response.body?.allBytes()
      let name =
        "Consuming the body of a resource with bad \(coding) content with \(consumer)() should reject"
      outcomes.append((name, response.status == 200 && bytes == nil))
    }
    try Ratchet(upstreamPath: Self.upstreamPath("bad-", coding)).check(outcomes)
  }

  /// `big-window-zstd-body.tentative.https.any.js`: a `zstd` frame whose window is too large to
  /// decode fails when it is read.
  @Test func bigWindowZstdBody() async throws {
    let response = try await Self.fetch("/fetch/content-encoding/zstd/resources/big.window.zst")
    let bytes = try? await response.body?.allBytes()
    let name =
      "Consuming the body of a resource with too large of a zstd window size should reject"
    try Ratchet(
      upstreamPath: "wpt/fetch/content-encoding/zstd/big-window-zstd-body.tentative.https.any.js"
    ).check([(name, Status.isOK(response.status) && bytes == nil)])
  }
}
