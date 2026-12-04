extension TypePattern {
  /// The image type pattern table, in its order, followed by this package's extension of it.
  ///
  /// https://mimesniff.spec.whatwg.org/#matching-an-image-type-pattern
  static let image: [TypePattern] = imageStandard + imageExtensions

  static let imageStandard: [TypePattern] = [
    // A Windows Icon signature.
    TypePattern(exactly: [0x00, 0x00, 0x01, 0x00], essence: "image/x-icon"),
    // A Windows Cursor signature.
    TypePattern(exactly: [0x00, 0x00, 0x02, 0x00], essence: "image/x-icon"),
    // "BM", a BMP signature.
    TypePattern(exactly: Array("BM".utf8), essence: "image/bmp"),
    // "GIF87a" and "GIF89a".
    TypePattern(exactly: Array("GIF87a".utf8), essence: "image/gif"),
    TypePattern(exactly: Array("GIF89a".utf8), essence: "image/gif"),
    // "RIFF", four bytes, "WEBPVP".
    TypePattern(
      bytes: BytePattern(
        pattern: Array("RIFF".utf8) + [0, 0, 0, 0] + Array("WEBPVP".utf8),
        mask: [0xFF, 0xFF, 0xFF, 0xFF, 0, 0, 0, 0, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF]
      ),
      essence: "image/webp"
    ),
    // The PNG signature.
    TypePattern(exactly: [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A], essence: "image/png"),
    // The JPEG Start of Image marker and the first byte of another marker.
    TypePattern(exactly: [0xFF, 0xD8, 0xFF], essence: "image/jpeg"),
  ]

  /// Types the standard's table leaves out, which it allows a user agent to add ("User agents
  /// may implicitly extend this table"): ISO base media files whose `ftyp` box names an AVIF
  /// or HEIC major brand.
  static let imageExtensions: [TypePattern] = [
    fileType(brand: "avif", essence: "image/avif"),
    fileType(brand: "avis", essence: "image/avif"),
    fileType(brand: "heic", essence: "image/heic"),
    fileType(brand: "heix", essence: "image/heic"),
  ]

  /// Four bytes of box size (any), "ftyp", and the major brand.
  private static func fileType(brand: String, essence: String) -> TypePattern {
    TypePattern(
      bytes: BytePattern(
        pattern: [0, 0, 0, 0] + Array("ftyp".utf8) + Array(brand.utf8),
        mask: [0, 0, 0, 0] + Array(repeating: 0xFF, count: 8)
      ),
      essence: essence
    )
  }
}
