/// One row of the MIME Sniffing standard's image type pattern table
/// (https://mimesniff.spec.whatwg.org/#matching-an-image-type-pattern), or of
/// this package's extension of it.
struct ImageTypePattern: Sendable {
  let bytes: BytePattern
  let essence: String

  /// The standard's table, in its order.
  static let standard: [ImageTypePattern] = [
    // A Windows Icon signature.
    ImageTypePattern(
      bytes: BytePattern(exactly: [0x00, 0x00, 0x01, 0x00]), essence: "image/x-icon"),
    // A Windows Cursor signature.
    ImageTypePattern(
      bytes: BytePattern(exactly: [0x00, 0x00, 0x02, 0x00]), essence: "image/x-icon"),
    // "BM", a BMP signature.
    ImageTypePattern(bytes: BytePattern(exactly: Array("BM".utf8)), essence: "image/bmp"),
    // "GIF87a" and "GIF89a".
    ImageTypePattern(bytes: BytePattern(exactly: Array("GIF87a".utf8)), essence: "image/gif"),
    ImageTypePattern(bytes: BytePattern(exactly: Array("GIF89a".utf8)), essence: "image/gif"),
    // "RIFF", four bytes, "WEBPVP".
    ImageTypePattern(
      bytes: BytePattern(
        pattern: Array("RIFF".utf8) + [0, 0, 0, 0] + Array("WEBPVP".utf8),
        mask: [0xFF, 0xFF, 0xFF, 0xFF, 0, 0, 0, 0, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF]
      ),
      essence: "image/webp"
    ),
    // The PNG signature.
    ImageTypePattern(
      bytes: BytePattern(exactly: [0x89, 0x50, 0x4E, 0x47, 0x0D, 0x0A, 0x1A, 0x0A]),
      essence: "image/png"
    ),
    // The JPEG Start of Image marker and the first byte of another marker.
    ImageTypePattern(bytes: BytePattern(exactly: [0xFF, 0xD8, 0xFF]), essence: "image/jpeg"),
  ]

  /// Types the standard's table leaves out, which the standard allows a user
  /// agent to add ("User agents may implicitly extend this table"): ISO base
  /// media files whose `ftyp` box names an AVIF or HEIC major brand.
  static let extensions: [ImageTypePattern] = [
    fileType(brand: "avif", essence: "image/avif"),
    fileType(brand: "avis", essence: "image/avif"),
    fileType(brand: "heic", essence: "image/heic"),
    fileType(brand: "heix", essence: "image/heic"),
  ]

  /// Four bytes of box size (any), "ftyp", and the major brand.
  private static func fileType(brand: String, essence: String) -> ImageTypePattern {
    ImageTypePattern(
      bytes: BytePattern(
        pattern: [0, 0, 0, 0] + Array("ftyp".utf8) + Array(brand.utf8),
        mask: [0, 0, 0, 0] + Array(repeating: 0xFF, count: 8)
      ),
      essence: essence
    )
  }
}
