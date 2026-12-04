import CryptoKit
import Foundation

/// Matching inline content against a source list (sections 6.7.3.2 and 6.7.3.3).
enum CSPElementMatching {
  /// Does the list allow all inline behavior of `type`? Only with `'unsafe-inline'`, and not
  /// when a nonce or hash is present, nor `'strict-dynamic'` for scripts.
  ///
  /// https://w3c.github.io/webappsec-csp/#allow-all-inline
  static func allowsAllInline(_ list: [CSPSourceExpression], _ type: CSPInlineType) -> Bool {
    var allowAllInline = false
    for expression in list {
      switch expression {
      case .nonce, .hash:
        return false
      case .keyword(.strictDynamic) where [.script, .scriptAttribute, .navigation].contains(type):
        return false
      case .keyword(.unsafeInline):
        allowAllInline = true
      default:
        break
      }
    }
    return allowAllInline
  }

  /// Does the element match the source list for `type` and `source`?
  ///
  /// https://w3c.github.io/webappsec-csp/#match-element-to-source-list
  static func matches(
    _ element: CSPInlineElement?,
    _ list: [CSPSourceExpression],
    _ type: CSPInlineType,
    source: String
  ) -> Bool {
    if allowsAllInline(list, type) { return true }
    if type == .script || type == .style, let element, element.isNonceable {
      if list.contains(where: { $0 == .nonce(element.nonce) }) { return true }
    }
    guard type == .script || type == .style || list.contains(.keyword(.unsafeHashes)) else {
      return false
    }

    let bytes = Data(source.utf8)
    for expression in list {
      switch expression {
      case .keyword(.strictDynamic):
        if type == .script, let element, !element.isParserInserted { return true }
      case .hash(let algorithm, let expected):
        let normalized = expected.replacing("-", with: "+").replacing("_", with: "/")
        if digest(bytes, algorithm).base64EncodedString() == normalized { return true }
      default:
        break
      }
    }
    return false
  }

  /// The digest of `bytes` with `algorithm`, through CryptoKit.
  static func digest(_ bytes: Data, _ algorithm: CSPHashAlgorithm) -> Data {
    switch algorithm {
    case .sha256: Data(SHA256.hash(data: bytes))
    case .sha384: Data(SHA384.hash(data: bytes))
    case .sha512: Data(SHA512.hash(data: bytes))
    }
  }
}
