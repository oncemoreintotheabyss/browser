import Testing

@testable import Fetch

/// The Digest scheme's `Authorization` value, checked against RFC 7616 section 3.9.1's
/// example: Mufasa's `GET /dir/index.html`.
@Suite struct DigestAuthorizationTests {
  static let mufasa = ProxyCredential(user: "Mufasa", password: "Circle of Life")
  static let clientNonce = "f2/wE4q74E6zIJEtWaHKaf5wv/H5QzzpXusqGemxURZJ"

  static func challenge(algorithm: String?, qop: String? = "auth, auth-int")
    -> AuthenticationChallenge
  {
    var parameters = [
      "realm": "http-auth@example.org",
      "nonce": "7ypf/xlj9XXwfDPEoM4URrv/xwf94BcCAzFZH4GiTo0v",
      "opaque": "FQhe/qaU925kfnzjCev0ciny7QMkPqMAFRtzCUYo5tdS",
    ]
    parameters["algorithm"] = algorithm
    parameters["qop"] = qop
    return AuthenticationChallenge(scheme: "Digest", parameters: parameters)
  }

  static func authorization(_ challenge: AuthenticationChallenge) -> String? {
    DigestAuthorization(
      challenge: challenge, user: mufasa.user, password: mufasa.password, method: "GET",
      uri: "/dir/index.html",
      nonceCount: 1, clientNonce: clientNonce
    )?.value
  }

  @Test func md5MatchesTheRFCsExample() {
    let value = Self.authorization(Self.challenge(algorithm: "MD5"))

    #expect(
      value
        == "Digest username=\"Mufasa\", realm=\"http-auth@example.org\", "
        + "uri=\"/dir/index.html\", algorithm=MD5, "
        + "nonce=\"7ypf/xlj9XXwfDPEoM4URrv/xwf94BcCAzFZH4GiTo0v\", nc=00000001, "
        + "cnonce=\"f2/wE4q74E6zIJEtWaHKaf5wv/H5QzzpXusqGemxURZJ\", qop=auth, "
        + "response=\"8ca523f5e9506fed4657c9700eebdbec\", "
        + "opaque=\"FQhe/qaU925kfnzjCev0ciny7QMkPqMAFRtzCUYo5tdS\"")
  }

  @Test func sha256MatchesTheRFCsExample() {
    let value = Self.authorization(Self.challenge(algorithm: "SHA-256"))

    #expect(
      value?.contains(
        "response=\"753927fa0e85d155564e2e272a28d1802ca10daf4496794697cf8db5856cb6c1\"") == true)
    #expect(value?.contains("algorithm=SHA-256") == true)
  }

  @Test func noAlgorithmMeansMD5() {
    let value = Self.authorization(Self.challenge(algorithm: nil))

    #expect(value?.contains("response=\"8ca523f5e9506fed4657c9700eebdbec\"") == true)
  }

  @Test func anUnknownAlgorithmIsNotAnswered() {
    #expect(Self.authorization(Self.challenge(algorithm: "SHA-512-256-sess")) == nil)
  }

  @Test func aChallengeOfferingOnlyAuthIntIsNotAnswered() {
    #expect(Self.authorization(Self.challenge(algorithm: "MD5", qop: "auth-int")) == nil)
  }

  @Test func withoutQopTheResponseHasNoClientNonce() throws {
    let value = try #require(Self.authorization(Self.challenge(algorithm: "MD5", qop: nil)))

    #expect(!value.contains("cnonce"))
    #expect(!value.contains("nc="))
  }

  @Test func theUserNameIsQuotedSafely() {
    let credential = ProxyCredential(user: "a\"b\\c", password: "x")

    let value = DigestAuthorization(
      challenge: Self.challenge(algorithm: "MD5"), user: credential.user,
      password: credential.password, method: "GET", uri: "/", nonceCount: 1, clientNonce: "n"
    )?.value

    #expect(value?.hasPrefix("Digest username=\"a\\\"b\\\\c\", ") == true)
  }
}
