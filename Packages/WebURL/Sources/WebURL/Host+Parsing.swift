extension WebURL.Host {
  /// The host parser with *isOpaque* false, as a special URL's host is parsed: nil on failure.
  /// For an algorithm that host-parses a bare string, such as HTML's "is a registrable domain
  /// suffix of or is equal to".
  /// https://url.spec.whatwg.org/#concept-host-parser
  public init?(parsing input: String) {
    guard let host = HostParser().parse(input, isOpaque: false) else { return nil }
    self = host
  }
}
