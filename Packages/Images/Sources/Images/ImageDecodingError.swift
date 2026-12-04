/// Why bytes did not become an image.
public enum ImageDecodingError: Error, Sendable, Hashable {
  /// The type is an image type this package does not decode: SVG, which is a
  /// document and needs the engine, not ImageIO.
  case unsupportedType(MIMEType)
  /// ImageIO found no image it is allowed to decode in the bytes: an unknown
  /// or disallowed format, or damaged data.
  case undecodable
  /// The image has more pixels than `ImageDecoder.maximumPixelCount`.
  case tooLarge(ImageDimensions)
}
