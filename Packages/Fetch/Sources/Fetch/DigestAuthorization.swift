import Infra

/// The Digest scheme's answer to a challenge: `Authorization`'s or `Proxy-Authorization`'s value, a hash of the
/// credential with the challenge's nonce and the request, so the password never crosses the
/// wire. Only `qop=auth`, or no `qop` at all, is answered; `auth-int` and `userhash` are not.
///
/// https://www.rfc-editor.org/rfc/rfc7616#section-3.4
struct DigestAuthorization {
  let value: String

  /// Nil when the challenge's algorithm or quality of protection is not one answered, or it
  /// has no nonce.
  ///
  /// - Parameters:
  ///   - uri: The request line's target, as sent.
  ///   - nonceCount: How many requests have answered this nonce, this one included.
  ///   - clientNonce: A fresh random value of the client's.
  init?(
    challenge: AuthenticationChallenge, user: String, password: String, method: String,
    uri: String, nonceCount: Int, clientNonce: String
  ) {
    guard Self.canAnswer(challenge), let algorithm = DigestAlgorithm(of: challenge),
      let nonce = challenge.parameters["nonce"]
    else { return nil }
    let realm = challenge.realm ?? ""
    let offersQop = challenge.parameters["qop"] != nil

    let secret = algorithm.hash("\(user):\(realm):\(password)")
    let requestHash = algorithm.hash("\(method):\(uri)")
    let hexCount = String(nonceCount, radix: 16)
    let count = String(repeating: "0", count: max(0, 8 - hexCount.count)) + hexCount
    let response =
      offersQop
      ? algorithm.hash("\(secret):\(nonce):\(count):\(clientNonce):auth:\(requestHash)")
      : algorithm.hash("\(secret):\(nonce):\(requestHash)")

    var fields = [
      "username=\(Self.quoted(user))", "realm=\(Self.quoted(realm))",
      "uri=\(Self.quoted(uri))", "algorithm=\(algorithm.rawValue)", "nonce=\(Self.quoted(nonce))",
    ]
    if offersQop {
      fields += ["nc=\(count)", "cnonce=\(Self.quoted(clientNonce))", "qop=auth"]
    }
    fields.append("response=\(Self.quoted(response))")
    if let opaque = challenge.parameters["opaque"] {
      fields.append("opaque=\(Self.quoted(opaque))")
    }
    value = "Digest " + fields.joined(separator: ", ")
  }

  /// A client nonce: 16 random bytes, in hex.
  static func clientNonce() -> String {
    (0..<16).map { _ in
      let byte = UInt8.random(in: 0...255)
      return (byte < 16 ? "0" : "") + String(byte, radix: 16)
    }.joined()
  }

  /// Whether `challenge` is a Digest challenge this answers: a nonce, an algorithm answered,
  /// and `qop=auth` among the qualities of protection offered, or none offered.
  static func canAnswer(_ challenge: AuthenticationChallenge) -> Bool {
    challenge.isScheme("Digest") && challenge.parameters["nonce"] != nil
      && DigestAlgorithm(of: challenge) != nil
      && (challenge.parameters["qop"] == nil || offersAuth(challenge))
  }

  /// Whether the challenge's `qop`, a comma-separated list of tokens, offers `auth`.
  private static func offersAuth(_ challenge: AuthenticationChallenge) -> Bool {
    let offered = challenge.parameters["qop"]?.split(separator: ",") ?? []
    return offered.contains { option in
      let token = String(option.filter { $0 != " " && $0 != "\t" })
      return token.isASCIICaseInsensitiveMatch("auth")
    }
  }

  /// `text` as a quoted-string, with `"` and `\` escaped (RFC 9110 section 5.6.4).
  private static func quoted(_ text: String) -> String {
    var escaped = ""
    for character in text {
      if character == "\"" || character == "\\" { escaped.append("\\") }
      escaped.append(character)
    }
    return "\"\(escaped)\""
  }
}
