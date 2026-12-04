extension MIMETypeSniffer {
  /// The image type pattern matching algorithm, with this package's AVIF and HEIC rows: the
  /// image MIME type `bytes` match, or `nil` for undefined.
  ///
  /// https://mimesniff.spec.whatwg.org/#image-type-pattern-matching-algorithm
  public func matchImageTypePattern(_ bytes: some Collection<UInt8>) -> MIMEType? {
    TypePattern.firstMatch(in: TypePattern.image, Self.resourceHeader(bytes))
  }

  /// The audio or video type pattern matching algorithm.
  ///
  /// https://mimesniff.spec.whatwg.org/#audio-or-video-type-pattern-matching-algorithm
  public func matchAudioOrVideoTypePattern(_ bytes: some Collection<UInt8>) -> MIMEType? {
    let header = Self.resourceHeader(bytes)
    if let matched = TypePattern.firstMatch(in: TypePattern.audioOrVideo, header) {
      return matched
    }
    if MediaSignature.isMP4(header) { return MIMEType(type: "video", subtype: "mp4") }
    if MediaSignature.isWebM(header) { return MIMEType(type: "video", subtype: "webm") }
    if MediaSignature.isMP3WithoutID3(header) { return MIMEType(type: "audio", subtype: "mpeg") }
    return nil
  }

  /// The font type pattern matching algorithm.
  ///
  /// https://mimesniff.spec.whatwg.org/#font-type-pattern-matching-algorithm
  public func matchFontTypePattern(_ bytes: some Collection<UInt8>) -> MIMEType? {
    TypePattern.firstMatch(in: TypePattern.font, Self.resourceHeader(bytes))
  }

  /// The archive type pattern matching algorithm.
  ///
  /// https://mimesniff.spec.whatwg.org/#archive-type-pattern-matching-algorithm
  public func matchArchiveTypePattern(_ bytes: some Collection<UInt8>) -> MIMEType? {
    TypePattern.firstMatch(in: TypePattern.archive, Self.resourceHeader(bytes))
  }

  /// The rules for sniffing images specifically: an XML supplied type stands (so SVG is never
  /// sniffed), else a signature wins, else the supplied type.
  ///
  /// https://mimesniff.spec.whatwg.org/#rules-for-sniffing-images-specifically
  public func imageMIMEType(of bytes: some Collection<UInt8>, supplied: MIMEType?) -> MIMEType? {
    if let supplied, supplied.isXML { return supplied }
    return matchImageTypePattern(bytes) ?? supplied
  }

  /// The rules for sniffing audio and video specifically.
  ///
  /// https://mimesniff.spec.whatwg.org/#rules-for-sniffing-audio-and-video-specifically
  public func audioOrVideoMIMEType(
    of bytes: some Collection<UInt8>,
    supplied: MIMEType?
  ) -> MIMEType? {
    if let supplied, supplied.isXML { return supplied }
    return matchAudioOrVideoTypePattern(bytes) ?? supplied
  }

  /// The rules for sniffing fonts specifically.
  ///
  /// https://mimesniff.spec.whatwg.org/#rules-for-sniffing-fonts-specifically
  public func fontMIMEType(of bytes: some Collection<UInt8>, supplied: MIMEType?) -> MIMEType? {
    if let supplied, supplied.isXML { return supplied }
    return matchFontTypePattern(bytes) ?? supplied
  }
}
