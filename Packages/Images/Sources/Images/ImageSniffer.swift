/// Works out what kind of image some bytes are, by the MIME Sniffing
/// standard's rules for images (https://mimesniff.spec.whatwg.org/).
public struct ImageSniffer: Sendable {
  /// How many bytes of a resource the standard reads before sniffing: its
  /// "resource header".
  public static let resourceHeaderLength = 1445

  public init() {}

  /// The standard's "image type pattern matching algorithm", extended with
  /// AVIF and HEIC (see the package's Decisions): the image MIME type whose
  /// signature `bytes` starts with, or `nil`.
  public func matchImageTypePattern(_ bytes: some Collection<UInt8>) -> MIMEType? {
    let header = Array(bytes.prefix(Self.resourceHeaderLength))
    let rows = ImageTypePattern.standard + ImageTypePattern.extensions
    guard let row = rows.first(where: { $0.bytes.matches(header) }) else { return nil }
    return MIMEType(parsing: row.essence)
  }

  /// The standard's "rules for sniffing images specifically": the computed
  /// MIME type of a resource fetched for an image, or `nil` when there is
  /// none (no supplied type and no signature).
  ///
  /// An XML type is trusted as supplied, so SVG is never sniffed; any other
  /// supplied type gives way to a signature, so a PNG served as `text/plain`
  /// is a PNG.
  public func computedMIMEType(of bytes: some Collection<UInt8>, supplied: MIMEType?) -> MIMEType? {
    if let supplied, supplied.isXML {
      return supplied
    }
    return matchImageTypePattern(bytes) ?? supplied
  }

  /// The computed MIME type if it is an image MIME type, else `nil`: "not an
  /// image".
  public func imageMIMEType(of bytes: some Collection<UInt8>, supplied: MIMEType?) -> MIMEType? {
    guard let computed = computedMIMEType(of: bytes, supplied: supplied), computed.isImage else {
      return nil
    }
    return computed
  }
}
