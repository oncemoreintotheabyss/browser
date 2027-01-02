import Foundation
import Network
import Security
import WebURL

/// How tests reach web-platform-tests' wptserve without `/etc/hosts` or the system's trust
/// store: its host names connect to 127.0.0.1, and its test certificate authority is the only
/// one trusted for them.
///
/// Package access on purpose: only this package's targets (its tests and `WPTPageFetching`)
/// can make one, so the app can never resolve these names locally or trust this authority.
package struct TestServerAccess: Sendable {
  /// The domains served, such as `web-platform.test`; their subdomains are served too.
  var domains: [String]
  /// The certificate authority's certificate, DER-encoded.
  var certificateAuthority: Data

  /// - Parameter certificateAuthorityPEM: The authority's certificate in PEM; nil when it
  ///   holds none.
  package init?(domains: [String], certificateAuthorityPEM pem: String) {
    let body = pem.split(whereSeparator: \.isNewline)
      .drop { $0 != "-----BEGIN CERTIFICATE-----" }
      .dropFirst()
      .prefix { $0 != "-----END CERTIFICATE-----" }
      .joined()
    guard let der = Data(base64Encoded: body),
      SecCertificateCreateWithData(nil, der as CFData) != nil
    else { return nil }
    self.domains = domains
    certificateAuthority = der
  }

  /// Whether `host` is one of the domains or a subdomain of one.
  func serves(_ host: WebURL.Host) -> Bool {
    guard case .domain(let name) = host else { return false }
    return serves(name: name)
  }

  /// Whether the domain `name` is one of the domains or a subdomain of one, spelled with a
  /// trailing dot or not.
  func serves(name: String) -> Bool {
    let name = Self.withoutTrailingDot(name)
    return domains.contains { name == $0 || name.hasSuffix(".\($0)") }
  }

  /// A certificate and the TLS server name (RFC 6066 section 3) hold a name without the dot
  /// that ends a fully qualified one.
  private static func withoutTrailingDot(_ name: String) -> String {
    name.hasSuffix(".") ? String(name.dropLast()) : name
  }

  /// Has a WebSocket's opening handshake to `url`, when this serves its host, go to 127.0.0.1
  /// under the host's own name: in `Host`, which Network.framework takes from `headers` in
  /// place of the one it makes from the URL, and in `tls`.
  func route(_ url: inout WebURL, headers: inout HeaderList, tls: NWProtocolTLS.Options) {
    guard let host = url.host, serves(host) else { return }
    let port = url.port.map { ":\($0)" } ?? ""
    headers.append(name: "Host", value: host.serialized + port)
    configure(tls, for: host.serialized, queue: NetworkFrameworkTransport.testServerQueue)
    url.attributes.hostname = "127.0.0.1"
  }

  /// Sends `host` as the TLS server name, since the connection goes to an address, and
  /// trusts the certificate authority alone, for that name.
  func configure(_ tls: NWProtocolTLS.Options, for host: String, queue: DispatchQueue) {
    let host = Self.withoutTrailingDot(host)
    let options = tls.securityProtocolOptions
    sec_protocol_options_set_tls_server_name(options, host)
    // Every host shares 127.0.0.1 and the port, so a session resumed by address would offer
    // one host's session to another, which wptserve refuses (an SSL protocol error after a
    // cross-host redirect in `authentication-redirection.any.js`).
    sec_protocol_options_set_tls_resumption_enabled(options, false)
    sec_protocol_options_set_tls_tickets_enabled(options, false)
    let authority = certificateAuthority
    sec_protocol_options_set_verify_block(
      options,
      { _, trust, complete in
        complete(Self.evaluate(sec_trust_copy_ref(trust).takeRetainedValue(), host, authority))
      }, queue)
  }

  private static func evaluate(_ trust: SecTrust, _ host: String, _ authority: Data) -> Bool {
    guard let anchor = SecCertificateCreateWithData(nil, authority as CFData) else {
      return false
    }
    SecTrustSetPolicies(trust, SecPolicyCreateSSL(true, host as CFString))
    SecTrustSetAnchorCertificates(trust, [anchor] as CFArray)
    SecTrustSetAnchorCertificatesOnly(trust, true)
    return SecTrustEvaluateWithError(trust, nil)
  }
}
