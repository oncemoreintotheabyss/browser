import CryptoKit
import Infra

/// A Digest challenge's `algorithm`: the hash its response is made with. The `-sess` variants
/// are not answered.
///
/// https://www.rfc-editor.org/rfc/rfc7616#section-3.3
enum DigestAlgorithm: String {
  case md5 = "MD5"
  case sha256 = "SHA-256"

  /// The algorithm a challenge names; MD5 when it names none, nil when it names one not
  /// answered.
  init?(of challenge: AuthenticationChallenge) {
    guard let name = challenge.parameters["algorithm"] else {
      self = .md5
      return
    }
    if name.isASCIICaseInsensitiveMatch("MD5") {
      self = .md5
    } else if name.isASCIICaseInsensitiveMatch("SHA-256") {
      self = .sha256
    } else {
      return nil
    }
  }

  /// The hash of `text`'s UTF-8, in lowercase hex.
  func hash(_ text: String) -> String {
    let bytes = Array(text.utf8)
    let digest: [UInt8] =
      switch self {
      case .md5: Array(Insecure.MD5.hash(data: bytes))
      case .sha256: Array(SHA256.hash(data: bytes))
      }
    return digest.map { ($0 < 16 ? "0" : "") + String($0, radix: 16) }.joined()
  }
}
