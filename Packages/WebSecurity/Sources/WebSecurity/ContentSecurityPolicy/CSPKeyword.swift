/// The keyword sources, written with their quotes and lowercase, plus `'none'`.
///
/// https://w3c.github.io/webappsec-csp/#grammardef-keyword-source
public enum CSPKeyword: String, Sendable, Hashable, CaseIterable {
  case none = "'none'"
  case reportSample = "'report-sample'"
  case reportSHA256 = "'report-sha256'"
  case reportSHA384 = "'report-sha384'"
  case reportSHA512 = "'report-sha512'"
  case `self` = "'self'"
  case strictDynamic = "'strict-dynamic'"
  case trustedTypesEval = "'trusted-types-eval'"
  case unsafeAllowRedirects = "'unsafe-allow-redirects'"
  case unsafeEval = "'unsafe-eval'"
  case unsafeHashes = "'unsafe-hashes'"
  case unsafeInline = "'unsafe-inline'"
  case unsafeWebTransportHashes = "'unsafe-webtransport-hashes'"
  case wasmUnsafeEval = "'wasm-unsafe-eval'"
}
