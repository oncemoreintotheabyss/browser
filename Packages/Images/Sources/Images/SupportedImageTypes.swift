import ImageIO

/// The formats ImageIO may decode for a page, as uniform type identifiers.
/// ImageIO reads many more (camera raw, PSD, TIFF, JPEG 2000, OpenEXR, DICOM,
/// ...); `kCGImageSourceAllowableTypes` keeps it to these. One per line,
/// alphabetized.
enum SupportedImageTypes {
  static let typeIdentifiers: [String] = [
    "com.compuserve.gif",
    "com.microsoft.bmp",
    "com.microsoft.cur",
    "com.microsoft.ico",
    "org.webmproject.webp",
    "public.avif",
    "public.avis",
    "public.heic",
    "public.heics",
    "public.heif",
    "public.jpeg",
    "public.png",
  ]

  /// Options for `CGImageSourceCreateWithData` and
  /// `CGImageSourceCreateIncremental`.
  static var sourceOptions: CFDictionary {
    [kCGImageSourceAllowableTypes: typeIdentifiers] as CFDictionary
  }
}
