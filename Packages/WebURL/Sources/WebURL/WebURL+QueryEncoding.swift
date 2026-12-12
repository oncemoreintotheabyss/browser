extension WebURL {
  /// A legacy encoding for the query of a special URL, which HTML passes to
  /// the URL parser as the document's encoding. Without one, the query is
  /// UTF-8, as it always is for the `URL` interface.
  ///
  /// It is a protocol so that this package depends on no encoder: a
  /// conformer wraps the Encoding Standard's encoder of the output encoding.
  public protocol QueryEncoding: Sendable {
    /// Runs the Encoding Standard's "encode or fail" over `query` with a new
    /// encoder until the input ends: one run for each scalar value the
    /// encoding lacks, and a last run without one.
    ///
    /// https://encoding.spec.whatwg.org/#encode-or-fail
    func encodeOrFail(_ query: String) -> [EncodedQueryRun]
  }

  /// The bytes "encode or fail" wrote before it stopped, and the scalar value
  /// it stopped at, or nil when it reached the end of the input.
  public struct EncodedQueryRun: Sendable, Hashable {
    public var bytes: [UInt8]
    public var unencodable: Unicode.Scalar?

    public init(bytes: [UInt8], unencodable: Unicode.Scalar?) {
      self.bytes = bytes
      self.unencodable = unencodable
    }
  }
}
