import Foundation
import Network
import Security

@testable import Fetch
@testable import FetchTestSupport

/// wptserve's certificate for `web-platform.test`, for a server of a test's own, and what a
/// client needs to trust it.
enum WPTCertificate {
  private static let folder = "tools/certs"

  /// TLS options for a server that has the certificate.
  static func serverOptions() throws -> NWProtocolTLS.Options {
    let certificate = try item(
      in: "web-platform.test.pem", as: SecCertificate.self, SecCertificateGetTypeID())
    let key = try item(in: "web-platform.test.key", as: SecKey.self, SecKeyGetTypeID())
    guard let identity = SecIdentityCreate(nil, certificate, key),
      let served = sec_identity_create(identity)
    else { throw CocoaError(.fileReadCorruptFile) }
    let options = NWProtocolTLS.Options()
    sec_protocol_options_set_local_identity(options.securityProtocolOptions, served)
    return options
  }

  /// TLS options for a client that trusts the certificate's authority, and no other.
  static func clientOptions() throws -> NWProtocolTLS.Options {
    let options = NWProtocolTLS.Options()
    try access().configure(
      options, for: "web-platform.test", queue: DispatchQueue(label: "WPTCertificate"))
    return options
  }

  /// How a network reaches a server with the certificate by its host names.
  static func access() throws -> TestServerAccess {
    let pem = String(decoding: try bytes(of: "cacert.pem"), as: UTF8.self)
    guard
      let access = TestServerAccess(domains: ["web-platform.test"], certificateAuthorityPEM: pem)
    else { throw CocoaError(.fileReadCorruptFile) }
    return access
  }

  private static func bytes(of file: String) throws -> Data {
    try Data(contentsOf: Fixtures.suites.appending(path: "wpt/\(folder)/\(file)"))
  }

  /// The one certificate or key in a PEM file, kept out of every keychain.
  private static func item<Item: AnyObject>(
    in file: String, as type: Item.Type, _ typeID: CFTypeID
  ) throws -> Item {
    var items: CFArray?
    let status = SecItemImport(
      try bytes(of: file) as CFData, nil, nil, nil, [], nil, nil, &items)
    guard status == errSecSuccess, let first = (items as? [CFTypeRef])?.first,
      CFGetTypeID(first) == typeID
    else {
      throw NSError(domain: NSOSStatusErrorDomain, code: Int(status))
    }
    return unsafeDowncast(first, to: type)
  }
}
