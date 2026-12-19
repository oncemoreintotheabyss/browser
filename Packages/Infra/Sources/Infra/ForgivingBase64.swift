/// Infra's forgiving-base64: base64 that tolerates ASCII whitespace and missing padding when
/// decoding, as `atob()` and `data:` URLs need.
///
/// https://infra.spec.whatwg.org/#forgiving-base64
public enum ForgivingBase64 {
  /// The 64 characters, in the order of the values they stand for.
  static let alphabet = Array(
    "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/".unicodeScalars)
}
