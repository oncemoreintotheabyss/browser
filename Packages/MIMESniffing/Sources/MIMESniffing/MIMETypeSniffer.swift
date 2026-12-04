/// The MIME Sniffing Standard's algorithms that work out a resource's computed MIME type from
/// its resource header (its first 1445 bytes) and its metadata.
///
/// https://mimesniff.spec.whatwg.org/#determining-the-computed-mime-type-of-a-resource
public struct MIMETypeSniffer: Sendable {
  /// How many bytes of a resource the algorithms read: the length of a "resource header".
  ///
  /// https://mimesniff.spec.whatwg.org/#reading-the-resource-header
  public static let resourceHeaderLength = 1445

  /// The image and audio or video essences "supported by the user agent", which steps 5 and 7
  /// of the MIME type sniffing algorithm sniff past. By default, the image types this package's
  /// image table names, and no audio or video type: the engine plays none yet.
  public var supportedEssences: Set<String>

  public init(supportedEssences: Set<String> = Self.imageTableEssences) {
    self.supportedEssences = supportedEssences
  }

  /// The essences the image type pattern table, with this package's extension, can return.
  public static let imageTableEssences = Set(TypePattern.image.map(\.essence))

  /// The MIME type sniffing algorithm: the computed MIME type of a resource whose first bytes
  /// are `bytes`. Sniffing in a browsing context uses it as it is.
  ///
  /// https://mimesniff.spec.whatwg.org/#mime-type-sniffing-algorithm
  public func computedMIMEType(
    of bytes: some Collection<UInt8>,
    metadata: ResourceMetadata
  ) -> MIMEType {
    let header = Self.resourceHeader(bytes)
    guard let supplied = metadata.suppliedMIMEType, !Self.isUnknown(supplied) else {
      return unknownMIMEType(of: header, sniffsScriptable: !metadata.isNoSniff)
    }
    if supplied.isXML || supplied.isHTML { return supplied }
    if metadata.isNoSniff { return supplied }
    if metadata.checksForApacheBug { return textOrBinary(header) }
    if supplied.isImage, supportedEssences.contains(supplied.essence),
      let matched = matchImageTypePattern(header)
    {
      return matched
    }
    if supplied.isAudioOrVideo, supportedEssences.contains(supplied.essence),
      let matched = matchAudioOrVideoTypePattern(header)
    {
      return matched
    }
    return supplied
  }

  /// The rules for identifying an unknown MIME type. Scriptable types (HTML, XML, PDF) are only
  /// sniffed when `sniffsScriptable` is set.
  ///
  /// https://mimesniff.spec.whatwg.org/#rules-for-identifying-an-unknown-mime-type
  public func unknownMIMEType(
    of bytes: some Collection<UInt8>,
    sniffsScriptable: Bool = false
  ) -> MIMEType {
    let header = Self.resourceHeader(bytes)
    if sniffsScriptable, let matched = TypePattern.firstMatch(in: TypePattern.scriptable, header) {
      return matched
    }
    return TypePattern.firstMatch(in: TypePattern.nonScriptable, header)
      ?? matchImageTypePattern(header)
      ?? matchAudioOrVideoTypePattern(header)
      ?? matchArchiveTypePattern(header)
      ?? (header.contains(where: Self.isBinaryDataByte) ? Self.octetStream : Self.plainText)
  }

  /// The rules for distinguishing if a resource is text or binary, for a resource labeled with
  /// one of the values old Apache servers send: `text/plain` or `application/octet-stream`,
  /// never a scriptable type.
  ///
  /// https://mimesniff.spec.whatwg.org/#rules-for-text-or-binary
  public func textOrBinary(_ bytes: some Collection<UInt8>) -> MIMEType {
    let header = Self.resourceHeader(bytes)
    if header.starts(with: [0xFE, 0xFF]) || header.starts(with: [0xFF, 0xFE])
      || header.starts(with: [0xEF, 0xBB, 0xBF])
    {
      return Self.plainText
    }
    return header.contains(where: Self.isBinaryDataByte) ? Self.octetStream : Self.plainText
  }

  /// The first `resourceHeaderLength` bytes.
  static func resourceHeader(_ bytes: some Collection<UInt8>) -> [UInt8] {
    Array(bytes.prefix(resourceHeaderLength))
  }

  /// A supplied type the algorithm treats as undefined (step 2): `unknown/unknown`,
  /// `application/unknown`, or `*/*`.
  public static func isUnknown(_ mimeType: MIMEType) -> Bool {
    ["unknown/unknown", "application/unknown", "*/*"].contains(mimeType.essence)
  }

  /// 0x00 to 0x08, 0x0B, 0x0E to 0x1A, or 0x1C to 0x1F.
  ///
  /// https://mimesniff.spec.whatwg.org/#binary-data-byte
  static func isBinaryDataByte(_ byte: UInt8) -> Bool {
    switch byte {
    case 0x00...0x08, 0x0B, 0x0E...0x1A, 0x1C...0x1F: true
    default: false
    }
  }

  static let plainText = MIMEType(type: "text", subtype: "plain")
  static let octetStream = MIMEType(type: "application", subtype: "octet-stream")
}
