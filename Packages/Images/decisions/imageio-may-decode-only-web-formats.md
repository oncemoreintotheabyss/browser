# ImageIO may decode only web formats

Each image source is created with `kCGImageSourceAllowableTypes` (new in macOS 27): GIF, BMP, CUR, ICO, WebP, AVIF and AVIF sequences, HEIC, HEIC sequences, HEIF, JPEG, PNG.
ImageIO's other readers (camera raw, PSD, TIFF, JPEG 2000, OpenEXR, DICOM, texture formats, ...) are refused: each is attack surface reachable from any web page, and pages do not use them.
TIFF, JPEG 2000, and JPEG XL are the borderline cases; JPEG XL is the one to add first, once there is a fixture (macOS has no encoder for it).
The MIME type is used only to refuse SVG: ImageIO recognizes formats by their bytes, and a wrong `Content-Type` must not stop a PNG from decoding.
The primary image (`CGImageSourceGetPrimaryImageIndex`) is the one decoded, which for ICO is the first entry; choosing the best ICO entry for a size is the caller's.
