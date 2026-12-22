import Testing

@testable import Fetch

/// The tentative `Unencoded-Digest` check: a response whose header names a digest of its body
/// that does not match is a network error. `WPTSubresourceIntegrityTests` runs upstream's
/// `unencoded-digest/` files against wptserve.
@Suite struct UnencodedDigestTests {
  static let goodSHA256 = "sha-256=:uU0nuZNNPgilLlLX2n2r+sSE7+N6U4DukIj3rOLvzek=:"
  static let badSHA256 = "sha-256=:vT+a3uWsoxRxVJEINKfH4XZpLqsneOzhFVY98Y3iIz0=:"

  static func response(digest: String?) -> Response {
    var response = Response(status: 200)
    if let digest { response.headerList.append(name: "Unencoded-Digest", value: digest) }
    response.body = .bytes(Array("hello world".utf8))
    return response
  }

  @Test(arguments: [
    (nil, false), (goodSHA256, false), (badSHA256, true), ("\(goodSHA256),\(badSHA256)", true),
    ("sha-1=:AAAA:", false), ("not a dictionary(", false),
  ])
  func blocksABodyWhoseDigestDoesNotMatch(digest: String?, isBlocked: Bool) async {
    let checked = await Fetcher.checkUnencodedDigest(Self.response(digest: digest))
    #expect(checked.isNetworkError == isBlocked)
  }
}
