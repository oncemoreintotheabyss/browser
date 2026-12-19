/// Infra's forgiving-base64, as a window's `atob()` and `btoa()` need it.
///
/// The page supplies it, so that neither this seam nor a script engine depends on a base64
/// implementation, and every base64 is decoded by one.
///
/// https://infra.spec.whatwg.org/#forgiving-base64
public protocol Base64Encoding {
  /// Infra's "forgiving-base64 decode": the bytes `data` encodes, or nil for failure, which
  /// `atob()` throws as an `InvalidCharacterError`.
  ///
  /// https://infra.spec.whatwg.org/#forgiving-base64-decode
  func forgivingBase64Decode(_ data: String) -> [UInt8]?

  /// Infra's "forgiving-base64 encode": `data` as base64, with padding.
  ///
  /// https://infra.spec.whatwg.org/#forgiving-base64-encode
  func forgivingBase64Encode(_ data: [UInt8]) -> String
}
