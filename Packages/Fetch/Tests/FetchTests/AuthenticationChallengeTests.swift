import Testing

@testable import Fetch

/// `WWW-Authenticate` and `Proxy-Authenticate` challenges (RFC 9110 section 11.2): a list
/// whose commas separate both challenges and a challenge's parameters.
@Suite struct AuthenticationChallengeTests {
  @Test func aBasicChallengeHasItsRealm() {
    let challenges = AuthenticationChallenge.parse(["Basic realm=\"Office proxy\""])

    #expect(
      challenges == [
        AuthenticationChallenge(scheme: "Basic", parameters: ["realm": "Office proxy"])
      ])
  }

  @Test func commasSeparateChallengesAndTheirParameters() {
    let challenges = AuthenticationChallenge.parse([
      "Digest realm=\"a\", nonce=\"n, with a comma\", Basic realm=b"
    ])

    #expect(
      challenges == [
        AuthenticationChallenge(
          scheme: "Digest", parameters: ["realm": "a", "nonce": "n, with a comma"]),
        AuthenticationChallenge(scheme: "Basic", parameters: ["realm": "b"]),
      ])
  }

  @Test func eachHeaderLineAddsChallenges() {
    let challenges = AuthenticationChallenge.parse(["Negotiate", "Basic realm=\"x\""])

    #expect(challenges.map(\.scheme) == ["Negotiate", "Basic"])
  }

  @Test func aChallengeMayCarryAToken68() {
    let challenges = AuthenticationChallenge.parse(["Negotiate YII=="])

    #expect(challenges == [AuthenticationChallenge(scheme: "Negotiate", token68: "YII==")])
  }

  @Test func parameterNamesAreCaseInsensitiveAndValuesUnescaped() {
    let challenges = AuthenticationChallenge.parse(["basic REALM = \"say \\\"hi\\\"\""])

    #expect(challenges.first?.realm == "say \"hi\"")
    #expect(challenges.first?.isScheme("Basic") == true)
  }

  @Test func whatIsNotAChallengeIsSkipped() {
    let challenges = AuthenticationChallenge.parse([", =x, Basic realm=a, \"stray\""])

    #expect(challenges == [AuthenticationChallenge(scheme: "Basic", parameters: ["realm": "a"])])
  }

  @Test func theStrongestAnsweredChallengeIsDigestWithSHA256() {
    let challenges = AuthenticationChallenge.parse([
      "Basic realm=basic, Digest realm=md5, nonce=n, Digest realm=sha, nonce=n, algorithm=SHA-256"
    ])

    #expect(AuthenticationChallenge.strongest(in: challenges)?.realm == "sha")
  }

  @Test func aSchemeNotAnsweredIsNeverTheStrongest() {
    let challenges = AuthenticationChallenge.parse(["Negotiate, Basic realm=basic"])

    #expect(AuthenticationChallenge.strongest(in: challenges)?.realm == "basic")
    #expect(AuthenticationChallenge.strongest(in: [challenges[0]]) == nil)
  }
}
