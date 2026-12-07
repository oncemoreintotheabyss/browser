/// The hosts that bypass proxies: the exceptions list (exact names, `*.domain` and `.domain`
/// suffixes, and IPv4 prefixes like `169.254/16`), simple host names when excluded, and
/// loopback (`localhost`, `*.localhost`, `127.0.0.0/8`, `[::1]`), which never goes through
/// a proxy.
enum ProxyExceptions {
  static func isDirect(_ host: String, exceptions: [String], excludesSimpleHostnames: Bool) -> Bool
  {
    let host = host.lowercased()
    if isLoopback(host) { return true }
    if excludesSimpleHostnames, !host.contains("."), !host.contains(":") { return true }
    return exceptions.contains { matches(host, $0.lowercased()) }
  }

  static func isLoopback(_ host: String) -> Bool {
    host == "localhost" || host.hasSuffix(".localhost") || host == "[::1]"
      || matches(host, "127/8")
  }

  static func matches(_ host: String, _ exception: String) -> Bool {
    if exception.hasPrefix("*.") { return host.hasSuffix(exception.dropFirst(1)) }
    if exception.hasPrefix(".") { return host.hasSuffix(exception) }
    if let (prefix, bits) = ipv4Prefix(exception), let address = ipv4(host) {
      let mask: UInt32 = bits == 0 ? 0 : ~0 << (32 - bits)
      return address & mask == prefix & mask
    }
    return host == exception
  }

  /// `169.254/16` as the address 169.254.0.0 and 16 bits.
  static func ipv4Prefix(_ exception: String) -> (UInt32, Int)? {
    let parts = exception.split(separator: "/")
    guard parts.count == 2, let bits = Int(parts[1]), (0...32).contains(bits) else { return nil }
    let octets = parts[0].split(separator: ".").compactMap { UInt8($0) }
    guard (1...4).contains(octets.count) else { return nil }
    let padded = octets + Array(repeating: 0, count: 4 - octets.count)
    return (padded.reduce(0) { $0 << 8 | UInt32($1) }, bits)
  }

  /// A dotted IPv4 address as a number.
  static func ipv4(_ host: String) -> UInt32? {
    let octets = host.split(separator: ".", omittingEmptySubsequences: false).compactMap {
      UInt8($0)
    }
    guard octets.count == 4, host.split(separator: ".").count == 4 else { return nil }
    return octets.reduce(0) { $0 << 8 | UInt32($1) }
  }
}
